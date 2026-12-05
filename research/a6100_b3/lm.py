"""Shared read-only helpers for the ILCE-6100 1.00 libmpr.so offline study.
Reads the library named by A6100_LIBMPR (never copies it), checks its SHA-256, gives
disassembly, .dynsym names, .ARM.exidx function starts and simple xref scans."""
import bisect, hashlib, struct
import os
from pathlib import Path
import capstone as cs
from elftools.elf.elffile import ELFFile

# ILCE-6100 1.00 libmpr.so (E9106); not in the repository, supply your own copy
PATHS = {"a6100": Path(os.environ.get("A6100_LIBMPR", "a6100-libmpr.so"))}
PINS = {"a6100": "2a6ed00d3b0413025aeb0f96943b0a4411131057f62cb27b14f8f1fb6c0fee5e"}


class Lib:
    def __init__(self, name):
        self.lname = name
        self.path = PATHS[name]
        if not self.path.is_file():
            raise SystemExit(f"set A6100_LIBMPR to the ILCE-6100 1.00 libmpr.so (SHA-256 {PINS[name]})")
        self.b = self.path.read_bytes()
        assert hashlib.sha256(self.b).hexdigest() == PINS[name], name
        elf = ELFFile(open(self.path, "rb"))
        self.secs = {s.name: (s["sh_addr"], s["sh_size"], s["sh_offset"]) for s in elf.iter_sections()}
        self.loads = [(p["p_vaddr"], p["p_offset"], p["p_filesz"]) for p in elf.iter_segments() if p["p_type"] == "PT_LOAD"]
        self.sym = {}      # addr(even) -> name
        self.byname = {}
        for s in elf.get_section_by_name(".dynsym").iter_symbols():
            if s["st_value"] and s["st_info"]["type"] in ("STT_FUNC", "STT_OBJECT"):
                a = s["st_value"] & ~1
                self.sym.setdefault(a, s.name)
                self.byname[s.name] = a
        # imports: .rel.plt JUMP_SLOT got slot -> name; PLT stub address -> name (ARM stubs decoded)
        dsym = elf.get_section_by_name(".dynsym")
        got2name = {r["r_offset"]: dsym.get_symbol(r["r_info_sym"]).name
                    for r in elf.get_section_by_name(".rel.plt").iter_relocations()}
        self.plt = {}
        pa, pn, _ = self.secs[".plt"]
        rot = lambda w: ((w & 0xFF) >> ((w >> 8 & 0xF) * 2)) | ((w & 0xFF) << (32 - (w >> 8 & 0xF) * 2)) & 0xFFFFFFFF
        for va in range(pa, pa + pn - 8, 4):   # add ip,pc,#a ; add ip,ip,#b ; ldr pc,[ip,#c]!
            w0, w1, w2 = struct.unpack_from("<3I", self.b, va)
            if w0 & 0xFFFFF000 == 0xE28FC000 and w1 & 0xFFFFF000 == 0xE28CC000 and w2 & 0xFFFFF000 == 0xE5BCF000:
                got = va + 8 + rot(w0 & 0xFFF) + rot(w1 & 0xFFF) + (w2 & 0xFFF)
                nm = got2name.get(got, f"got{got:#x}")
                self.plt[va] = nm
                if struct.unpack_from("<I", self.b, va - 4)[0] == 0x46C04778:   # thumb 'bx pc; nop'
                    self.plt[va - 4] = nm
        self._bli = _bl_index(self)   # BL/BLX targets are function starts .ARM.exidx misses (leaf fns)
        self.funcs = sorted(set(self._exidx()) | {a for a in self.sym if self.in_text(a)}
                            | {a for a in self._bli if self.in_text(a)})
        self.md = cs.Cs(cs.CS_ARCH_ARM, cs.CS_MODE_THUMB)
        self.md.detail = True

    # ---- address <-> file
    def off(self, va):
        for v, o, n in self.loads:
            if v <= va < v + n:
                return va - v + o
        raise ValueError(hex(va))

    def u8(self, va): return self.b[self.off(va)]
    def u16(self, va): return struct.unpack_from("<H", self.b, self.off(va))[0]
    def u32(self, va): return struct.unpack_from("<I", self.b, self.off(va))[0]
    def s32(self, va): return struct.unpack_from("<i", self.b, self.off(va))[0]

    def in_text(self, a):
        t, n, _ = self.secs[".text"]
        return t <= a < t + n

    def _exidx(self):
        a, n, o = self.secs[".ARM.exidx"]
        out = []
        for i in range(0, n, 8):
            w = struct.unpack_from("<I", self.b, o + i)[0]
            prel = (w ^ 0x40000000) - 0x40000000 if w & 0x40000000 else w  # sign-extend prel31
            prel = w & 0x7FFFFFFF
            if prel & 0x40000000:
                prel -= 0x80000000
            out.append((a + i + prel) & 0xFFFFFFFF)
        return out

    def func_of(self, va):
        i = bisect.bisect_right(self.funcs, va) - 1
        return self.funcs[i] if i >= 0 else None

    def func_end(self, start):
        i = bisect.bisect_right(self.funcs, start)
        return self.funcs[i] if i < len(self.funcs) else start + 0x400

    def name(self, va):
        f = self.func_of(va)
        s = self.sym.get(f, "?")
        return f"{s}+{va - f:#x}" if f is not None else "?"

    # ---- disassembly
    def dis(self, va, n=None, end=None, count=0):
        end = end or va + (n or 0x40)
        return list(self.md.disasm(self.b[self.off(va):self.off(va) + (end - va)], va, count))

    def pr(self, va, n=None, end=None, mark=()):
        for i in self.dis(va, n, end):
            m = " <==" if i.address in mark else ""
            print(f"  {i.address:08x}: {i.bytes.hex():<9} {i.mnemonic:<8} {i.op_str}{m}")

    # ---- xrefs: PC-relative literal loads and ADR/ADD-PC whose computed address == target
    def lit_refs(self, target, lo=None, hi=None):
        """16-bit ldr rX,[pc,#i] / 32-bit ldr.w rX,[pc,#+-i] whose literal address == target."""
        t, n, _ = self.secs[".text"]
        lo, hi = lo or t, hi or t + n
        o0 = self.off(lo)
        b = self.b
        hits = []
        for va in range(lo, hi, 2):
            o = o0 + (va - lo)
            hw = b[o] | b[o + 1] << 8
            if hw & 0xF800 == 0x4800:
                if ((va + 4) & ~3) + (hw & 0xFF) * 4 == target:
                    hits.append(va)
            elif hw & 0xFF7F == 0xF85F:
                hw2 = b[o + 2] | b[o + 3] << 8
                imm = hw2 & 0xFFF
                lit = ((va + 4) & ~3) + (imm if hw & 0x80 else -imm)
                if lit == target:
                    hits.append(va)
        return hits

    def pcrel_value_refs(self, target, slack=0):
        """Find literal words L in .text such that (pc_of_add_rX_pc + L) lands on target..target+slack
        (the PIC idiom: ldr rX,[pc,#i]; ...; add rX,pc). Returns [(ldr_va, add_va, value)]."""
        t, n, _ = self.secs[".text"]
        o0 = self.off(t)
        b = self.b
        hits = []
        for va in range(t, t + n - 2, 2):
            o = o0 + (va - t)
            hw = b[o] | b[o + 1] << 8
            if hw & 0xF800 != 0x4800:
                continue
            rd = (hw >> 8) & 7
            lit = ((va + 4) & ~3) + (hw & 0xFF) * 4
            try:
                L = self.u32(lit)
            except ValueError:
                continue
            for k in range(2, 24, 2):  # add rd, pc within 12 instructions
                h2 = struct.unpack_from("<H", b, o + k)[0]
                if h2 & 0xFF78 == 0x4478 and ((h2 & 7) | ((h2 >> 4) & 8)) == rd:
                    v = (va + k + 4 + L) & 0xFFFFFFFF
                    if target <= v <= target + slack:
                        hits.append((va, va + k, v))
                    break
        return hits


def _bl_index(L):
    """every Thumb-2 BL / BLX(imm) in .text: target -> [call sites]. (Raw halfword scan; may include
    a few false positives inside literal pools, each reported site is disassembled before use.)"""
    t, n, _ = L.secs[".text"]
    b = L.b
    idx = {}
    for va in range(t, t + n - 4, 2):
        h1 = b[va] | b[va + 1] << 8
        if h1 & 0xF800 != 0xF000:
            continue
        h2 = b[va + 2] | b[va + 3] << 8
        if h2 & 0xD000 not in (0xD000, 0xC000):
            continue
        s = (h1 >> 10) & 1
        j1, j2 = (h2 >> 13) & 1, (h2 >> 11) & 1
        i1, i2 = 1 - (j1 ^ s), 1 - (j2 ^ s)
        off = (s << 24) | (i1 << 23) | (i2 << 22) | ((h1 & 0x3FF) << 12) | ((h2 & 0x7FF) << 1)
        if s:
            off -= 1 << 25
        tgt = va + 4 + off
        if h2 & 0xD000 == 0xC000:
            tgt &= ~3
        idx.setdefault(tgt, []).append(va)
    return idx


def callers(L, target):
    if not hasattr(L, "_bli"):
        L._bli = _bl_index(L)
    return L._bli.get(target, [])


def cstr(L, va):
    try:
        o = L.off(va)
        e = L.b.index(b"\0", o)
        s = L.b[o:e]
        return s.decode("latin1") if 0 < len(s) < 200 and all(32 <= c < 127 or c in (9, 10) for c in s) else None
    except (ValueError, IndexError):
        return None


def pool_strings(L, f, end=None):
    """strings pointed to by literal words in the function's span"""
    end = end or L.func_end(f)
    out = []
    for a in range(f & ~3, end, 4):
        s = cstr(L, L.u32(a))
        if s:
            out.append((a, s))
    return out
