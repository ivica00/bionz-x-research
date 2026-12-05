"""ILCE-6400 mods ported to the ILCE-7RM4A 1.13 (E0829): ModsTabLook, MenuTouchFull, RearLcd60fps, DcvSoft.

The wiring checks always run: every 1.13 site in tools/native_camera/mlv2/ilce7rm4a_mods.py appears in the
mod sources as 'reference_layout_ilce7rm4a.txt base + offset'. The binary checks need the 1.13 libraries
(firmware is never committed): ILCE7RM4A_LIB_DIR, else the fw_profiles cache entry ilce7rm4a-fw113/usr/lib.
"""

import os
import re
import unittest
from pathlib import Path

from tools.native_camera.mlv2 import ilce7rm4a_layout as layout
from tools.native_camera.mlv2 import ilce7rm4a_mods as mods
from tools.research.pack_mod_v2 import load_bss_caps, read_layout

ROOT = Path(__file__).resolve().parents[1]
MLV2 = ROOT / 'tools/native_camera/mlv2'
_CACHE = Path(os.environ.get('FW_PROFILES_CACHE', ROOT / '.cache/fw-cache'))
LIB_DIR = Path(os.environ.get('ILCE7RM4A_LIB_DIR', _CACHE / 'ilce7rm4a-fw113/usr/lib'))


def _target_block(text: str, macro: str) -> str:
    m = re.search(r'#(?:elif defined\(|ifdef |if defined\()' + macro + r'\)?\n(.*?)\n#(?:elif|else|endif)', text, re.S)
    if not m:
        raise AssertionError(f'{macro} block not found')
    return m.group(1)


def _shell_branch(text: str) -> str:
    m = re.search(r'"\$TARGET" == "ilce_7rm4a" \]\]; then\n(.*?)\n(?:elif|else)', text, re.S)
    if not m:
        raise AssertionError('ilce_7rm4a branch not found')
    return m.group(1)


class TestReferenceLayout(unittest.TestCase):
    def test_layout_and_sidecar(self):
        path = MLV2 / 'reference_layout_ilce7rm4a.txt'
        caps = load_bss_caps(path)
        self.assertIsNotNone(caps)
        libs = read_layout(path, caps)
        bases = mods.layout_bases(path)
        for lib in ('libObj.so', 'viewUnified2.so', 'CautionConfig.so', 'libbackup.so'):
            self.assertIn(lib, libs)
            self.assertEqual(libs[lib][0], bases[lib])
        self.assertFalse(any('/dev/mem' in name for name in libs))

    def test_every_site_lies_inside_its_library(self):
        path = MLV2 / 'reference_layout_ilce7rm4a.txt'
        libs = read_layout(path, load_bss_caps(path))
        for name in mods.SITES:
            lo, hi = libs[mods.SITES[name]['lib']]
            self.assertTrue(lo <= mods.ref_address(name) < hi, name)


class TestSourceWiring(unittest.TestCase):
    def test_sources_hold_the_layout_addresses(self):
        bases = mods.layout_bases()
        for rel, rows in mods.SOURCES.items():
            text = (ROOT / rel).read_text(encoding='utf-8')
            if rel.endswith('.sh'):
                text = _shell_branch(text)
                self.assertIn('LAYOUT=tools/native_camera/mlv2/reference_layout_ilce7rm4a.txt', text, rel)
                self.assertIn('-DTARGET_ILCE7RM4A=1', text, rel)
            elif rel.endswith('.c'):
                text = _target_block(text, 'TARGET_ILCE7RM4A')
            else:
                text = '\n'.join(_target_block_all(text, 'TARGET_ILCE7RM4A'))
            for row in rows:
                want = mods.ref_address(row, bases)
                if rel.endswith('.c'):
                    m = re.search(rf'#define {row}\s+0x([0-9a-fA-F]+)u', text)
                    self.assertIsNotNone(m, f'{rel}: {row}')
                    self.assertEqual(int(m.group(1), 16), want, f'{rel}: {row}')
                else:
                    self.assertRegex(text.lower(), rf'0x0*{want:x}\b', f'{rel}: {row}')

    def test_core_checks_the_113_mods_tab_look_hook(self):
        core = (MLV2 / 'core.c').read_text(encoding='utf-8')
        block = core.split('#elif defined(MLV2_TARGET_ILCE7RM4A)   /* ModsTabLook */', 1)[1].split('#else', 1)[0]
        self.assertIn(f'REF_LIBOBJ_BASE + 0x{layout.MODS_TAB_LOOK["lookup"]:x}u + 2u + core_libobj_bias', block)

    def test_dcv_soft_is_the_ilce6400_package(self):
        # Hookless and target-free: one source, no layout; ON checks the stock tables by size and FNV-1a.
        build = (ROOT / 'mods/dcv_soft/build_wsl.sh').read_text(encoding='utf-8')
        self.assertNotIn('--reloc-layout', build)
        self.assertNotIn('--hook', build)


def _target_block_all(text: str, macro: str) -> list[str]:
    return [m.group(1) for m in re.finditer(r'#elif defined\(' + macro + r'\)\n(.*?)\n#(?:elif|else|endif)', text, re.S)]


@unittest.skipUnless((LIB_DIR / 'viewUnified2.so').is_file(), 'ILCE-7RM4A 1.13 libraries not present in this checkout')
class TestIlce7rm4aBinaries(unittest.TestCase):
    def test_every_site_verifies(self):
        self.assertEqual(set(mods.verify(LIB_DIR)), set(mods.SITES))

    def test_libobj_layout_includes_the_mods_tab_look_lookup(self):
        layout.verify_libobj((LIB_DIR / 'libObj.so').read_bytes())

    def test_a_moved_site_is_refused(self):
        saved = mods.SITES['MT_POPUP_APPLY']
        try:
            mods.SITES['MT_POPUP_APPLY'] = dict(saved, off=saved['off'] + 2)
            with self.assertRaises(layout.LayoutMismatch):
                mods.verify(LIB_DIR)
        finally:
            mods.SITES['MT_POPUP_APPLY'] = saved

    def test_dcv_tables_are_the_ilce6400_retail_ones(self):
        sabin = LIB_DIR.parent / 'sabin'
        if not sabin.is_dir():
            self.skipTest('1.13 /usr/sabin not next to the libraries')

        def fnv(b):
            h = 0x811C9DC5
            for x in b:
                h = ((h ^ x) * 0x01000193) & 0xFFFFFFFF
            return h
        for name, size, want in (('dcv_psf_table_movie.bin', 10728, 0xC895F1E0),
                                 ('dcv_psf_table_movie_4k.bin', 10728, 0xF7A5DE6E),
                                 ('dcv_psf_table_movie_bayer.bin', 18288, 0x3075F916)):
            data = (sabin / name).read_bytes()
            self.assertEqual((len(data), fnv(data)), (size, want), name)


if __name__ == '__main__':
    unittest.main()
