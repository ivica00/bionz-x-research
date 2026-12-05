"""S3 design proof, round 3 (Unicorn, real a6100 libmpr bytes) on the exact B3 image n8_uni.build("n8b"):
stock + N1..N7 + kept B2 (0x870266, 0x7C9868, 0x8EBC28, 0xA59E78, 0xA5A0C4) + N8b. Dropped B2 writes
(0x7C7FD0, 0xA2F114..54) stay stock and are asserted never read.

Claim: a stored 3200x2160 attribute on B3 runs the same instructions as stock with 3840x2160 through
SetRecAttribute -> GetRecAttribute -> id map 0x271128 -> CreateNewMovieResource (+ real copy helpers
0x7BF2AA/0x7BF2F0) -> If 0x7D45CC -> AddAVCSeqParamSet (real SPS of stock clip C0006; B3: same SPS with width 3200) ->
GetSpsExtAreaInfo -> AddVideoSampleDes with its real args -> MakeVideoSampleDesInfo -> If::GetProfileInfoForRec
(+ profile builder + GetAspectRatio) -> aspect checker 0x8EBF40, on one object. The only trace difference is the
N8b shortcut (0x7BF392 jumps past 0x7BF3AA). All returns are equal; the 0x3000-byte object, the MVSD
output, the profile and the structs handed to the stubbed box writers (0x7DB744 sample entry, 0x7DB934
avcC) differ only in u16 fields that read 3840 on stock and 3200 on B3. On XAVC the avcC handed to
0x7DB934 matches the real stock clip C0006 in every field except level, which is 51 (C0006's) on 28 inputs
and 52 on 8, the same on stock and B3.
Each N-site is asserted executed (N1/N2 = map rows read), and each one is ablated (stock byte back,
everything else B3) to show what it changes (N5: no change on 10 of its 50 inputs, explained in VERDICT).
Every exit from the real ranges is asserted to be an explicit call/branch to the stubbed address.

Limits (also printed): every callee outside the listed real ranges is stubbed (returns 0, no side
effects; names printed); the box writers' own serialisation is not run; N7 runs because MVSD is called directly (REC reach Unknown, design §2).
usage (repository root): python -m research.a6100_b3.s3_b3_uni   (all verdicts asserted)"""
import collections, contextlib, io, struct
import unicorn as uc
with contextlib.redirect_stdout(io.StringIO()):
    from research.a6100_b3 import n8_uni as N                     # runs and asserts the N8 proof (~18 s), registers N.Q.IMG keys
Q, L, A = N.Q, N.L, N.A

# .ARM.exidx splits CreateNewMovieResource at 0x7C9FD8 and 0x7CA8F8 (both mid-function, no prologue);
# its epilogue pop {r4-fp,pc} is at 0x7CAA44 and the next prologue at 0x7CAA58.
CNMR, CNMR_END = 0x7C9AD8, 0x7CAA58
assert L.dis(CNMR_END, count=1)[0].mnemonic == "push.w"
assert L.dis(0x7CAA44, count=1)[0].op_str == "{r4, r5, r6, r7, r8, sb, sl, fp, pc}"
SRA, IDMAP, IDMAP_END, AVSD, MVSD, MVSD_END = 0x7C926C, 0x271128, 0x2711A8, 0x7CB288, 0x7CC98C, 0x7CCA66
GAR, PROF, GPIR, IF_GPIR, CHK = N.GAR, N.PROF, N.GPIR, N.IF_GPIR, N.CHK
OK, ERR = N.OK, N.ERR
GAR_SKIP = 0x7BF3AA                         # stock `bne` after cmp 0x7BF38E; N8b `b 0x7bf3ac` jumps past it
# AVSD's only REC entry: xavcIfo_CommonRec::AddSeqParamSet 0x911FE8 -> If 0x7D45CC -> mp4FileLib_Rec::
# AddAVCSeqParamSet 0x7CB8BC -> GetSpsExtAreaInfo 0x7CB188 (bit readers 0x7CB0E4/0x7CB0FC) -> AVSD @0x7CB9DA
IF_ASPS, ASPS, SPSEXT_LO, VSAMPLE = 0x7D45CC, 0x7CB8BC, 0x7CB0E4, 0x7CC040
# stubbed box writers in AVSD and the pointer arg they get: 0x7DB744(sample entry @r7), 0x7DB934(avcC @r7+0x14)
WRITERS = {0x7DB744: (A.UC_ARM_REG_R2, 0x24), 0x7DB934: (A.UC_ARM_REG_R3, 0x10)}
# real stock ILCE-6100 clip C0006.MP4 (not committed) (sha256 22d1bbd876fea683, 3840x2160 24p, AVC HP@L5.1):
# its avcC SPS, and its avcC fields (version, profile, compat, level, lengthSizeMinusOne, chroma, bitdepths-8)
SPS = bytes.fromhex("27640033acd300f0010fb016a021602800009c68001d4c07750005f5e0000c65d577971ba8002faf0000"
                    "632eabbcb87c22114580")
CLIP_AVCC = {"version": 1, "profile": 100, "compat": 0, "level": 51, "lsz": 3, "ext": 1, "chroma": 1, "bdl": 0, "bdc": 0}


def sps_width_pos(b):
    """(bit offset, value) of pic_width_in_mbs_minus1 in an H.264 High-profile SPS NAL (spec 7.3.2.1.1)."""
    assert b[1] == 100 and b"\0\0\3" not in b[:24]   # no emulation-prevention bytes before the field
    pos = 32                                        # NAL header, profile_idc, constraint flags, level_idc
    def u(n):
        nonlocal pos
        v = int.from_bytes(b, "big") >> (len(b) * 8 - pos - n) & ((1 << n) - 1)
        pos += n
        return v
    def ue():
        z = 0
        while u(1) == 0:
            z += 1
        return (1 << z) - 1 + u(z)
    def se():
        k = ue()
        return (k + 1) // 2 if k & 1 else -(k // 2)
    ue()                                            # seq_parameter_set_id
    assert ue() != 3                                # chroma_format_idc (3 would add a flag)
    ue(), ue(), u(1)                                # bit depths, qpprime_y_zero_transform_bypass
    if u(1):                                        # seq_scaling_matrix_present_flag
        for i in range(8):
            if u(1):
                last = nxt = 8
                for _ in range(16 if i < 6 else 64):
                    if nxt:
                        nxt = (last + se() + 256) % 256
                    last = nxt or last
    ue()                                            # log2_max_frame_num_minus4
    poc = ue()
    assert poc in (0, 2)
    if poc == 0:
        ue()                                        # log2_max_pic_order_cnt_lsb_minus4
    ue(), u(1)                                      # max_num_ref_frames, gaps_in_frame_num_allowed
    p = pos
    return p, ue()


SPS_W_BIT, SPS_W = sps_width_pos(SPS)
assert SPS_W == 3840 // 16 - 1, SPS_W               # parser check: the clip is 3840 wide


def put_ue(b, pos, old, new):
    """b with the ue(v) code at bit pos changed old -> new (codes must have the same length)."""
    n = 2 * (old + 1).bit_length() - 1
    assert n == 2 * (new + 1).bit_length() - 1
    v, size = int.from_bytes(b, "big"), len(b) * 8
    v = v & ~(((1 << n) - 1) << (size - pos - n)) | (new + 1) << (size - pos - n)
    return v.to_bytes(len(b), "big")


# B3 gets the clip SPS with only the width changed to 3200 (200 macroblocks); the encoder's real 3200 SPS may
# differ in other fields too (design R25)
SPS_B3 = put_ue(SPS, SPS_W_BIT, SPS_W, 3200 // 16 - 1)
assert sps_width_pos(SPS_B3) == (SPS_W_BIT, 3200 // 16 - 1) and b"\0\0" not in SPS_B3[:16]
assert [i for i in range(len(SPS)) if SPS[i] != SPS_B3[i]] == [7]   # width bits 49-63; byte 6 bits unchanged

# site -> (patched byte address, step whose trace holds it or "read" for map-row data)
SITES = {"N1": (0x96AC34, "read"), "N2": (0x96AC40, "read"), "N3": (0x7CA1D8, "cnmr"),
         "N4": (0x7CB362, "avsd"), "N5": (0x7CB508, "avsd"), "N6": (0x7CB5F0, "avsd"),
         "N7": (0x7CCA1A, "mvsd"), "N8b": (0x7BF392, "gpira5")}
# code sites: the instruction start (patched byte is +2 for cmp.w N3..N7, +0 for N8b)
INSN = {"N3": 0x7CA1D6, "N4": 0x7CB360, "N5": 0x7CB506, "N6": 0x7CB5EE, "N7": 0x7CCA18, "N8b": 0x7BF392}
B3 = Q.IMG["n8b"]


def revert(name, sites):
    """B3 with the given sites put back to stock bytes (u16 for map rows, one byte otherwise)."""
    img = bytearray(B3)
    for s in sites:
        a, kind = SITES[s]
        n = 2 if kind == "read" else 1
        assert img[a:a + n] != N.STOCK[a:a + n], (s, hex(a))
        img[a:a + n] = N.STOCK[a:a + n]
    Q.IMG[name] = bytes(img)
    return name


ABL = {s: revert("abl_" + s, [s]) for s in SITES}
ABL["N3-N7"] = revert("abl_N3-N7", ["N3", "N4", "N5", "N6", "N7"])     # replaces round-1 map-only control
for a, n in N.DROPPED:
    assert B3[a:a + n] == N.STOCK[a:a + n]
indirect_all = set()   # stub entries via register calls (blx/bx rN), from PEmu
WATCH = {"N1": (0x96AC34, 2), "N2": (0x96AC40, 2), **{f"drop_{a:#x}": (a, n) for a, n in N.DROPPED}}


class TEmu(N.PEmu):
    """PEmu (exit check included) + per-run trace of every executed real-code address + overlap-checked read
    watch on WATCH (unicorn hooks and the Python memcpy stub both covered). The read hooks are ranged: a
    whole-memory MEM_READ hook makes unicorn 2.1.4 apply the stub's fake return late (seen 2026-12-04: the
    0x7DB44C stub ran `push`/`mov r4,r0` first); PEmu._check_exits now fails on any such late return."""
    def __init__(s, key, brand):
        super().__init__(key, brand)
        s.trace, s.reads, s.stubs, s.callog, s.writes, s.sps_max = [], set(), set(), [], [], -1
        s.mu.hook_add(uc.UC_HOOK_CODE, lambda mu, a, sz, _: s.trace.append(a)
                      if a < Q.STOP and any(lo <= a < hi for lo, hi in s.runs) else None)
        for w, wn in WATCH.values():   # -7: an 8-byte access starting before the watched bytes still overlaps
            s.mu.hook_add(uc.UC_HOOK_MEM_READ, lambda mu, acc, a, sz, v, _: s._seen(a, sz), begin=w - 7, end=w + wn - 1)

    def _hook(s, mu, addr, size, _):
        if addr in WRITERS and not any(lo <= addr < hi for lo, hi in s.runs):
            reg, n = WRITERS[addr]                     # what the stubbed box writer is handed (by pointer)
            s.writes.append((hex(addr), bytes(mu.mem_read(mu.reg_read(reg), n))))
        return super()._hook(mu, addr, size, _)

    def _sps_read(s, off, n):
        if s.last is not None and SPSEXT_LO <= s.last < AVSD:          # reads by GetSpsExtAreaInfo + bit readers
            s.sps_max = max(s.sps_max, off + n - 1)

    def _seen(s, a, n):
        s.reads.update(k for k, (w, wn) in WATCH.items() if a < w + wn and w < a + n)

    def step(s, fn, runs, args, stack=(), fill=None):
        if fill is not None:
            s.mu.mem_write(N.STK_LO, bytes([fill]) * N.STK_N)
        for i, v in enumerate(stack):
            s.mu.mem_write(Q.STK - 0x100 + 4 * i, struct.pack("<I", v))
        s.trace = []
        r = s.run(fn, runs, args)
        indirect_all.update(s.indirect)
        for nm, a in s.calls:
            if nm == "memcpy":
                s._seen(a[1], a[2])
            s.stubs.add(nm)
        s.callog.append((fn, tuple((nm, tuple(a)) for nm, a in s.calls)))   # stub args = what writers got
        return r, tuple(s.trace)


def chain(key, wh, brand, tv, rm):
    e = TEmu(key, brand)
    this = e.alloc(bytes(0x3000))
    o, t = {}, {}
    o["sra"], t["sra"] = e.step(SRA, [(SRA, Q.SRA_END)], (this, e.alloc(Q.make_attr(wh, recmode=rm))))
    e.mu.mem_write(this + 0x80, struct.pack("<I", tv))
    g = e.alloc(bytes(0x40))
    o["gra"], t["gra"] = e.step(Q.GRA, [(Q.GRA, Q.GRA_END)], (this, e.alloc(bytes(4)), e.alloc(bytes(4)), g))
    o["wh"] = w, h = e.u16(g + 0xC), e.u16(g + 0xE)
    for k in (0, 1):
        p = e.alloc(bytes([0xEE] * 4))
        r, t[f"id{k}"] = e.step(IDMAP, [(IDMAP, IDMAP_END)], (0, w, h, k), stack=(p,))
        o[f"id{k}"] = e.u32(p) if r == 0 else ("MISS", r)
    bufs = [e.alloc(bytes(0x40)) for _ in range(3)]
    o["cnmr"], t["cnmr"] = e.step(CNMR, [(CNMR, CNMR_END), (0x7BF2AA, None), (0x7BF2F0, None)], (this, *bufs))
    ifo = e.alloc(struct.pack("<3I", 0, 0, this))                    # If object: [+8] = rec object
    # REC entry for AVSD: CommonRec::AddSeqParamSet -> If 0x7D45CC -> AddAVCSeqParamSet(spsId 0, real SPS of a
    # stock 4K clip) -> GetSpsExtAreaInfo (+ bit readers) -> AVSD with the real args it builds
    spsb = SPS if wh == 0x08700F00 else SPS_B3                      # 3840 clip SPS / same with width 3200
    sps = e.alloc(spsb)
    e.mu.hook_add(uc.UC_HOOK_MEM_READ, lambda mu, acc, a, sz, v, _: e._sps_read(a - sps, sz),
                  begin=sps - 7, end=sps + len(spsb) - 1)
    o["avsd"], t["avsd"] = e.step(IF_ASPS, [(IF_ASPS, None), (ASPS, None), (SPSEXT_LO, AVSD), (AVSD, None)],
                                  (ifo, 0, len(spsb), sps))
    o["sps_max"] = e.sps_max
    m = e.alloc(bytes(0x20))
    o["mvsd"], t["mvsd"] = e.step(MVSD, [(MVSD, MVSD_END)], (this, m))
    o["mvsd_out"] = bytes(e.mu.mem_read(m, 0x14))
    o["writers"] = tuple(e.writes)
    # plan item (3), one bounded attempt: first video sample after REC start. mp4FileLib_Rec::AddVideoSample
    # 0x7CC040 (+ helper 0x7CBE50) run for real up to the stubbed libmp4 writer 0x7DBADC. Sample args are
    # placeholders (encoder supplies pts/size/flags on the camera): same on stock and B3.
    vs = e.alloc(bytes(range(256)))
    o["vsample"], t["vsample"] = e.step(VSAMPLE, [(VSAMPLE, None), (0x7CBE50, None)], (this, 0, vs, 0x100),
                                        stack=(1, 0, 0, 0, 0, 0, 0, 0))
    assert o["vsample"] == 0 and "stub_0x7dbadc" in [n for n, _ in e.calls], "AddVideoSample did not reach the writer"
    out = Q.STK - 0x100 + 0x200                                      # caller-frame local, above callee stack
    for fill in N.FILLS:                                              # profile is a stack local in CloseRecFile
        o[f"gpir{fill:x}"], t[f"gpir{fill:x}"] = e.step(
            IF_GPIR, [(IF_GPIR, None), (GPIR, None), (PROF, None), (GAR, PROF)], (ifo, out), fill=fill)
        o[f"prof{fill:x}"] = prof = bytes(e.mu.mem_read(out, 0x40))
        asp = struct.unpack_from("<I", prof, 8)[0]
        c = e.alloc(bytes(4))
        o[f"chk{fill:x}"] = (asp, e.step(CHK, [(CHK, None)], (asp, c))[0])   # CloseRecFile 0x912A5A
    o["this"] = bytes(e.mu.mem_read(this, 0x3000))
    o["calls"] = tuple(e.callog)
    assert not [r for r in e.reads if r.startswith("drop_")], (key, sorted(e.reads))
    assert not e.dropped_reads, (key, e.dropped_reads)               # PEmu's own watch, same claim
    return o, t, e.reads, e.stubs


def width_diff(sb, bb):
    """Offsets where stock and B3 bytes differ, as u16 starts; each must read 3840 (stock) / 3200 (B3)."""
    offs = sorted({i & ~1 for i in range(len(sb)) if sb[i] != bb[i]})
    for off in offs:
        assert struct.unpack_from("<H", sb, off)[0] == 3840 and struct.unpack_from("<H", bb, off)[0] == 3200, \
            (hex(off), sb[off:off + 2].hex(), bb[off:off + 2].hex())
    return tuple(offs)


def call_diff(sc, bc):
    """Stubbed calls of two runs: same steps, same callees in the same order; returns the differing args
    as (step fn, callee, arg index, value a, value b)."""
    assert [(f, [n for n, _ in c]) for f, c in sc] == [(f, [n for n, _ in c]) for f, c in bc], "callee lists differ"
    return tuple((hex(f), n, i, x, y) for (f, c), (_, c2) in zip(sc, bc) for (n, a), (_, a2) in zip(c, c2)
                 for i, (x, y) in enumerate(zip(a, a2)) if x != y)


def abl_sig(b, a):
    """What an ablation changed vs B3: the returns that differ (field, B3, ablated); if none, the state
    buffers that differ plus the set of (arg index, B3, ablated) values handed to stubbed callees that
    are called in both runs at the same position, and 'callees' if the callee lists differ."""
    ret = tuple((k, b[k], a[k]) for k in RET + ("wh",) if b[k] != a[k])
    if ret:
        return ret
    sig = tuple(k for k in ("this", "mvsd_out", "prof0", "profa5") if b[k] != a[k])
    if b["writers"] != a["writers"]:               # byte-level: what the avcC / sample-entry writers got
        sig += ("writers",) + tuple((n, i, x, y) for (n, p), (n2, q) in zip(b["writers"], a["writers"])
                                    for i, (x, y) in enumerate(zip(p, q)) if x != y)
    if b["calls"] != a["calls"]:
        pairs = [(c, c2) for (_, cs), (_, cs2) in zip(b["calls"], a["calls"]) for c, c2 in zip(cs, cs2)]
        sig += ("args",) + tuple(sorted({(i, x, y) for (n, xs), (n2, ys) in pairs if n == n2
                                         for i, (x, y) in enumerate(zip(xs, ys)) if x != y}))
        if any(n != n2 for (n, _), (n2, _) in pairs) or \
                [len(cs) for _, cs in b["calls"]] != [len(cs) for _, cs in a["calls"]]:
            sig += ("callees",)
    return sig


def executed(t, reads):
    return frozenset(s for s, (a, kind) in SITES.items() if (s in reads if kind == "read" else INSN[s] in t[kind]))


XAVC, MSNV = 0x58415643, 0x4D534E56
INPUTS = [(rm, br, tv) for rm in (0x30, 0x31, 0x32, 0x33, 0x38) for br in (XAVC, MSNV) for tv in range(10)]
RET = ("sra", "gra", "id0", "id1", "cnmr", "avsd", "mvsd", "vsample", "gpir0", "gpira5", "chk0", "chka5")

# measured 2026-12-04 (re-measured after the harness fix and the real AddAVCSeqParamSet entry), hard-coded so any change fails loudly
EXP_DIFF = {((100, 218, 8968, 9044), (8,), (4,)): 72, ((100, 8968), (8,), ()): 28}
EXP_SITES = {('MSNV', ('N1', 'N2', 'N3', 'N4', 'N6', 'N7')): 10,
             ('MSNV', ('N1', 'N2', 'N3', 'N4', 'N6', 'N7', 'N8b')): 20,
             ('MSNV', ('N1', 'N2', 'N3', 'N4', 'N7')): 4,
             ('MSNV', ('N1', 'N2', 'N3', 'N4', 'N7', 'N8b')): 16,
             ('XAVC', ('N1', 'N2', 'N3', 'N4', 'N5', 'N7')): 14,
             ('XAVC', ('N1', 'N2', 'N3', 'N4', 'N5', 'N7', 'N8b')): 36}
EXP_CALLS = {('0x7c926c', 'stub_0x7be42c', 0): 100,
             ('0x7d45cc', 'stub_0x7be308', 1): 200,
             ('0x7d45cc', 'stub_0x7be308', 2): 450,
             ('0x7d45cc', 'stub_0x7be320', 1): 100,
             ('0x7d45cc', 'stub_0x7be320', 2): 150,
             ('0x7d45cc', 'stub_0x7be33c', 2): 50,
             ('0x7d45cc', 'stub_0x7be3c4', 2): 250,
             ('0x7d45cc', 'stub_0x7be42c', 0): 100,
             ('0x7d45cc', 'stub_0x7be42c', 2): 250,
             ('0x7d4e50', 'stub_0x7be42c', 0): 288}
EXP_WRITERS = {(('0x7db744', (8,)), ('0x7db934', ())): 100}
EXP_LEVELS = {('MSNV', 42, 0): 16, ('MSNV', 50, 0): 20, ('XAVC', 51, 1): 28, ('XAVC', 52, 1): 8}
EXP_ABL = {'N1': {(('N1',), (('id0', 13, ('MISS', 838860802)),)): 100},
           'N2': {(('N2',), (('id1', 14, ('MISS', 838860802)),)): 100},
           'N3': {(('N3',), (('cnmr', 0, 2961244161), ('chk0', (1, 0), (0, 0)), ('chka5', (1, 0), (2779096485, 2961244161)))): 72,
                  (('N3',), ('this', 'args', (1, 1528, 1558), (3, 56, 805315328))): 20,
                  (('N3',), ('this', 'args', (1, 1619, 1558), (3, 1, 805315328), 'callees')): 8},
           'N3-N7': {(('N3', 'N4', 'N5', 'N7'), (('avsd', 0, 2961244161), ('mvsd', 0, 2953838598))): 14,
                     (('N3', 'N4', 'N5', 'N7'), (('cnmr', 0, 2961244161), ('avsd', 0, 2961244161), ('mvsd', 0, 2953838598), ('chk0', (1, 0), (0, 0)), ('chka5', (1, 0), (2779096485, 2961244161)))): 36,
                     (('N3', 'N4', 'N6', 'N7'), (('avsd', 0, 2961244161), ('mvsd', 0, 2953838598))): 10,
                     (('N3', 'N4', 'N6', 'N7'), (('cnmr', 0, 2961244161), ('avsd', 0, 2961244161), ('mvsd', 0, 2953838598), ('chk0', (1, 0), (0, 0)), ('chka5', (1, 0), (2779096485, 2961244161)))): 20,
                     (('N3', 'N4', 'N7'), (('avsd', 0, 2961244161), ('mvsd', 0, 2953838598))): 4,
                     (('N3', 'N4', 'N7'), (('cnmr', 0, 2961244161), ('avsd', 0, 2961244161), ('mvsd', 0, 2953838598), ('chk0', (1, 0), (0, 0)), ('chka5', (1, 0), (2779096485, 2961244161)))): 16},
           'N4': {(('N4',), (('avsd', 0, 2961244161),)): 100},
           'N5': {((), ()): 50,
                  (('N5',), ()): 10,
                  (('N5',), ('writers', ('0x7db744', 23, 51, 52), ('0x7db934', 3, 51, 52), 'args', (1, 51, 52))): 40},
           'N6': {((), ()): 70,
                  (('N6',), ('writers', ('0x7db744', 21, 100, 77), ('0x7db744', 23, 50, 40), ('0x7db934', 1, 100, 77), ('0x7db934', 3, 50, 40), 'args', (0, 100, 77), (1, 50, 40))): 30},
           'N7': {(('N7',), (('mvsd', 0, 2953838598),)): 100},
           'N8b': {((), ()): 28,
                   (('N8b',), (('chk0', (1, 0), (0, 0)), ('chka5', (1, 0), (2779096485, 2961244161)))): 72}}

stubs_all = set()
diff_seen, sites_seen, calls_seen = collections.Counter(), collections.Counter(), collections.Counter()
writers_seen, levels_seen, n5_quiet = collections.Counter(), collections.Counter(), collections.Counter()
abl_seen = {k: collections.Counter() for k in ABL}
n_ok = 0
for rm, brand, tv in INPUTS:
    tag = f"rm={rm:#x} brand={'XAVC' if brand == XAVC else 'MSNV'} tv={tv}"
    so, st, sr, ss = chain("stock", 0x08700F00, brand, tv, rm)
    bo, bt, br_, bs = chain("n8b", 0x08700C80, brand, tv, rm)
    stubs_all |= ss | bs
    # GetSpsExtAreaInfo reads no SPS byte past 4, all before the width field (it is skipped, -1, where CNMR
    # failed: no High profile in this+0xC0)
    assert so["sps_max"] == bo["sps_max"] == (4 if so["cnmr"] == 0 else -1), (tag, so["sps_max"], bo["sps_max"])
    assert [n for n, _ in so["writers"]] == [n for n, _ in bo["writers"]], tag
    wd = tuple((n, width_diff(x, y)) for (n, x), (_, y) in zip(so["writers"], bo["writers"]))
    writers_seen[wd] += 1
    if so["cnmr"] == 0:                            # avcC handed to 0x7DB934 vs the real clip and CNMR's own header
        c = dict(so["writers"])["0x7db934"]
        # sample entry handed to 0x7DB744 vs C0006's avc1 entry: width, height, 72 dpi horizontal/vertical
        assert struct.unpack_from("<HHII", dict(so["writers"])["0x7db744"], 8) == (3840, 2160, 0x48, 0x48), tag
        if brand == XAVC:                          # the clip's ftyp brand is XAVC; +8 = 1: High-profile ext present
            assert c[:4] == so["this"][0xC0:0xC4][::-1], (tag, c.hex())     # = CNMR's own avcC header
            assert (c[0], c[1], c[2], c[4], c[8], c[12], c[13], c[14]) == tuple(CLIP_AVCC[k] for k in (
                "version", "profile", "compat", "lsz", "ext", "chroma", "bdl", "bdc")), (tag, c.hex())
        levels_seen["XAVC" if brand == XAVC else "MSNV", c[3], c[8]] += 1
    assert so["sra"] == 0 and so["wh"] == (3840, 2160) and bo["wh"] == (3200, 2160), tag
    assert (so["id0"], so["id1"]) == (13, 14) == (bo["id0"], bo["id1"]), tag
    for k in RET:
        assert so[k] == bo[k], (tag, k, so[k], bo[k])
    assert so["cnmr"] != 0 or so["chka5"] == (1, OK), (tag, so["chka5"])   # stock 4K close: aspect 1, OK
    # same trace: identical in every step, except that where stock runs 0x7BF392 -> 0x7BF3AA (bne) -> 0x7BF3AC,
    # B3 (N8b) runs 0x7BF392 -> 0x7BF3AC directly
    for k in st:
        s_t = st[k]
        if k.startswith("gpir"):
            s_t = tuple(a for i, a in enumerate(s_t) if not (a == GAR_SKIP and i and s_t[i - 1] == INSN["N8b"]))
            assert all(bt[k][i + 1] == GAR_SKIP + 2 for i, a in enumerate(bt[k]) if a == INSN["N8b"]), (tag, k)
        assert s_t == bt[k], (tag, k, "path differs")
    # close path reached only after CNMR success; there the path must not depend on leftover stack bytes
    assert so["cnmr"] != 0 or (bt["gpir0"] == bt["gpira5"] and st["gpir0"] == st["gpira5"]), tag
    d = (width_diff(so["this"], bo["this"]), width_diff(so["mvsd_out"], bo["mvsd_out"]),
         width_diff(so["prof0"], bo["prof0"]))
    assert d[2] == width_diff(so["profa5"], bo["profa5"]), (tag, d)
    assert so["cnmr"] != 0 or d[2] == (4,), (tag, d)                   # close path: profile width only (+4)
    diff_seen[d] += 1
    for x in call_diff(so["calls"], bo["calls"]):          # only the width (callees look like log/trace helpers: Inferred)
        # the width; plus the SPS width in macroblocks (240 -> 200) that AddAVCSeqParamSet logs
        assert x[3:] == (3840, 3200) or (x[0] == hex(IF_ASPS) and x[3:] == (240, 200)), (tag, x)
        calls_seen[x[:3]] += 1
    n_ok += so["cnmr"] == 0
    ex = executed(bt, br_)
    assert ex == executed(st, sr), (tag, "stock and B3 execute different sites")
    sites_seen["XAVC" if brand == XAVC else "MSNV", tuple(sorted(ex))] += 1
    for s, key in ABL.items():
        ao, at, ar, as_ = chain(key, 0x08700C80, brand, tv, rm)
        stubs_all |= as_
        hit = ex & ({s} if s in SITES else {"N3", "N4", "N5", "N6", "N7"})
        fail = abl_sig(bo, ao)
        if not hit:                    # site never reached on this input: ablation must change nothing
            assert ao == bo and at == bt, (tag, s, "unreached site changed the result")
        abl_seen[s][tuple(sorted(hit)), fail] += 1
        if s == "N5" and hit and not fail:          # where N5 runs but changes nothing: which inputs
            n5_quiet["CNMR ok" if so["cnmr"] == 0 else "CNMR fail",
                     dict(bo["writers"])["0x7db934"][3] if so["cnmr"] == 0 else None] += 1

print(f"== {len(INPUTS)} inputs, stock/3840 vs B3(n8b)/3200; {n_ok} pass stock CreateNewMovieResource")
print("  returns equal on all inputs:", ", ".join(RET))
print(f"  traces equal on all inputs except GetAspectRatio: stock runs {GAR_SKIP:#x} after N8b's branch, B3 skips it")
print("  width-only differences (object 0x3000 B, MVSD out 0x14 B, profile 0x40 B as u16 offsets) -> inputs:")
for k, v in sorted(diff_seen.items()):
    print(f"    {tuple(tuple(hex(x) for x in p) for p in k)}: {v}")
print("  stubbed-call args that differ stock vs B3, all 3840 -> 3200 or SPS width in macroblocks 240 -> 200"
      " (step, callee, arg index) -> count:")
for k, v in sorted(calls_seen.items(), key=str):
    print(f"    {k}: {v}")
print("  box-writer inputs stock vs B3 (writer, u16 width offsets 3840 -> 3200) -> inputs:", dict(writers_seen))
print(f"  avcC handed to 0x7DB934 on the {sum(levels_seen.values())} CNMR-success inputs: on XAVC = CNMR's this+0xC0 "
      f"and = clip C0006 avcC (version 1, profile 100, compat 0, lengthSize 4, ext 1, chroma 1, 8-bit)."
      f" (brand, level, ext flag) -> inputs:", dict(levels_seen))
print(f"  GetSpsExtAreaInfo reads no SPS byte past 4; the width field starts at bit {SPS_W_BIT} (asserted per input)")
print("  N-sites executed on B3 (N1/N2 = map row read) -> inputs:")
for k, v in sorted(sites_seen.items()):
    print(f"    {k[0]} {k[1]}: {v}")
print("  ablation (that site back to stock, 3200): (sites hit, signature) -> inputs; signature = returns that")
print("  changed (field, B3, ablated), else 'state' keys changed + 'args' (arg index, B3, ablated) given to stubs")
for s in ABL:
    for k, v in sorted(abl_seen[s].items(), key=str):
        print(f"    {s}: {k}: {v}")
print("  stubbed callees (return 0, no side effects):", " ".join(sorted(stubs_all)))
print("  dropped B2 addresses", " ".join(f"{a:#x}" for a, _ in N.DROPPED), "read: never (all runs incl. ablations)")
assert n_ok == 72, n_ok        # measured 2026-12-04: 72 of the 80 rm 0x30..0x33 inputs pass stock CNMR
assert dict(diff_seen) == EXP_DIFF, dict(diff_seen)
assert dict(sites_seen) == EXP_SITES, dict(sites_seen)
assert dict(calls_seen) == EXP_CALLS, dict(calls_seen)
assert dict(writers_seen) == EXP_WRITERS, dict(writers_seen)
assert dict(levels_seen) == EXP_LEVELS, dict(levels_seen)
print("  N5 runs but changes nothing (CNMR result, avcC level) -> inputs:", dict(n5_quiet))
assert dict(n5_quiet) == {("CNMR ok", 52): 8, ("CNMR fail", None): 2}, dict(n5_quiet)   # measured 2026-12-04
assert not indirect_all, sorted(indirect_all)        # measured 2026-12-04: every stub entered by a direct call
assert {k: dict(v) for k, v in abl_seen.items()} == EXP_ABL, {k: dict(v) for k, v in abl_seen.items()}
print("""
VERDICT (asserted above, image = n8_uni.build("n8b")):
- 100 inputs: B3/3200 runs the same instructions as stock/3840 in every real range (only difference: N8b
  skips the stock `bne` at 0x7BF3AA); all returns equal; object 0x3000 B, MVSD output and profile differ only
  in u16 fields 3840 -> 3200 (object +0x64, +0xDA, +0x2308, +0x2354; MVSD +8; profile +4); stubbed-call args
  differ only 3840 -> 3200, plus the SPS width 240 -> 200 macroblocks in AddAVCSeqParamSet's log calls
  (callees look like log/trace helpers: Inferred). Close-path aspect 1, checker 0x8EBF40 OK on 72 inputs.
- First video sample (plan item 3, bounded): AddVideoSample 0x7CC040 runs to the libmp4 writer on every input
  with the same path, return and writer args on stock and B3 (sample args are placeholders). 0x7CC040 and
  0x7CBE50 have no load of the width fields (static scan: Inferred), so this shows the path runs; it adds
  no B3-specific evidence.
- Executed: N1/N2 (map rows read) and N3, N4, N7 on all 100; N5 on all 50 XAVC; N6 on 30 of 50 MSNV;
  N8b on the 72 close-path inputs. Ablating a site that did not run changes nothing (asserted).
- Ablation effects: N1/N2 id 13/14 -> MISS; N3 CNMR 0xB0810001 (and aspect left = stack bytes); N4 AVSD
  0xB0810001; N7 MVSD 0xB0100006; N8b aspect = stack bytes -> 0x8EBF40 error on the 0xA5 stack; N5: avcC
  level handed to 0x7DB934 51 -> 52 (40 inputs; no change on 10: 8 whose stock level is already 52, 2 where
  CNMR fails);
  N6: avcC profile/level 100/50 -> 77/40. So B3 hands the writers the stock-4K profile/level (Proven).
- avcC handed to 0x7DB934 (XAVC, CNMR success): = CNMR's own this+0xC0 header and matches the real stock
  clip C0006 in every field (version 1, profile 100, compat 0, lengthSize 4, chroma 1, 8-bit) except level:
  51 (C0006's) on 28 inputs, 52 on 8, same on stock and B3.
- AddVideoSampleDes runs with the real args its REC entry builds, from the clip's SPS (stock) and the same SPS
  with the width set to 3200 (B3); GetSpsExtAreaInfo reads no SPS byte past 4 (asserted).
- Sample entry handed to 0x7DB744 on stock matches C0006's avc1 entry in width, height and both dpi fields
  (3840 x 2160, 72 dpi; asserted); its other bytes are compared only stock vs B3.
- Dropped B2 addresses 0x7C7FD0, 0xA2F114..54: never read (all runs, incl. ablations; memcpy stub covered).
LIMITS (not proven here):
- Every callee in the stub list returns 0 with no side effects. The box writers 0x7DB744/0x7DB934 are not
  run: their inputs are proven, their byte output is Inferred to follow their inputs (same code, inputs equal
  except width). AddAVCSeqParamSetSub 0x7CB774 (stores the SPS bytes) is stubbed.
- SPS input: B3 gets the clip SPS with only the width changed. Run-time only: that the encoder's real 3200 SPS
  differs from stock 4K only in the size fields (design R25). The SPS log loop only feeds log stubs.
- All inputs use attribute rate 2, codec 3, progressive 1, f14 1; the camera's real 4K values: design R26.
- "Never read" (dropped B2) and "map row read" (N1/N2) cover reads by the real code and the memcpy stub
  only; a stubbed callee handed a pointer would not be seen. N1/N2 "executed" = row read anywhere in
  the chain; the ablation (id -> MISS) is what ties each row to the id lookup.
- N7 runs because MakeVideoSampleDesInfo is called directly; its reach from REC is Unknown (design §2).
- On the 28 inputs where stock CreateNewMovieResource fails, the GetProfileInfoForRec path depends on
  leftover stack bytes (stock and B3 alike); compared per stack fill only.""")
