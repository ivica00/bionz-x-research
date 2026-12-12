"""Host checks of the data the a5000 Mods menu installer builds (no firmware, no emulator)."""
import importlib.util
import struct
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("a5000_mm_install", ROOT / "mods/a5000/mods_menu/mm_install.py")
mm = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mm)

LAY = dict(pid=145, vu=0x13000000, vu_end=0x13408000, cc=0x13480000, cc_end=0x135e5000,
           ptp=0x08500000, ptp_end=0x0851f000, mpd=0x09900000, mpd_end=0x09901000,
           str=0x0b600000, str_end=0x0b63e000, str_file="string_test.uxc")
CODE = bytes(range(1, 255)) + b"\x70\x47"          # 256 B stand-in for the handlers
SYM = dict(mm_state_addr=LAY["mpd"] + mm.RW[0][1], mm_get_value=0x08500300 + 0x1e000,
           mm_is_gray=0x0851e344, mm_is_value_gray=0x0851e376, mm_is_invalid=0x0851e3aa, mm_set_value=0x0851e3dc)
STOCK_ROWS = (0x13600100, 0x13600200)             # Application List, Introduction
PAGE_KIDS, TAB_KIDS, PAGE_PROPS = 0x13465000, 0x13465100, 0x13480378


def fake_labels(lay, texts):
    """resid, file offset, original bytes, new bytes: 24-byte strings 0x100 apart"""
    out = {}
    for i, t in enumerate(texts):
        new = t.encode() + b"\0"
        out[t] = (0x04e100 + i, 0x1000 + 0x100 * i, b"x" * 23 + b"\0", new + bytes(24 - len(new)))
    return out


def build(rows):
    tab = ({}, TAB_KIDS, 1, 0, (LAY["vu"] + mm.PAGE_NODE,))
    page = ({}, PAGE_KIDS, 2, PAGE_PROPS, STOCK_ROWS)
    old, mm.assign_labels = mm.assign_labels, fake_labels
    try:
        return mm.regions(LAY, CODE, SYM, rows, tab, page)
    finally:
        mm.assign_labels = old


def rows_for(n_mods, demo=True):
    return (list(mm.DEMO) if demo else []) + [("Mod %d" % (i + 1), None) for i in range(n_mods)]


class Memory:
    """the new bytes of every region, addressable like the guest"""
    def __init__(self, regs):
        self.regs = regs
    def get(self, addr, n):
        for name, a, orig, new, unit in self.regs:
            if a <= addr and addr + n <= a + len(new):
                return new[addr - a:addr - a + n]
        raise KeyError(hex(addr))
    def u32s(self, addr, n):
        return struct.unpack("<%dI" % n, self.get(addr, 4 * n))
    def node(self, addr):
        vptr, kids, cnt, props = self.u32s(addr, 4)
        assert self.get(addr + 16, 24) == bytes(24)
        return vptr, kids, cnt, props
    def props(self, addr):
        lst, n = self.u32s(addr, 2)
        return [self.u32s(lst + 12 * i, 3) for i in range(n)]


class A5000ModsMenu(unittest.TestCase):
    def test_encoding(self):
        self.assertEqual(len(mm.node(1, 2, 3, 4)), mm.NODE)
        self.assertEqual(struct.unpack("<6I", mm.plist([(0xD, 1, 0xF0), (0x0, 0, 0x0204e109)])),
                         (0x0, 0, 0x0204e109, 0xD, 1, 0xF0))

    def test_demo_rows_on_the_stock_page(self):
        regs, info = build(rows_for(0))
        names = [r[0] for r in regs]
        self.assertEqual(info["pages"], 1)
        self.assertNotIn("tab_kids", names)
        self.assertLess(names.index("page_kids"), names.index("page_cnt"))
        mem = Memory(regs)
        by = {r[0]: r for r in regs}
        self.assertEqual(struct.unpack("<I", by["page_cnt"][3])[0], 4)
        kids = mem.u32s(struct.unpack("<I", by["page_kids"][3])[0], 4)
        self.assertEqual(kids[:2], STOCK_ROWS)
        vptr = LAY["cc"] + mm.CC_NODE_VPTR
        # row 0: stock On/Off props objects, ProcId 0xF0
        v, ka, cnt, rp = mem.node(kids[2])
        self.assertEqual((v, cnt), (vptr, 2))
        self.assertEqual([mem.node(k)[3] for k in mem.u32s(ka, 2)],
                         [LAY["cc"] + mm.CC_PROPS_ON, LAY["cc"] + mm.CC_PROPS_OFF])
        self.assertEqual([(p[0], p[2]) for p in mem.props(rp)][1:], [(0xA, 2), (0xB, 0), (0xD, 0xF0)])
        # row 1: own options Off / Alpha / Beta with values 1 / 0 / 2
        v, ka, cnt, rp = mem.node(kids[3])
        self.assertEqual(cnt, 3)
        self.assertEqual(mem.props(rp)[-1], (0xD, 1, 0xF1))
        opts = [mem.props(mem.node(k)[3]) for k in mem.u32s(ka, 3)]
        self.assertEqual([[p[0] for p in o] for o in opts], [[0x0, 0xA, 0xB, 0xE, 0xF]] * 3)
        self.assertEqual([(o[3][2], o[4][2]) for o in opts], [(1, 1), (0, 0), (2, 2)])
        self.assertEqual(opts[0][0][2], mm.LABEL_OFF)

    def test_state_block(self):
        regs, info = build(rows_for(3))
        self.assertEqual(info["state"], SYM["mm_state_addr"])
        st = Memory(regs).u32s(info["state"], 8 + 5)
        self.assertEqual(st[:3], (mm.MAGIC, 2, 5))
        self.assertEqual(st[8:], (mm.V_OFF,) * 5)

    def test_forty_rows_make_seven_pages(self):
        regs, info = build(rows_for(38))
        self.assertEqual((info["rows"], info["pages"]), (40, 7))
        mem = Memory(regs)
        by = {r[0]: r for r in regs}
        self.assertEqual(struct.unpack("<I", by["page_cnt"][3])[0], 6)
        self.assertEqual(struct.unpack("<I", by["tab_cnt"][3])[0], 7)
        pages = mem.u32s(struct.unpack("<I", by["tab_kids"][3])[0], 7)
        self.assertEqual(pages[0], LAY["vu"] + mm.PAGE_NODE)
        procids = []
        for p in pages[1:]:
            v, ka, cnt, props = mem.node(p)
            self.assertEqual(props, PAGE_PROPS)
            self.assertLessEqual(cnt, mm.ROWS_PER_PAGE)
            procids += [mem.props(mem.node(k)[3])[-1][2] for k in mem.u32s(ka, cnt)]
        self.assertEqual(procids, list(range(0xF0 + 4, 0xF0 + 40)))
        # both rw regions are used and stay inside their bounds; the cave too
        for key, lo, hi in mm.RW:
            name, a, orig, new, unit = by["rw_" + key]
            self.assertEqual(a, LAY[key] + lo)
            self.assertLessEqual(a + len(new), LAY[key] + hi)
            self.assertEqual(orig, bytes(len(new)))
        self.assertLessEqual(len(by["cave"][3]), mm.CAVE_END - mm.CAVE_OFF)
        self.assertEqual(by["cave"][3][:len(CODE)], CODE)

    def test_vtable_slots(self):
        regs, _ = build(rows_for(0))
        for (n, so, orig, fn), reg in zip(mm.SLOTS, [r for r in regs if r[0].startswith("vt_")]):
            self.assertEqual(reg[1], LAY["vu"] + mm.VT_AP + so)
            self.assertEqual(struct.unpack("<I", reg[2])[0], LAY["vu"] + orig)
            self.assertEqual(struct.unpack("<I", reg[3])[0], SYM[fn] | 1)
            self.assertEqual(orig & 1, 1)

    def test_too_many_rows_are_refused(self):
        with self.assertRaises(SystemExit):
            build(rows_for(80, demo=False))

    def test_scripts(self):
        regs, _ = build(rows_for(10))
        inst = mm.gen(LAY["pid"], regs, "install")
        for name, a, orig, new, unit in regs:
            self.assertIn('die "%s unexpected live bytes' % name, inst)
            self.assertIn('echo "MM: wrote %s"' % name, inst)
        self.assertLess(inst.index("MM: precheck ok"), inst.index("MM: wrote"))
        rev = mm.gen(LAY["pid"], regs, "revert")
        order = [rev.index("restored " + n) for n in ("tab_cnt", "tab_kids", "page_cnt", "page_kids", "vt_get")]
        self.assertEqual(order, sorted(order))
        self.assertLess(rev.index("restored vt_set"), rev.index("rw_mpd cleared"))
        self.assertLess(rev.index("sleep 2"), rev.index("cave cleared"))


if __name__ == "__main__":
    unittest.main()
