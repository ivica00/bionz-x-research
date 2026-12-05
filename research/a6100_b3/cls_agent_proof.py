"""agent proof (read-only emulation of ORIGINAL bytes, stock image): pure predicates for 3840x2160 vs 3200x2160.
 A: 0x564554 is3840x2160(this,w,h)   C: 0x1FEF9C classify(codec,.., packed, stackA, stackB=out ptr)
 G: 0x27DA0C remap(this, packed, *aspect, *found)"""
import contextlib, io, struct
with contextlib.redirect_stdout(io.StringIO()):
    from research.a6100_b3 import q3_emulate as Q
L, IMG, Emu = Q.L, Q.IMG, Q.Emu

def new():
    return Emu(False)   # False = stock image (b2 flag in q3_emulate)

res = []
# A
for w, h in ((3840, 2160), (3200, 2160), (3840, 2000)):
    e = new(); r = e.call(0x564554, 0x56456e, (0, w, h))
    res.append(("A is3840x2160", w, h, r))
    if (w, h) == (3840, 2160): assert r == 1
    else: assert r == 0
# C: codec not JPEG/EXMP/WSRA (use 'AVC1'), several packed sizes, stack args (p10001 flag, out ptr)
for packed in (0x0F000870, 0x0C800870, 0x07800438):
    for flag in (0x10001, 0x20002):
        e = new(); out = e.alloc(bytes(8))
        r = e.call(0x1FEF9C, 0x1FF064, (0x41564331, 0, 0, packed), stack_args=(flag, out))
        res.append(("C classify", hex(packed), hex(flag), "out=%d" % e.u32(out)))
        # measured 2026-12-04: 3840x2160 / 1920x1080 -> 2 with flag 0x10001; everything else -> 4. C makes no calls:
        # the "AspectRatio Not Found" log sits in its callers (0x1B9198 etc.), gated by [r6+0x30] (not run here)
        assert e.u32(out) == (2 if flag == 0x10001 and packed != 0x0C800870 else 4), (hex(packed), hex(flag))
        assert not e.calls, e.calls
# G: table remap, aspect in=2 and others
for packed in (0x0F000870, 0x0C800870):
    for asp in (2, 0, 1):
        e = new(); pk = e.alloc(struct.pack("<I", packed)); a = e.alloc(struct.pack("<I", asp)); f = e.alloc(bytes([0xAA, 0, 0, 0]))
        r = e.call(0x27DA0C, 0x27DA62, (0, packed, a, f))
        # r1=packed value (cmp r5,r1 with table key), r2 = pointer to aspect, r3 = found byte ptr
        res.append(("G remap", hex(packed), "aspect_in=%d" % asp, "aspect_out=%d" % e.u32(a), "foundbyte=%d" % e.mu.mem_read(f, 1)[0], "ret=%d" % r))
        # measured 2026-12-04: only 3840x2160 with aspect 2 is remapped (-> 1, found byte untouched); 3200 keeps
        # the aspect it came with in every case (table 0x968934 has no 3200 row)
        exp = (1, 0xAA) if (packed, asp) == (0x0F000870, 2) else (asp, 0)
        assert r == 0 and (e.u32(a), e.mu.mem_read(f, 1)[0]) == exp, (hex(packed), asp, e.u32(a))
for x in res: print(*x)
