"""Hermetic tests for the a5000 mods_loader SMOD v2 header-validation contract.

No emulator, no firmware input: this mirrors the check in mods/a5000/mods_loader/loader.c
(read_header) against synthesized 68-byte SMOD v2 headers, so the loader's accept/reject rules are
pinned. The loader C source is also scanned to confirm the apply path stays gated off by default.
"""
import os
import struct
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
LOADER_C = os.path.join(HERE, "..", "mods", "a5000", "mods_loader", "loader.c")

SMOD_MAGIC = 0x444F4D53
FLAG_RELOC, FLAG_AUTO_ON, FLAG_SUBMENU, FLAG_TARGETS, FLAG_EXCL = 4, 8, 32, 64, 128
MAX_HOOKS = 8


def header(magic=SMOD_MAGIC, version=2, flags=0, code_size=256, fnv=0, bss=0,
           on_off=1, off_off=0, hooks=0, name=b"T"):
    return struct.pack("<3I32s6I", magic, version, flags, name,
                       code_size, fnv, bss, on_off, off_off, hooks)


def valid(h):
    """Reimplements loader.c read_header's predicate on a 68-byte header."""
    (magic, version, _flags, _name, code_size, _fnv, _bss, on_off, off_off, hooks) = \
        struct.unpack("<3I32s6I", h)
    return bool(magic == SMOD_MAGIC and version == 2
                and code_size and code_size <= 0x40000 and hooks <= MAX_HOOKS
                and (not on_off or ((on_off & 1) and on_off < code_size))
                and (not off_off or ((off_off & 1) and off_off < code_size)))


class HeaderValidationTest(unittest.TestCase):
    def test_header_is_68_bytes(self):
        self.assertEqual(len(header()), 68)

    def test_plain_valid_header_accepted(self):
        self.assertTrue(valid(header()))
        self.assertTrue(valid(header(flags=FLAG_AUTO_ON, hooks=0)))

    def test_bad_magic_or_version_rejected(self):
        self.assertFalse(valid(header(magic=0xDEADBEEF)))
        self.assertFalse(valid(header(version=1)))

    def test_code_size_bounds(self):
        self.assertFalse(valid(header(code_size=0)))
        self.assertFalse(valid(header(code_size=0x40001)))
        self.assertTrue(valid(header(code_size=0x40000, on_off=1, off_off=0)))

    def test_hook_count_bound(self):
        self.assertTrue(valid(header(hooks=MAX_HOOKS)))
        self.assertFalse(valid(header(hooks=MAX_HOOKS + 1)))

    def test_entry_offsets_must_be_thumb_and_in_range(self):
        self.assertFalse(valid(header(on_off=2)))             # not Thumb (bit 0 clear)
        self.assertFalse(valid(header(code_size=100, on_off=101)))  # out of range
        self.assertTrue(valid(header(code_size=100, on_off=99)))
        self.assertTrue(valid(header(on_off=0)))              # 0 = no entry


class ApplyGateTest(unittest.TestCase):
    def test_apply_is_off_by_default_in_source(self):
        src = open(LOADER_C, encoding="utf-8").read()
        # the constructor only applies when an explicit marker file is present
        self.assertIn("APPLY_IN_CTOR", src)
        self.assertIn("do_ctor_apply = exists(APPLY_FLAG)", src)
        self.assertIn("scan_dir(DIR_SD, do_ctor_apply)", src)
        # the self-gate to im.elf is present
        self.assertIn('str_eq(comm, "im.elf", 6)', src)

    def test_worker_apply_is_a_separate_opt_in(self):
        src = open(LOADER_C, encoding="utf-8").read()
        # the deferred worker-thread apply is behind its own marker, distinct from ctor apply
        self.assertIn("APPLY_WORKER", src)
        self.assertIn("use_worker = exists(WORKER_FLAG)", src)
        self.assertIn("if (use_worker && !do_ctor_apply)", src)
        self.assertIn("ml_clone(worker_fn", src)

    def test_getdents_loop_has_reclen_guard(self):
        src = open(LOADER_C, encoding="utf-8").read()
        self.assertIn("if (reclen < 20u) break;", src)


class MenuRowsTest(unittest.TestCase):
    """The in-process Mods-menu builder ports mm_install.py's node/property encoding to C."""

    def setUp(self):
        self.src = open(LOADER_C, encoding="utf-8").read()

    def test_menu_is_a_separate_opt_in_behind_its_own_marker(self):
        self.assertIn("MENU_FLAG", self.src)
        self.assertIn('"/setting/a5k/mods/MENU_ROWS"', self.src)
        self.assertIn("menu_rows = exists(MENU_FLAG)", self.src)
        # MENU_ROWS runs in the deferred worker, never in the constructor
        self.assertIn("use_worker = exists(WORKER_FLAG) || menu_rows", self.src)
        self.assertIn("if (build_rows)", self.src)
        self.assertIn("build_menu(n)", self.src)

    def test_a5000_menu_constants_match_mm_install(self):
        # These ELF virtual addresses are shared with mods/a5000/mods_menu/mm_install.py (ILCE-5000
        # 1.10). If one side changes, this pins the other.
        for needle in ("VT_AP        0x414f70u", "CC_NODE_VPTR 0x17af98u",
                       "CC_PROPS_ON  0x1a5740u", "CC_PROPS_OFF 0x1afac8u",
                       "TAB_NODE     0x480fc0u", "PAGE_NODE    0x4823ecu",
                       "MM_BASE_ID   0xF0", "ROWS_PER_PAGE 6u"):
            self.assertIn(needle, self.src)

    def test_row_property_list_encoding_matches_mm_install(self):
        # mm_install row props: (0x0,0,label),(0xA,1,2),(0xB,1,0),(0xD,1,MM_BASE+i), sorted by id.
        self.assertIn("{0u, 0u, label}, {0xAu, 1u, 2u}, {0xBu, 1u, 0u}", self.src)
        self.assertIn("{0xDu, 1u, MM_BASE_ID + (uint32_t)i}", self.src)

    def test_handlers_answer_private_ids_and_forward_the_rest(self):
        # five vtable handlers; each answers for private ProcIds and forwards other ids to the saved
        # original slot value.
        for fn in ("mm_get_value", "mm_is_gray", "mm_is_value_gray", "mm_is_invalid", "mm_set_value"):
            self.assertIn(fn, self.src)
        self.assertIn("mm_row_idx(id)", self.src)
        self.assertIn("g_orig[0])(mgr, id, out)", self.src)
        # toggling On applies the mod, Off runs its off entry
        self.assertIn("if (v == 0) lg(mod_load_on(", self.src)
        self.assertIn("else { mod_off(", self.src)

    def test_off_reverts_hook_bytes_and_unmaps(self):
        # mod_off runs off(2), restores each hook's original bytes, and unmaps the code, so a later
        # On re-applies cleanly.
        self.assertIn("revert_hook", self.src)
        self.assertIn("ml_memcpy((void *)hk->target_addr, hk->orig_bytes, hk->patch_size)", self.src)
        self.assertIn("for (uint32_t i = 0; i < rw->h.hook_count; i++) revert_hook(", self.src)
        self.assertIn("ml_munmap(rw->base, rw->h.code_size + rw->h.bss_size)", self.src)
        self.assertIn("rw->applied = 0;", self.src)

    def test_vtable_slots_point_at_loader_handlers(self):
        # the five slot offsets and the handler-pointer write (no code cave; handlers live in this .so)
        self.assertIn("SLOT_OFF[5] = { 0x0cu, 0x20u, 0x24u, 0x30u, 0x38u }", self.src)
        self.assertIn("*(volatile uint32_t *)(vu + VT_AP + SLOT_OFF[k]) = hp[k]", self.src)

    def test_labels_strip_mod_extension(self):
        # row labels use the mod file name without the .mod suffix
        self.assertIn("drop .mod", self.src)


if __name__ == "__main__":
    unittest.main()
