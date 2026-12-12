#!/usr/bin/env python3
"""a5000 (ILCE-5000 1.10) Mods menu: NEW rows in Sony's own MENU, on the Application tab.

Port of the menu part of mods/a6000/mods_menu/mm_install.py. The rows are data: each row has a
label and either the stock On/Off options or its own option list. Rows that do not fit on the
stock page (6 rows a page) go to new pages of the same tab. A row only keeps its own value
(mods_menu.c); no camera setting changes.

RAM-only, emulator only (the sony-a5000 QEMU machine, guest shell on A5K_SHELL).
  mm_install.py layout|probe|install|status|revert [--mods N] [--no-demo] [--port 46310]
      --mods N    add N On/Off rows "Mod 1" .. "Mod N" (paging test)
      --no-demo   leave out the two demo rows ("Prism Test" On/Off, "Prism Mode" Off/Alpha/Beta)

Env: A5K_EMU = packages/emulator of the a5000 emulator checkout (tools/a5kshell.py),
     A5K_USR = the unpacked 1.10 /usr (nflasha15); LLVM_BIN / CLANG / LD_LLD as in build.sh.

Regions (each checked against its expected original bytes, written, read back; on a failure the
ones already written are rolled back):
  rw_mpd      libmprdummy.so rw page tail from +0x9680: state, then nodes and child arrays
  rw_vu       viewUnified2.so .bss tail from +0x488180: more nodes (used when rw_mpd is full)
  cave        libptp.so R E tail +0x1e300: handlers, row and option property lists
  str_*       private copy of the mapped string_<language>.uxc: unreferenced strings relabelled
  vt_*        viewUnified2 CmnViewProcessDataMgr vtable slots +0xC,+0x20,+0x24,+0x30,+0x38
  page_kids   stock page node +4 -> new child array     (written before page_cnt)
  page_cnt    stock page node +8
  tab_kids    tab node +4 -> new page array             (only with new pages; before tab_cnt)
  tab_cnt     tab node +8
install saves the region list in .mm_state/; status and revert read it (same boot only).
"""
import hashlib, io, json, os, re, struct, subprocess, sys, tarfile, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
EMU = os.environ.get("A5K_EMU", "")
USR = os.environ.get("A5K_USR", "")
GD = "/android/a5k/mm"                 # tmpfs (stock s_start_android.sh mounts /android)
STATE_DIR = os.path.join(HERE, ".mm_state")

# ILCE-5000 1.10 (Update_ILCE5000V110.exe). Offsets are ELF virtual addresses of the named library.
RW = [("mpd", 0x9680, 0xa000),         # libmprdummy.so: the rw page holds file bytes up to +0x9644, zero from there
      ("vu", 0x488180, 0x489000)]      # viewUnified2.so: RW memsz ends at +0x488164
CAVE_OFF, CAVE_END = 0x1e300, 0x1f000  # libptp.so R E filesz 0x1e2f0, zero to the page end
VT_AP = 0x414f70                       # CmnViewProcessDataMgr vtable address point
SLOTS = [("get", 0x0c, 0x1944ef, "mm_get_value"), ("gray", 0x20, 0x19442b, "mm_is_gray"),
         ("vgray", 0x24, 0x194413, "mm_is_value_gray"), ("inval", 0x30, 0x1943d3, "mm_is_invalid"),
         ("set", 0x38, 0x1943a3, "mm_set_value")]
MAGIC, MM_BASE = 0x53444f4d, 0xF0
CC_NODE_VPTR = 0x17af98                # _ZTV18CmnViewSettingNode + 8
CC_PROPS_ON, CC_PROPS_OFF = 0x1a5740, 0x1afac8   # cmnViewSettingPropertiesSetupDemoModeOn / Off (0xE/0xF = 0 / 1)
TAB_NODE = 0x480fc0                    # a5000 root 0x4822d4, tab 4 (Application), 1 stock page
PAGE_NODE = 0x4823ec                   # its page: Application List, Introduction
ROWS_PER_PAGE = 6
LABEL_OFF = 0x0204e109                 # stock "Off"
V_ON, V_OFF = 0, 1                     # values of the stock On/Off options
NODE = 0x28

DEMO = [("Prism Test", None), ("Prism Mode", [("Off", V_OFF), ("Alpha", 0), ("Beta", 2)])]


def die(m):
    print("MM-FAIL:", m); sys.exit(1)


def md5(b):
    return hashlib.md5(b).hexdigest()


class G:
    """guest shell of the emulator (tools/a5kshell.py of the a5000 emulator)"""
    def __init__(s, port):
        s.port = port
    def _c(s, args, timeout=120):
        p = subprocess.run([sys.executable, "-I", EMU + "/tools/a5kshell.py", "--port", s.port] + args,
                           capture_output=True, text=True, timeout=timeout + 60)
        return p.stdout + p.stderr, p.returncode
    def run(s, cmd, timeout=120):
        out, rc = s._c(["run", cmd], timeout)
        if rc == 3: die("guest rebooted")
        if "no shell on the socket" in out: die("guest shell not reachable")
        return out, rc
    def push(s, src, dst):
        out, rc = s._c(["push", src, dst])
        if rc: die("push failed: " + out)
    def pull(s, src, dst):
        out, rc = s._c(["pull", src, dst])
        if rc: die("pull failed: " + out)
    def read(s, pid, addr, n, tmp):
        """n bytes of im.elf memory at a 4-aligned address."""
        assert addr % 4 == 0 and n % 4 == 0
        s.run("mkdir -p %s; dd if=/proc/%d/mem of=%s/rd.bin bs=4 skip=%d count=%d 2>/dev/null" % (GD, pid, GD, addr // 4, n // 4))
        s.pull(GD + "/rd.bin", tmp + "/rd.bin")
        d = open(tmp + "/rd.bin", "rb").read()
        if len(d) != n: die("short read at %#x" % addr)
        return d


def layout(g):
    out, _ = g.run('P=$(pidof im.elf); echo PID=$P; grep -E '
                   '"viewUnified2.so|CautionConfig.so|string_[a-z_]*.uxc|libptp.so|libmprdummy.so" /proc/$P/maps')
    m = re.search(r"PID=(\d+)", out)
    if not m: die("no im.elf")
    lay = {"pid": int(m.group(1))}
    keys = {"viewUnified2.so": "vu", "CautionConfig.so": "cc", "libptp.so": "ptp", "libmprdummy.so": "mpd"}
    for f in (l.split() for l in out.splitlines()):
        if len(f) < 6 or f[2] != "00000000": continue
        b = os.path.basename(f[5])
        k = "str" if re.fullmatch(r"string_\w+\.uxc", b) else keys.get(b)
        if k and k not in lay:
            lo, hi = (int(x, 16) for x in f[0].split("-")); lay[k] = lo; lay[k + "_end"] = hi
            if k == "str": lay["str_file"] = b
    for k in list(keys.values()) + ["str"]:
        if k not in lay: die("mapping %s not found" % k)
    if lay["ptp_end"] < lay["ptp"] + CAVE_END: die("cave not mapped to page end")
    return lay


def build(lay, outdir):
    subprocess.run([HERE + "/build.sh", outdir, hex(lay["ptp"] + CAVE_OFF), hex(lay["mpd"] + RW[0][1]), hex(lay["vu"])], check=True)
    code = open(outdir + "/payload.bin", "rb").read()
    sym = {}
    for l in open(outdir + "/payload.sym"):
        a, t, n = l.split()[:3]; sym[n] = int(a, 16)
    return code, sym


def referenced_resids():
    """every 0x0204xxxx word (any alignment) in the code and layout files of /usr: the string resids in use"""
    files = []
    for d, pat in (("lib", r".*\.so$"), ("bin", r".*"), ("share/app", r"^(?!string_|image_).*\.uxc$")):
        for root, _, names in os.walk(os.path.join(USR, d)):
            files += [os.path.join(root, n) for n in names if re.match(pat, n)]
    used = set()
    for p in sorted(files):
        if not os.path.isfile(p): continue
        b = open(p, "rb").read(); i = b.find(b"\x04\x02", 2)
        while i >= 0:
            used.add(b[i - 2] | b[i - 1] << 8); i = b.find(b"\x04\x02", i + 1)
    if len(files) < 100: die("A5K_USR does not look like the unpacked /usr (%d files)" % len(files))
    return used


def uxc_strings(path):
    """resid (low 24 bits) -> (file offset of the text, text bytes with the NUL). Entry = 3-byte LE id, 0x1e, text, NUL."""
    d = open(path, "rb").read(); out = {}
    for m in re.finditer(rb"(?s)(..\x04)\x1e([^\x00]{1,80})\x00", d):
        rid = int.from_bytes(m.group(1), "little")
        if d.count(m.group(1) + b"\x1e") == 1: out[rid] = (m.start(2), m.group(2) + b"\0")
    return out


def assign_labels(lay, texts):
    """one unreferenced string resid for each new label text, in resid order, where the text fits"""
    used = referenced_resids()
    strs = uxc_strings(os.path.join(USR, "share/app", lay["str_file"]))
    free = sorted(r for r in strs if (r & 0xffff) not in used and len(strs[r][1]) >= 12)
    got = {}
    for t in texts:
        new = t.encode() + b"\0"
        r = next((r for r in free if len(strs[r][1]) >= len(new)), None)
        if r is None: die("no unreferenced string left for %r" % t)
        free.remove(r); got[t] = (r, strs[r][0], strs[r][1], new + bytes(len(strs[r][1]) - len(new)))
    return got


def node(vptr, kids, count, props):
    return struct.pack("<10I", vptr, kids, count, props, 0, 0, 0, 0, 0, 0)


def plist(items):
    """property list {id, type, value}, sorted by id (ids are one lower than on the a6000)"""
    return b"".join(struct.pack("<3I", *i) for i in sorted(items))


def read_node(g, lay, addr, tmp, what):
    vptr, kids, cnt, props, parent = struct.unpack_from("<5I", g.read(lay["pid"], addr, NODE, tmp))
    info = dict(node=hex(addr), vptr=hex(vptr), kids=hex(kids), count=cnt, props=hex(props), parent=hex(parent))
    if vptr != lay["cc"] + CC_NODE_VPTR: die("%s vptr is not CmnViewSettingNode: %s" % (what, info))
    if not 0 < cnt <= 8: die("%s count out of range: %s" % (what, info))
    entries = struct.unpack("<%dI" % cnt, g.read(lay["pid"], kids, cnt * 4, tmp))
    if not all(entries): die("%s has NULL entries: %s" % (what, info))
    info["entries"] = [hex(e) for e in entries]
    return info, kids, cnt, props, entries


def probe(g, lay, tmp):
    """Read-only checks of the live tab, page and stock props objects."""
    tab = read_node(g, lay, lay["vu"] + TAB_NODE, tmp, "tab")
    page = read_node(g, lay, lay["vu"] + PAGE_NODE, tmp, "page")
    if tab[2] != 1 or tab[4][0] != lay["vu"] + PAGE_NODE: die("tab does not hold exactly the stock page: %s" % tab[0])
    if page[2] > ROWS_PER_PAGE: die("page has %d rows" % page[2])
    for nm, off in (("on", CC_PROPS_ON), ("off", CC_PROPS_OFF)):
        lst, n = struct.unpack("<2I", g.read(lay["pid"], lay["cc"] + off, 8, tmp))
        if not (lay["cc"] <= lst < lay["cc_end"]) or n != 6: die("stock %s props look wrong: %#x %d" % (nm, lst, n))
    return tab, page


class Alloc:
    """sequential allocator over the rw regions; an object never spans two regions"""
    def __init__(s, lay):
        s.reg = [[k, lay[k] + lo, lay[k] + hi, bytearray()] for k, lo, hi in RW]; s.i = 0
    def put(s, data):
        while s.i < len(s.reg):
            k, lo, hi, buf = s.reg[s.i]
            if lo + len(buf) + len(data) <= hi:
                a = lo + len(buf); buf += data; return a
            s.i += 1
        die("rows do not fit the rw regions")
    def reserve(s, n):
        return s.put(bytes(n))
    def patch(s, addr, data):
        for k, lo, hi, buf in s.reg:
            if lo <= addr < lo + len(buf): buf[addr - lo:addr - lo + len(data)] = data; return
        raise AssertionError(hex(addr))


def regions(lay, code, sym, rows, tab, page):
    """[(name, addr, orig, new, unit)] in install order"""
    cc, vu = lay["cc"], lay["vu"]
    vptr, ON, OFF = cc + CC_NODE_VPTR, cc + CC_PROPS_ON, cc + CC_PROPS_OFF
    texts = []
    for label, opts in rows:
        for t in [label] + [o for o, _ in (opts or []) if o != "Off"]:
            if t not in texts: texts.append(t)
    labels = assign_labels(lay, texts)
    rid = lambda t: LABEL_OFF if t == "Off" else 0x02000000 | labels[t][0]

    # r-x cave: handlers, then the constant property lists and props objects {list, n}
    cave = bytearray(code + bytes((-len(code)) % 4)); cbase = lay["ptp"] + CAVE_OFF
    def const(b):
        a = cbase + len(cave); cave.extend(b); return a
    def props(items):
        return const(struct.pack("<2I", const(plist(items)), len(items)))

    al = Alloc(lay)
    st = al.put(struct.pack("<8I", MAGIC, 2, len(rows), 0, 0, 0, 0, 0) +
                b"".join(struct.pack("<I", V_OFF) for _ in rows))
    if st != sym["mm_state_addr"]: die("state is not at the linked address")
    row_nodes = []
    for i, (label, opts) in enumerate(rows):
        rp = props([(0x0, 0, rid(label)), (0xA, 1, 2), (0xB, 1, 0), (0xD, 1, MM_BASE + i)])
        if opts is None:
            kid_props = [ON, OFF]
        else:
            kid_props = [props([(0x0, 0, rid(t)), (0xA, 1, 0), (0xB, 1, 2), (0xE, 1, v), (0xF, 1, v)]) for t, v in opts]
        kids = [al.put(node(vptr, 0, 0, kp)) for kp in kid_props]
        ka = al.put(struct.pack("<%dI" % len(kids), *kids))
        row_nodes.append(al.put(node(vptr, ka, len(kids), rp)))
    if len(cave) > CAVE_END - CAVE_OFF: die("handlers and property lists do not fit the cave")

    # stock page takes rows up to 6; the rest go to new pages with the stock page's props object
    (_, tab_kids, tab_cnt, _, tab_entries), (_, page_kids, page_cnt, page_props, page_entries) = tab, page
    first = row_nodes[:ROWS_PER_PAGE - page_cnt]; rest = row_nodes[len(first):]
    pk = al.put(struct.pack("<%dI" % (page_cnt + len(first)), *page_entries, *first))
    new_pages = []
    for i in range(0, len(rest), ROWS_PER_PAGE):
        chunk = rest[i:i + ROWS_PER_PAGE]
        ka = al.put(struct.pack("<%dI" % len(chunk), *chunk))
        new_pages.append(al.put(node(vptr, ka, len(chunk), page_props)))
    tk = al.put(struct.pack("<%dI" % (tab_cnt + len(new_pages)), *tab_entries, *new_pages)) if new_pages else 0

    regs = []
    for k, lo, hi, buf in al.reg:
        if buf:
            buf += bytes((-len(buf)) % 4); regs.append(("rw_" + k, lo, bytes(len(buf)), bytes(buf), 4))
    regs.append(("cave", cbase, bytes(len(cave)), bytes(cave), 4))
    for t in texts:
        r, off, orig, new = labels[t]
        regs.append(("str_%x" % r, lay["str"] + off, orig, new, 1))
    for n, so, orig, fn in SLOTS:
        regs.append(("vt_" + n, vu + VT_AP + so, struct.pack("<I", vu + orig), struct.pack("<I", sym[fn] | 1), 4))
    pa, ta = vu + PAGE_NODE, vu + TAB_NODE
    if first:
        regs.append(("page_kids", pa + 4, struct.pack("<I", page_kids), struct.pack("<I", pk), 4))
        regs.append(("page_cnt", pa + 8, struct.pack("<I", page_cnt), struct.pack("<I", page_cnt + len(first)), 4))
    if new_pages:
        regs.append(("tab_kids", ta + 4, struct.pack("<I", tab_kids), struct.pack("<I", tk), 4))
        regs.append(("tab_cnt", ta + 8, struct.pack("<I", tab_cnt), struct.pack("<I", tab_cnt + len(new_pages)), 4))
    info = dict(rows=len(rows), pages=1 + len(new_pages), state=st,
                labels={t: "%#x" % (0x02000000 | labels[t][0]) for t in texts})
    return regs, info


HEAD = r"""P=%(pid)d; D=%(gd)s
die(){ echo "MM-FAIL: $*"; exit 1; }
[ -d /proc/$P ] || die "no pid $P"
m(){ dd if=/proc/$P/mem bs=$2 skip=$1 count=$3 2>/dev/null | busybox md5sum | { read h r; echo $h; }; }
w(){ dd if=$1 of=/proc/$P/mem bs=$3 seek=$2 count=$4 2>/dev/null; }
"""


def gen(pid, regs, mode):
    L = [HEAD % dict(pid=pid, gd=GD)]
    if mode == "install":
        L.append("rollback(){")
        for n, a, o, new, b in reversed(regs):
            L.append('  [ "$(m %d %d %d)" = %s ] && w $D/o_%s %d %d %d' % (a // b, b, len(o) // b, md5(new), n, a // b, b, len(o) // b))
        L.append("}")
        for n, a, o, new, b in regs:
            L.append('h=$(m %d %d %d); [ "$h" = %s ] || die "%s unexpected live bytes $h"' % (a // b, b, len(o) // b, md5(o), n))
        L.append('echo "MM: precheck ok"')
        for n, a, o, new, b in regs:
            L.append('w $D/n_%s %d %d %d; [ "$(m %d %d %d)" = %s ] || { rollback; die "%s write/readback"; }; echo "MM: wrote %s"'
                     % (n, a // b, b, len(new) // b, a // b, b, len(new) // b, md5(new), n, n))
        L.append('echo "MM-OK installed pid=$P"')
    else:
        # unlink first (count before array, tab before page), then the slots and strings; the menu
        # links nodes while it is open, so the node memory is cleared without a content check
        link = [r for nm in ("tab_cnt", "tab_kids", "page_cnt", "page_kids") for r in regs if r[0] == nm]
        ptrs = link + [r for r in regs if r[0].startswith(("vt_", "str_"))]
        for n, a, o, new, b in ptrs:
            L.append('h=$(m %d %d %d); if [ "$h" = %s ]; then echo "MM: %s already stock"; '
                     'elif [ "$h" = %s ]; then w $D/o_%s %d %d %d; '
                     '[ "$(m %d %d %d)" = %s ] && echo "MM: restored %s" || echo "MM-FAIL: %s restore"; '
                     'else echo "MM-FAIL: %s foreign bytes $h, left alone"; fi'
                     % (a // b, b, len(o) // b, md5(o), n, md5(new), n, a // b, b, len(o) // b,
                        a // b, b, len(o) // b, md5(o), n, n, n))
        L.append("sleep 2")
        for n, a, o, new, b in [r for r in regs if r[0].startswith("rw_") or r[0] == "cave"]:
            L.append('w $D/o_%s %d %d %d; [ "$(m %d %d %d)" = %s ] && echo "MM: %s cleared" || echo "MM-FAIL: %s clear"'
                     % (n, a // b, b, len(o) // b, a // b, b, len(o) // b, md5(o), n, n))
        L.append('echo "MM-OK reverted pid=$P"')
    return "\n".join(L) + "\n"


def run_script(g, regs, pid, mode, tmp):
    """one tar with every blob and the script: the serial push costs seconds per file"""
    p = os.path.join(tmp, "blobs.tar")
    files = [(pre + n, d) for n, a, o, new, b in regs for pre, d in (("o_", o), ("n_", new))]
    files.append((mode + ".sh", gen(pid, regs, mode).encode()))
    with tarfile.open(p, "w", format=tarfile.USTAR_FORMAT) as t:
        for fn, data in files:
            ti = tarfile.TarInfo(fn); ti.size = len(data); t.addfile(ti, io.BytesIO(data))
    g.run("mkdir -p %s; rm -f %s/*" % (GD, GD))
    g.push(p, GD + "/blobs.tar")
    out, _ = g.run("cd %s && busybox tar xf blobs.tar && busybox md5sum *" % GD)
    for fn, data in files:
        if not re.search(r"%s\s+%s\s" % (md5(data), re.escape(fn)), out + "\n"): die("guest copy of %s wrong md5" % fn)
    out, rc = g.run("sh %s/%s.sh 2>&1" % (GD, mode), timeout=180)
    print("".join("    " + l + "\n" for l in out.splitlines()))
    return "MM-OK" in out


def save(lay, regs, info):
    os.makedirs(STATE_DIR, exist_ok=True)
    json.dump(dict(pid=lay["pid"], vu=lay["vu"], info=info,
                   regs=[[n, a, o.hex(), new.hex(), b] for n, a, o, new, b in regs]),
              open(os.path.join(STATE_DIR, "install.json"), "w"))


def load(lay):
    p = os.path.join(STATE_DIR, "install.json")
    if not os.path.exists(p): die("no saved install (.mm_state/install.json)")
    s = json.load(open(p))
    if s["pid"] != lay["pid"] or s["vu"] != lay["vu"]: die("the saved install is from another boot; a reboot is already stock")
    return [(n, a, bytes.fromhex(o), bytes.fromhex(new), b) for n, a, o, new, b in s["regs"]], s["info"]


def main():
    if len(sys.argv) < 2 or not EMU or not USR: die(__doc__)
    cmd = sys.argv[1]
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    rows = ([] if "--no-demo" in sys.argv else list(DEMO)) + [("Mod %d" % (i + 1), None) for i in range(int(arg("--mods", "0")))]
    g = G(arg("--port", "46310")); lay = layout(g); tmp = tempfile.mkdtemp(prefix="mm_")
    print("layout:", {k: (hex(v) if isinstance(v, int) else v) for k, v in lay.items()})
    if cmd in ("status", "revert"):
        regs, info = load(lay)
        if cmd == "status":
            n = info["rows"]
            st = struct.unpack("<%dI" % (8 + n), g.read(lay["pid"], info["state"], 4 * (8 + n), tmp))
            print(dict(zip(["magic", "version", "n", "get_calls", "set_calls", "last_set_row", "last_set_value", "seq"], st)))
            print("values:", list(st[8:]), "pages:", info["pages"], "labels:", info["labels"])
            for nm, a, o, new, b in regs:
                if nm.startswith(("vt_", "page_", "tab_")):
                    live = g.read(lay["pid"], a, 4, tmp)
                    print("  %-9s %s" % (nm, "ours" if live == new else "stock" if live == o else "FOREIGN " + live.hex()))
            return
        if not run_script(g, regs, lay["pid"], "revert", tmp): sys.exit(1)
        os.remove(os.path.join(STATE_DIR, "install.json"))
        return
    if not rows: die("no rows")
    tab, page = probe(g, lay, tmp)
    print("tab:", tab[0]); print("page:", page[0])
    if cmd == "probe": return
    code, sym = build(lay, os.path.join(tmp, "build"))
    regs, info = regions(lay, code, sym, rows, tab, page)
    print("rows %d, pages %d, labels %s" % (info["rows"], info["pages"], info["labels"]))
    for n, a, o, new, b in regs: print("  %-10s %08x %5d B" % (n, a, len(o)))
    if cmd == "layout": return
    if cmd != "install": die(__doc__)
    if os.path.exists(os.path.join(STATE_DIR, "install.json")):
        old = json.load(open(os.path.join(STATE_DIR, "install.json")))
        if old["pid"] == lay["pid"] and old["vu"] == lay["vu"]: die("already installed in this boot: revert first")
    save(lay, regs, info)
    if not run_script(g, regs, lay["pid"], "install", tmp):
        os.remove(os.path.join(STATE_DIR, "install.json")); sys.exit(1)


if __name__ == "__main__":
    main()
