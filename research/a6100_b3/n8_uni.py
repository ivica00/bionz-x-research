"""N8 proof (Unicorn, real a6100 libmpr bytes): the aspect-ratio field (profile +8) for a 3200x2160 clip.

Static facts this script builds on (listings in out\\n8_dis_*.txt):
- GetAspectRatio 0x7BF318(w, h, res*, out*) writes *out=1 only for known sizes; 3840x2160 via
  `cmp.w r4,#0xf00` @0x7BF38E. Otherwise *out is left as it was.
- Its only caller is 0x7BF488 (profile builder, out = profile+8), whose only callers are
  GetProfileInfoForRec 0x7CAFC0 (via If 0x7D4E50) and GetProfileInfoForRepair 0x7C23EC (via If 0x7D4FB0)
  (n8_callers.py, validated graph; n8_refs.py: no pointer refs).
- CloseRecFile 0x912854: profile is a stack local at r7+0x3E0 (no memset before 0x9128FC); on the normal
  close path 0x912A56 loads profile+8 and calls 0x8EBF40, which accepts only 0 or 1 and otherwise returns
  0xB0810001 -> CloseRecFile error exit 0x913006.

Images: stock; B3 = stock + N1..N7 + kept B2 (0x870266, 0x7C9868, 0x8EBC28, 0xA59E78, 0xA5A0C4);
B3+N8 (0x7BF390 0x70->0x48); B3+N8b (0x7BF392 0x0A->0x0B, `b 0x7bf3aa` -> `b 0x7bf3ac`).
Dropped B2 writes (0x7C7FD0, 0xA2F114..54) are absent and asserted never read.
usage (repository root): python -m research.a6100_b3.n8_uni   (all verdicts asserted)"""
import contextlib, io, struct
import unicorn as uc
with contextlib.redirect_stdout(io.StringIO()):
    from research.a6100_b3 import q3_emulate as Q
L, A, make_attr = Q.L, Q.A, Q.make_attr

# ---- images -------------------------------------------------------------------------------------
STOCK = Q.image(False)
MAP_ROWS = (0x96AC34, 0x96AC40)
CMP_SITES = (0x7CA1D6, 0x7CB360, 0x7CB506, 0x7CB5EE, 0x7CCA18)
FIX = {"n8": (0x7BF390, 0x70, 0x48), "n8b": (0x7BF392, 0x0A, 0x0B)}
DROPPED = [(0x7C7FD0, 4)] + [(a, 4) for a in (0xA2F114, 0xA2F124, 0xA2F134, 0xA2F144, 0xA2F154)]


def build(fix):
    img = bytearray(STOCK)
    assert img[Q.ENC4K:Q.ENC4K + 4] == bytes.fromhex("4ff47063")
    img[Q.ENC4K:Q.ENC4K + 4] = bytes.fromhex("40f68043")                 # movw r3,#3200
    assert struct.unpack_from("<I", img, 0xA59E78)[0] == 3840
    struct.pack_into("<I", img, 0xA59E78, 3200)
    for a in (0x7C9868, 0x8EBC28, 0xA5A0C4):
        assert struct.unpack_from("<I", img, a)[0] == 0x08700F00
        struct.pack_into("<I", img, a, 0x08700C80)
    for a in MAP_ROWS:
        assert struct.unpack_from("<HH", img, a) == (3840, 2160)
        struct.pack_into("<H", img, a, 3200)
    for a in CMP_SITES:
        assert img[a:a + 4] == bytes([img[a], img[a + 1], 0x70, img[a + 3]]) and img[a + 2] == 0x70
        img[a + 2] = 0x48
    if fix:
        a, old, new = FIX[fix]
        assert img[a] == old
        img[a] = new
    for a, n in DROPPED:                                                   # still stock bytes
        assert img[a:a + n] == STOCK[a:a + n]
    return bytes(img)


Q.IMG.update({"stock": STOCK, "b3": build(None), "n8": build("n8"), "n8b": build("n8b")})

BRAND_FN = 0x7BF9EC
STK_LO, STK_N = Q.STK - 0x40000, 0x80000
CALL_AT = {}                       # disassembly cache for PEmu._check_exits
COPY_HELPERS = {0x7BF2AA: 0x28, 0x7BF2F0: 0x20}    # copy helpers -> bytes they read from r0


class PEmu(Q.Emu):
    """Emu with several real-code ranges per call, whole-stack prefill, and a read watch on DROPPED."""
    def __init__(s, key, brand=0x58415643):
        super().__init__(key)
        s.brand, s.runs, s.dropped_reads, s.exits, s.last, s.indirect = brand, (), [], [], None, set()
        s.copy_src, s.fake = {}, {}
        for a, n in DROPPED:
            s.mu.hook_add(uc.UC_HOOK_MEM_READ, lambda mu, acc, addr, size, v, _: s.dropped_reads.append(addr),
                          begin=a, end=a + n - 1)

    def _hook(s, mu, addr, size, _):
        if addr >= Q.STOP:
            return
        if any(lo <= addr < hi for lo, hi in s.runs):
            if addr in COPY_HELPERS:                   # record the source struct the copy helper is given
                s.copy_src[addr] = bytes(mu.mem_read(mu.reg_read(A.UC_ARM_REG_R0), COPY_HELPERS[addr]))
            s.last = addr
            return
        if addr in s.fake:                             # stand-in callee with a stated effect
            s.exits.append((s.last, addr))
            return s.fake[addr](mu)
        s.exits.append((s.last, addr))                 # leaving the real ranges: checked in run()
        if addr == BRAND_FN:
            return s._ret(s.brand)
        s.lo = s.hi = 0
        return super()._hook(mu, addr, size, _)

    def run(s, fn, runs, args, fill=None):
        mu = s.mu
        if fill is not None:
            mu.mem_write(STK_LO, bytes([fill]) * STK_N)
        s.runs = tuple((f, L.func_end(f)) if e is None else (f, e) for f, e in runs)
        mu.reg_write(A.UC_ARM_REG_SP, Q.STK - 0x100)
        for r, v in zip((A.UC_ARM_REG_R0, A.UC_ARM_REG_R1, A.UC_ARM_REG_R2, A.UC_ARM_REG_R3), args):
            mu.reg_write(r, v)
        mu.reg_write(A.UC_ARM_REG_LR, Q.STOP | 1)
        s.calls, s.last = [], None
        mu.emu_start(fn | 1, Q.STOP, count=2_000_000)
        assert mu.reg_read(A.UC_ARM_REG_PC) & ~1 == Q.STOP, f"{fn:#x} did not return"
        s._check_exits()
        assert not s.indirect, s.indirect               # no exit through a register jump either
        return mu.reg_read(A.UC_ARM_REG_R0)

    def _check_exits(s):
        """Every exit from the real ranges must be one explicit call/branch to the stubbed address. Catches a
        range that ends too early (its tail would be stubbed) and a stub whose fake return took effect late
        (the callee's first instructions would run and show up as a second exit)."""
        for src, dst in s.exits:
            if src not in CALL_AT:
                CALL_AT[src] = L.dis(src, count=1)[0]
            i = CALL_AT[src]
            if i.mnemonic in ("blx", "bx") and i.op_str.startswith("r"):
                s.indirect.add((src, i.mnemonic, i.op_str, dst))
                continue
            assert i.mnemonic in ("bl", "blx", "b.w", "b") and int(i.op_str.lstrip("#"), 16) == dst, \
                ("stub entered without a direct call, or late return", hex(src), i.mnemonic, i.op_str, hex(dst))
        s.exits = []


GAR, PROF, GPIR, IF_GPIR, CHK = 0x7BF318, 0x7BF488, 0x7CAFC0, 0x7D4E50, 0x8EBF40
OK, ERR = 0, 0xB0810001
FILLS = (0x00, 0xA5)
dropped_total = []

# ---- 1. CloseRecFile's aspect checker 0x8EBF40 -------------------------------------------------
print("== 1. 0x8EBF40(aspect, out): CloseRecFile @0x912A5A; non-zero -> error exit 0x913006")
e = PEmu("stock")
for v in (0, 1, 2, 3, 0xA5A5A5A5):
    o = e.alloc(bytes(4))
    r = e.run(CHK, [(CHK, None)], (v, o))
    print(f"  aspect {v:#x}: ret {r:#x}  out {e.u32(o):#x}")
    assert r == (OK if v in (0, 1) else ERR)
    if v in (0, 1):
        assert e.u32(o) == v
CHK_OK = lambda v: v in (0, 1)

# ---- 2. GetAspectRatio grid: stock vs N8 vs N8b ------------------------------------------------
print("\n== 2. GetAspectRatio grid (out pre-filled 0xA5A5A5A5): differences from stock")
HEIGHTS = (0x438, 0x2D0, 0x870, 0x168, 0x10E, 0x1E0, 0x240, 0xF0, 0x86F, 0x871)
WIDTHS = sorted(set(range(0, 0x1001, 8)) | {3200, 3840})
UNW = 0xA5A5A5A5
grid = {}
for key in ("stock", "n8", "n8b"):
    e = PEmu(key)
    res = e.alloc(struct.pack("<4H", 0x48, 0, 0x48, 0))
    out = e.alloc(bytes(4))
    g = {}
    for h in HEIGHTS:
        for w in WIDTHS:
            e.mu.mem_write(out, struct.pack("<I", UNW))
            r = e.run(GAR, [(GAR, PROF)], (w, h, res, out))
            assert r == 0
            g[w, h] = e.u32(out)
    grid[key] = g
    dropped_total += e.dropped_reads
print(f"  {len(WIDTHS)} widths x {len(HEIGHTS)} heights per image")
st = grid["stock"]
assert st[3840, 2160] == 1 and st[3200, 2160] == UNW
for key in ("n8", "n8b"):
    diff = {k: (st[k], grid[key][k]) for k in st if st[k] != grid[key][k]}
    print(f"  {key}: {len(diff)} differing (w,h); sample {sorted(diff.items())[:4]}")
    if key == "n8":
        assert diff == {(3200, 2160): (UNW, 1), (3840, 2160): (1, UNW)}, diff
    else:
        assert all(h == 2160 and w != 3840 and s == UNW and n == 1 for (w, h), (s, n) in diff.items())
        assert len(diff) == len(WIDTHS) - 1                 # every other width at h=2160 now gets 16:9
print("  N8 : 3200x2160 -> 1, but stock 3840x2160 -> unwritten (stale) while the mod is ON")
print("  N8b: every h=2160 width -> 1; all other (w,h) identical to stock; 3840x2160 still 1")

# ---- 3. Real chain: SetRecAttribute -> GetRecAttribute -> CNMR -> If::GetProfileInfoForRec ---------
print("\n== 3. chain to If::GetProfileInfoForRec 0x7D4E50, whole stack pre-filled, out = stack local")


SRC = {}


def chain(key, wh, brand, tv, rm, fill):
    e = PEmu(key, brand)
    this = e.alloc(bytes(0x3000))
    sra = e.run(0x7C926C, [(0x7C926C, Q.SRA_END)], (this, e.alloc(make_attr(wh, recmode=rm))))
    if sra != 0:                                      # whitelist (B2 0x7C9868) rejects 3840 while ON
        return ("SRA", sra), None, None, None
    e.mu.mem_write(this + 0x80, struct.pack("<I", tv))
    e.run(Q.GRA, [(Q.GRA, Q.GRA_END)], (this, e.alloc(bytes(4)), e.alloc(bytes(4)), e.alloc(bytes(0x40))))
    bufs = [e.alloc(bytes(0x40)) for _ in range(3)]
    # CNMR with the real (call-free) copy helpers 0x7BF2AA / 0x7BF2F0 that fill this+0xB8 / this+0xE0
    cnmr = e.run(0x7C9AD8, [(0x7C9AD8, 0x7CAA58), (0x7BF2AA, None), (0x7BF2F0, None)], (this, *bufs))
    copied = [n for n, a in e.calls if n in ("stub_0x7bf2aa", "stub_0x7bf2f0")]
    assert not copied
    SRC[key, wh, brand, tv, rm] = dict(e.copy_src)  # what CNMR hands the copy helpers (= profile source data)
    ifo = e.alloc(struct.pack("<3I", 0, 0, this))                    # If object: [+8] = rec object
    out = Q.STK - 0x100 + 0x200                                     # caller-frame local, above callee stack
    r = e.run(IF_GPIR, [(IF_GPIR, None), (GPIR, None), (PROF, None), (GAR, PROF)], (ifo, out), fill=fill)
    prof = bytes(e.mu.mem_read(out, 0x40))
    dropped_total.extend(e.dropped_reads)
    return cnmr, r, prof, e.u32(this + 0xD8)


# 0x8EBC30's real input is a struct copied from this+0x3A0..0x3C4 (M4MainRec 0x9191F4, only when bytes
# this+0x320 and this+0x39A are set), not this profile: its result here is a control only (design R19)
CVCT = {0x8EBB30: "M4MainRec CreateVideoCodecType (pool 0x8EBC28)", 0x8EBC30: "M4SubRec/PxMainRec"}


def codec_type(key, prof):
    """CloseRecFile 0x9131BA vt[0xE0] -> these checkers, run on the chain's real profile bytes."""
    e = PEmu(key)
    res = {}
    for fn in CVCT:
        p, o = e.alloc(prof), e.alloc(struct.pack("<I", 0xA5A5A5A5))
        res[fn] = (e.run(fn, [(fn, None)], (p, o)), e.u32(o))
    dropped_total.extend(e.dropped_reads)
    return res


# same 100 inputs as s3_b3_uni.py: record mode 0x30..0x33, 0x38 x brand XAVC/MSNV x TV system 0..9
INPUTS = [(rm, br, tv) for rm in (0x30, 0x31, 0x32, 0x33, 0x38) for br in (0x58415643, 0x4D534E56)
          for tv in range(10)]
CASES = (("stock", 0x08700F00), ("b3", 0x08700C80), ("n8", 0x08700C80), ("n8b", 0x08700C80),
         ("n8", 0x08700F00), ("n8b", 0x08700F00))
n_ok = n_skip = 0
cvct_seen = set()
for rm, brand, tv in INPUTS:
    ref = {}
    for key, wh in CASES:
        for fill in FILLS:
            cnmr, r, prof, wh_obj = chain(key, wh, brand, tv, rm, fill)
            ref[key, wh, fill] = (cnmr, r, prof, None if prof is None else struct.unpack_from("<I", prof, 8)[0])
    # Rec cannot carry 3840 while ON: SetRecAttribute (B2 0x7C9868) rejects it
    assert all(ref[k, 0x08700F00, f][0][0] == "SRA" for k in ("n8", "n8b") for f in FILLS)
    s0, s5 = ref["stock", 0x08700F00, 0], ref["stock", 0x08700F00, 0xA5]
    b0, b5 = ref["b3", 0x08700C80, 0], ref["b3", 0x08700C80, 0xA5]
    if s0[0] != 0:                                  # CNMR fails on stock: close path never reached
        assert all(ref[k, 0x08700C80, f][0] == s0[0] for k in ("b3", "n8", "n8b") for f in FILLS)
        n_skip += 1
        continue
    n_ok += 1
    assert s0[1] == s5[1] == 0 and s0[3] == s5[3] == 1                               # stock 4K -> 16:9
    assert b0[0] == 0 and b0[3] == 0 and b5[3] == 0xA5A5A5A5                           # stale: follows the stack
    for fix in ("n8", "n8b"):
        for fill in FILLS:
            c, r, prof, asp = ref[fix, 0x08700C80, fill]
            assert c == 0 and r == 0 and asp == 1
            sp = ref["stock", 0x08700F00, fill][2]
            d = [i for i in range(0x40) if sp[i] != prof[i]]
            assert d == [4, 5], d                                                     # only width (+4) differs
    cs = codec_type("stock", s5[2])
    for fix in ("n8", "n8b"):
        cf = codec_type(fix, ref[fix, 0x08700C80, 0xA5][2])
        assert cf == cs, (rm, brand, tv, fix, cs, cf)
    # negative control: the 3200 profile on the STOCK image (pool 0x8EBC28 = 3840) fails M4MainRec
    assert codec_type("stock", ref["n8b", 0x08700C80, 0xA5][2])[0x8EBB30][0] == ERR
    cvct_seen.add(tuple(sorted((hex(k), hex(v[0]), hex(v[1])) for k, v in cs.items())))
    if n_ok <= 2:
        print(f"  rm {rm:#x} brand {brand:#x} tv {tv}: stock aspect 1; B3 aspect 0 (zero stack) / "
              f"0xa5a5a5a5 (0xA5 stack); N8 and N8b aspect 1, profile = stock except width")
print(f"  {len(INPUTS)} inputs: {n_ok} reach the close path (all asserted as above), {n_skip} fail in CNMR on "
      f"stock too (same return on B3/N8/N8b)")
print("\n== 4. CreateVideoCodecType checkers on the chain's profile (CloseRecFile 0x9131BA, before 0x912A56)")
print("  (0x8EBC30 is fed the main profile here, not its real input -> its 0xB0810001 is a harness artefact, R19)")
print(f"  stock/3840 vs N8 and N8b/3200: (ret, out) identical on all {n_ok} inputs; distinct results seen:")
for s in sorted(cvct_seen):
    print("   ", s)
print("  negative control: 3200 profile on the stock image (0x8EBC28 = 3840) -> 0x8EBB30 0xb0810001 on all"
      " -> B2 0x8EBC28 is REQUIRED on the normal close path")

# ---- 5. Repair path: If 0x7D4FB0 -> mp4FileLib_Play::GetProfileInfoForRepair 0x7C23EC ---------------------
print("\n== 5. GetProfileInfoForRepair 0x7C23EC (via If 0x7D4FB0), real code; file parser 0x7DAEE8 stood in")
REPAIR, IF_REPAIR, PARSER = 0x7C23EC, 0x7D4FB0, 0x7DAEE8


def repair(key, src, fill):
    """Run the real repair-side profile build. The MP4 parser 0x7DAEE8 (stubbed) hands back the structs the
    record side gave the copy helpers (src): Inferred that it reads back what was recorded. 0x7C600C and
    0x7C5C68 (frame/time info) stay stubbed (return 0, outputs left 0)."""
    e = PEmu(key)
    play = e.alloc(bytes(0x100))

    def parser(mu):                                    # 0x7DAEE8(r0, r1, r2, r3, [sp] -> src 0x7BF2AA, [sp+4] -> src 0x7BF2F0)
        sp = mu.reg_read(A.UC_ARM_REG_SP)
        a0, a1 = struct.unpack("<2I", mu.mem_read(sp, 8))
        mu.mem_write(a0, src[0x7BF2AA])
        mu.mem_write(a1, src[0x7BF2F0])
        e.calls.append(("parser", [a0, a1, 0, 0]))
        return e._ret(0)
    e.fake[PARSER] = parser
    out = Q.STK - 0x100 + 0x200
    runs = [(IF_REPAIR, None), (REPAIR, None), (0x7BF2AA, None), (0x7BF2F0, None), (PROF, None), (GAR, PROF)]
    r = e.run(IF_REPAIR, runs, (e.alloc(struct.pack("<2I", 0, play)), out), fill=fill)
    assert any(n == "parser" for n, _ in e.calls), "parser stand-in not reached"
    dropped_total.extend(e.dropped_reads)
    return r, bytes(e.mu.mem_read(out, 0x40))


n_rep = 0
for rm, brand, tv in INPUTS:
    s40, b32 = SRC.get(("stock", 0x08700F00, brand, tv, rm)), SRC.get(("n8b", 0x08700C80, brand, tv, rm))
    if not s40 or len(s40) < 2:                        # CNMR failed before the copy: nothing recorded to repair
        continue
    n_rep += 1
    for fill in FILLS:
        rs, ps = repair("stock", s40, fill)            # stock firmware repairs a stock 4K clip
        rn, pn = repair("n8b", s40, fill)              # mod ON (N8b) repairs a stock 4K clip
        rb, pb = repair("n8b", b32, fill)              # mod ON repairs a 3200 clip
        ro, po = repair("stock", b32, fill)            # mod OFF repairs a 3200 clip (residual R8)
        assert rs == rn == rb == 0 and ro == 0, (rm, brand, tv, fill, rs, rn, rb, ro)
        asp = lambda p: struct.unpack_from("<I", p, 8)[0]
        assert ps == pn and asp(ps) == 1, (rm, brand, tv, fill)                          # N8b: 3840 unchanged
        assert asp(pb) == 1 and [i for i in range(0x40) if pb[i] != ps[i]] == [4, 5], (rm, brand, tv, fill)
        assert asp(po) == (0 if fill == 0 else 0xA5A5A5A5), (rm, brand, tv, fill, hex(asp(po)))  # OFF: stale
assert n_rep == 72, n_rep
print(f"  {n_rep} inputs with a recorded clip x stack fills 0x00/0xA5, all asserted:")
print("  - stock 4K clip: stock firmware and N8b give byte-identical repair profiles (aspect 1)")
print("  - 3200 clip with N8b: aspect 1, profile = stock 4K's except width (+4)")
print("  - 3200 clip with the mod OFF (stock firmware): aspect left unwritten = stack bytes (R8)")

assert not dropped_total, [hex(a) for a in dropped_total]
print("\n  dropped B2 addresses (0x7C7FD0, 0xA2F114..54) read: never")
print("""
VERDICT (asserted above):
- 0x8EBF40 accepts aspect 0/1 only; anything else = CloseRecFile error 0xB0810001.
- B3 without a fix: 3200 clip profile+8 is never written; value = stack contents (0 with a zero stack,
  0xA5A5A5A5 with a 0xA5 stack) -> CloseRecFile success depends on leftover stack bytes.
- N8 (0x7BF390 70->48): 3200 -> 1 (16:9); stock 3840 -> unwritten while ON. Rec cannot close a 3840
  clip while ON (SetRecAttribute rejects it), so the flaw moves to GetProfileInfoForRepair of a stock
  4K clip while ON.
- N8b (0x7BF392 0A->0B): 3200 -> 1 and 3840 -> 1; the profile struct for 3200 equals stock 3840's byte
  for byte except the width (+4); differs from stock only for h=2160 widths stock left unwritten.
- Repair path run for real (GetProfileInfoForRepair 0x7C23EC + copy helpers + profile builder + GetAspectRatio):
  N8b leaves a stock 4K clip's repair profile byte-identical to stock; a 3200 clip gets aspect 1 with N8b. With
  the mod OFF the aspect is left unwritten: emulated from If 0x7D4FB0 that is the buffer's old bytes; the real
  caller 0x91D93C clears the buffer first (0x8EA790(buf, 0, 0x250) at 0x91D964), so on the camera it would
  be 0 (Inferred from the listing, not emulated) (R8).
LIMITS: the repair run's MP4 parser 0x7DAEE8 is stood in: it hands back the structs the record side gave
  the copy helpers (Inferred: it reads back what was recorded); 0x7C600C / 0x7C5C68 stay stubbed (0).
  Every exit from the real ranges is asserted to be a direct call to the stubbed address.""")
