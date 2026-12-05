"""Q3: run the real a6100 libmpr.so (2a6ed00d) code in Unicorn, stock bytes vs stock+B2 patches.

Image: both PT_LOADs mapped at link address (base 0), so absolute literal words (normally fixed up by
R_ARM_RELATIVE with load base) are already correct. No relocation processing needed at base 0.

Stubs (any call that leaves the function under test): every BL/BLX target that is not in the
'run' set returns r0=0 immediately; the call is logged with its first 4 args. That covers the
log/trace helpers (0x7be3c4, 0x7be308, 0x7be42c, 0x7be520, 0x7beb14, 0x7bbd98, 0x7bbd54, 0x258784,
0x7d2af4 error logger, 0x7be47c, ...). Exception: PLT memcpy (0x190f8c) is implemented for real.
Each stubbed call is printed so you can see the error-logger arguments (file, line, code)."""
import struct, sys
import unicorn as uc
from unicorn import arm_const as A
from research.a6100_b3.lm import Lib, cstr

L = Lib("a6100")
B2_U32 = [0xA2F114, 0xA2F124, 0xA2F134, 0xA2F144, 0xA2F154, 0xA59E78]
B2_U16 = [0x7C7FD0, 0x7C9868, 0x8EBC28, 0xA5A0C4]
ENC4K = 0x870266
STK, HEAP, STOP = 0x20000000, 0x30000000, 0x0FFFF000
MEMCPY = 0x190F8C


def image(b2):
    img = bytearray(0xC20000 + 0xD0000)
    for v, o, n in L.loads:
        img[v:v + n] = L.b[o:o + n]
    if b2:
        assert img[ENC4K:ENC4K + 4] == bytes.fromhex("4ff47063")
        img[ENC4K:ENC4K + 4] = bytes.fromhex("40f68043")      # movw r3,#3200 (F640 4380)
        for a in B2_U32:
            assert struct.unpack_from("<I", img, a)[0] == 3840
            struct.pack_into("<I", img, a, 3200)
        for a in B2_U16:
            assert struct.unpack_from("<I", img, a)[0] == 0x08700F00
            struct.pack_into("<I", img, a, 0x08700C80)
    return bytes(img)


IMG = {False: image(False), True: image(True)}


class Emu:
    def __init__(self, b2):
        self.mu = mu = uc.Uc(uc.UC_ARCH_ARM, uc.UC_MODE_THUMB)
        img = IMG[b2]
        mu.mem_map(0, len(img))
        mu.mem_write(0, img)
        mu.mem_map(STK - 0x40000, 0x80000)
        mu.mem_map(HEAP, 0x100000)
        mu.mem_map(STOP, 0x1000)
        self.calls = []
        self.lo = self.hi = 0
        mu.hook_add(uc.UC_HOOK_CODE, self._hook)
        self.heap = HEAP

    def alloc(self, data):
        a = self.heap
        self.mu.mem_write(a, bytes(data))
        self.heap += (len(data) + 0x3F) & ~0x3F
        return a

    def _ret(self, val):
        mu = self.mu
        lr = mu.reg_read(A.UC_ARM_REG_LR)
        mu.reg_write(A.UC_ARM_REG_R0, val)
        mu.reg_write(A.UC_ARM_REG_PC, lr)   # bit0 set -> unicorn resumes in Thumb state

    def _hook(self, mu, addr, size, _):
        if self.lo <= addr < self.hi or addr >= STOP:
            return
        args = [mu.reg_read(r) for r in (A.UC_ARM_REG_R0, A.UC_ARM_REG_R1, A.UC_ARM_REG_R2, A.UC_ARM_REG_R3)]
        if addr in (MEMCPY, MEMCPY + 4):
            mu.mem_write(args[0], bytes(mu.mem_read(args[1], args[2])))
            self.calls.append(("memcpy", args))
            return self._ret(args[0])
        self.calls.append((L.plt.get(addr) or f"stub_{addr:#x}", args))
        self._ret(0)

    def call(self, fn, end, args, stack_args=()):
        mu = self.mu
        self.lo, self.hi = fn, end
        sp = STK - 0x100
        for i, v in enumerate(stack_args):
            mu.mem_write(sp + 4 * i, struct.pack("<I", v))
        mu.reg_write(A.UC_ARM_REG_SP, sp)
        for r, v in zip((A.UC_ARM_REG_R0, A.UC_ARM_REG_R1, A.UC_ARM_REG_R2, A.UC_ARM_REG_R3), args):
            mu.reg_write(r, v)
        mu.reg_write(A.UC_ARM_REG_LR, STOP | 1)
        self.calls = []
        mu.emu_start(fn | 1, STOP, count=20000)
        return mu.reg_read(A.UC_ARM_REG_R0)

    def u16(self, a): return struct.unpack("<H", self.mu.mem_read(a, 2))[0]
    def u32(self, a): return struct.unpack("<I", self.mu.mem_read(a, 4))[0]

    def errlog(self):
        """(file,line,code) of error-logger stubs called with (char* file, line, code)"""
        out = []
        for nm, a in self.calls:
            s = cstr(L, a[0]) if a[0] < 0xC00000 else None
            if s and s.endswith(".cpp") and a[1] < 0x10000:
                out.append(f"{s}:{a[1]:#x} code={a[2]:#x}")
        return out


def tag(b2): return "B2   " if b2 else "stock"


# ---------------------------------------------------------------- 1. GetPictureSize
print("== 1. MprLibCore::GetPictureSize(res, &w, &h)  fn 0x87022c")
for b2 in (False, True):
    e = Emu(b2)
    row = []
    for res in range(0, 13):
        o = e.alloc(b"\0" * 8)
        r = e.call(0x87022C, 0x8702D4, (res, o, o + 2))
        row.append(f"{res}:{e.u16(o)}x{e.u16(o + 2)}" if r == 1 else f"{res}:ret{r}")
    print(f"  {tag(b2)} " + "  ".join(row))

# ---------------------------------------------------------------- 2. (w,h,kind) -> id search
print("\n== 2. AviSeqCommon (w,h,kind)->id search  fn 0x271128 (map 0x96AC34, NOT patched by B2)")
SEARCH = {}
for b2 in (False, True):
    e = Emu(b2)
    for w, h, k in ((3840, 2160, 0), (3840, 2160, 1), (3200, 2160, 0), (3200, 2160, 1), (1920, 1080, 1)):
        out = e.alloc(b"\xEE" * 4)
        r = e.call(0x271128, 0x2711A8, (0, w, h, k), stack_args=(out,))
        SEARCH[(b2, w, k)] = r
        print(f"  {tag(b2)} ({w},{h},kind={k}) -> ret {r:#x}  id={e.u32(out):#x}  {'PASS' if r == 0 else 'MISS'}  {e.errlog()}")

# ---------------------------------------------------------------- 3. xavc (rate,(w,h))->id validator
print("\n== 3. xavcIfo_DbGlobal (rate,(w,h))->id  fn 0x8ebb30 (literal 0x8EBC28 patched by B2)")
for b2 in (False, True):
    e = Emu(b2)
    for wh in (0x08700F00, 0x08700C80):
        res = []
        for rate in (8, 9, 16, 19, 20):
            s = e.alloc(struct.pack("<II", rate, wh))
            out = e.alloc(b"\xEE" * 4)
            r = e.call(0x8EBB30, 0x8EBC1C, (s, out))
            res.append(f"rate{rate}:{'id=%d' % e.u32(out) if r == 0 else 'ERR %#x' % r}")
        print(f"  {tag(b2)} ({wh & 0xFFFF}x{wh >> 16}) " + "  ".join(res))

# ---------------------------------------------------------------- 4. mp4FileLib_Rec::SetRecAttribute whitelist
print("\n== 4. mp4FileLib_Rec::SetRecAttribute(this, attr)  fn 0x7c926c (literal 0x7C9868 patched by B2)")
print("     attr: recMode[+0]=0x38, progressive[+4]=1, codec[+8]=3, (w,h)[+0xc], [+0x14]=1, rate[+0x28]=2")


def make_attr(wh, recmode=0x38, codec=3, rate=2, f14=1):
    a = bytearray(0x40)
    struct.pack_into("<I", a, 0, recmode)
    struct.pack_into("<I", a, 4, 1)
    struct.pack_into("<I", a, 8, codec)
    struct.pack_into("<I", a, 0xC, wh)
    struct.pack_into("<I", a, 0x14, f14)
    struct.pack_into("<I", a, 0x28, rate)
    return a


SRA_END, GRA, GRA_END = 0x7C98D0, 0x7CAE4C, 0x7CAEF0
CHAIN = {}
for b2 in (False, True):
    for wh in (0x08700F00, 0x08700C80):
        e = Emu(b2)
        this = e.alloc(b"\0" * 0x200)
        attr = e.alloc(make_attr(wh))
        r = e.call(0x7C926C, SRA_END, (this, attr))
        stored = e.u32(this + 0x58 + 0xC)
        print(f"  {tag(b2)} attr {wh & 0xFFFF}x{wh >> 16}: ret {r:#x} {'PASS' if r == 0 else 'FAIL'}"
              f"  this+0x64(stored w,h)={stored:#010x}  {e.errlog()}")
        # chain: GetRecAttribute copies this+0x58 -> out; OpenRecFile puts out+0xc/+0xe into
        # profile+8/+0xa; RecStartXavcContent passes them to 0x271128
        if r == 0:
            tv, fps, out = e.alloc(b"\0" * 4), e.alloc(b"\0" * 4), e.alloc(b"\0" * 0x40)
            e.call(GRA, GRA_END, (this, tv, fps, out))
            w, h = e.u16(out + 0xC), e.u16(out + 0xE)
            o2 = e.alloc(b"\xEE" * 4)
            r2 = e.call(0x271128, 0x2711A8, (0, w, h, 1), stack_args=(o2,))
            CHAIN[(b2, wh)] = ("SetRecAttribute PASS", f"GetRecAttribute -> {w}x{h}",
                               f"0x271128 -> {'id %d' % e.u32(o2) if r2 == 0 else 'MISS %#x' % r2}")
        else:
            CHAIN[(b2, wh)] = (f"SetRecAttribute FAIL {r:#x}",)

print("\n== 5. chain SetRecAttribute -> GetRecAttribute -> (w,h,kind=1)->id, per input (w,h)")
for k, v in CHAIN.items():
    print(f"  {tag(k[0])} input {k[1] & 0xFFFF}x{k[1] >> 16}: " + " | ".join(v))

# ---------------------------------------------------------------- 6. GetAspectRatio (no error path)
print("\n== 6. mp4FileLib Play 'Aspect Info' classifier  fn 0x7c7e84 (literal 0x7C7FD0 patched by B2)")
for b2 in (False, True):
    e = Emu(b2)
    for wh in (0x08700F00, 0x08700C80):
        s = e.alloc(b"\0" * 0xC + struct.pack("<I", wh) + b"\0" * 0x10)
        asp, flg = e.alloc(struct.pack("<I", 0xDEAD)), e.alloc(b"\x77")
        r = e.call(0x7C7E84, 0x7C7F94, (0, s, asp, flg))
        print(f"  {tag(b2)} {wh & 0xFFFF}x{wh >> 16}: ret {r}  aspect_out={e.u32(asp):#x} (0xdead = left unwritten)")

# ---------------------------------------------------------------- 7. what-if (NOT a tested fix)
print("\n== 7. what-if, offline only: B2 + map 0x96AC34 rows 0/1 width 3840->3200 (u16 @0x96AC34, @0x96AC40)")
MAPX = bytearray(IMG[True])
for a in (0x96AC34, 0x96AC40):
    assert struct.unpack_from("<HH", MAPX, a) == (3840, 2160)
    struct.pack_into("<H", MAPX, a, 3200)
IMG["mapx"] = bytes(MAPX)
e = Emu("mapx")
this, attr = e.alloc(bytes(0x200)), e.alloc(make_attr(0x08700C80))
r = e.call(0x7C926C, SRA_END, (this, attr))
tv, fps, out = e.alloc(bytes(4)), e.alloc(bytes(4)), e.alloc(bytes(0x40))
e.call(GRA, GRA_END, (this, tv, fps, out))
w, h = e.u16(out + 0xC), e.u16(out + 0xE)
ids = []
for k in (0, 1):
    o2 = e.alloc(bytes([0xEE] * 4))
    r2 = e.call(0x271128, 0x2711A8, (0, w, h, k), stack_args=(o2,))
    ids.append(e.u32(o2) if r2 == 0 else r2)
print(f"  input 3200x2160: SetRecAttribute ret {r:#x} | GetRecAttribute -> {w}x{h} | ids kind0/1 = {ids}")
assert r == 0 and ids == [13, 14]

# ---------------------------------------------------------------- self-checks (the proof)
assert SEARCH[(False, 3840, 0)] == 0 and SEARCH[(True, 3840, 0)] == 0
assert SEARCH[(False, 3200, 1)] == 0x32000002 and SEARCH[(True, 3200, 1)] == 0x32000002
assert CHAIN[(False, 0x08700F00)][2].endswith("id 14")
assert CHAIN[(True, 0x08700F00)][0].startswith("SetRecAttribute FAIL 0xb0810001")
assert CHAIN[(True, 0x08700C80)][2] == "0x271128 -> MISS 0x32000002"
print("\nVERDICT: stock 3840 passes all; B2 fails for BOTH possible inputs "
      "(3840 -> SetRecAttribute 0xB0810001, 3200 -> AviSeq map miss 0x32000002)")
