"""Cortex-A5 Thumb Unicorn tests for the ILCE-7M3 4.04 build of Cine422.mod (av-cam.bin e1b0f84e...)."""
from __future__ import annotations

import hashlib
import os
import struct
import unittest
from pathlib import Path

from project_paths import PROJECT_ROOT
from src.a6400.mod_manager.smod import parse_smod
from tests.test_cine422_mod import AVCAM_PA, Cine422Machine, _fnv1a, _RawSmodV2

MOD_PATH = Path(os.environ.get("CINE422_7M3_MOD", PROJECT_ROOT / "mods/cine422/ilce_7m3/Cine422.mod"))
FW = PROJECT_ROOT / "firmware/extracted_a7iii_v4.04/firmware.tar_unpacked/0700_part_image/dev"
AVCAM_PATH = FW / "nflasha3_unpacked/av-cam.bin"
AVCAM_SHA = "e1b0f84e8323005a34b43de6dd0083fca712d2c654f0d9716512e0a54631bbe7"
SABIN = FW / "nflasha15_unpacked/sabin"

DCV_NAMES = ("dcv_psf_table_movie.bin", "dcv_psf_table_movie_4k.bin", "dcv_psf_table_movie_bayer.bin")
DCV_CORR_FNV = {
    "dcv_psf_table_movie.bin": 0x156F910C,
    "dcv_psf_table_movie_4k.bin": 0x5D72D40E,
    "dcv_psf_table_movie_bayer.bin": 0x37046986,
}

ROW0 = 0x03E34054
CH0 = 0x03E389F4
PROF_422 = bytes.fromhex("7a3302010406")
CH_422 = bytes.fromhex("010201030406")
YC_MODE = (0x0433A3AC, 0x0433A3F4, 0x0433A418)  # runtime pool/comp pairs (stock 0x295 / 1)
# 1080p comp=0 4:2:2 sites (PA, stock, target); the YC pairs are covered by YC_MODE.
HD_SITES = (
    (0x03958FA6, "042212920332", "062212920132"),
    (0x039590C0, "042224920332", "062224920132"),
    (0x03957C5E, "9df81431", "002300bf"),
    (0x03957CD6, "9df81531", "002300bf"),
    (0x039313FA, "053b", "013b"),
    (0x03931422, "0223cdf87834013b", "0623cdf87834063b"),
    (0x0393145E, "0423cdf87834033b", "0623cdf87834063b"),
    (0x0393149A, "0423cdf87834033b", "0623cdf87834063b"),
    (0x039314D6, "0223cdf87834013b", "0623cdf87834063b"),
    (0x03931512, "0423cdf87834033b", "0623cdf87834063b"),
    (0x03689922, "0023", "0123"),
    (0x039F1360, "84f8206084f82160e361022384f8226084f82330d5f8b077002f",
     "2662d5f8b077002f08bf5b00e361022384f82330002f00bf00bf"),
    (0x03934E00, "013b042b18d8674b", "002b19d0012315e0"),
)


def _machine(raw: bytes, sabin: dict[str, bytes], yc_stock: bool = True) -> Cine422Machine:
    m = Cine422Machine(MOD_PATH.read_bytes(), bytearray(raw), sabin)
    # The base machine seeds a6400 NR / YC addresses: put those bytes back to the 7M3 image.
    for pa, n in ((0x04355318, 0x3100), (0x0434D304, 8), (0x0434D34C, 8), (0x0434D370, 8)):
        m.avcam[pa - AVCAM_PA : pa - AVCAM_PA + n] = raw[pa - AVCAM_PA : pa - AVCAM_PA + n]
    if yc_stock:
        for pa in YC_MODE:
            struct.pack_into("<II", m.avcam, pa - AVCAM_PA, 0x295, 1)
    return m


def _log(m: Cine422Machine) -> list[str]:
    return m.files["/tmp_bt/mods/cine422.log"].decode("ascii").splitlines()


@unittest.skipUnless(MOD_PATH.is_file(), f"Missing {MOD_PATH}")
class TestCine422Ilce7m3Mod(unittest.TestCase):
    def test_packaging_has_no_movie_nr_item(self):
        blob = MOD_PATH.read_bytes()
        self.assertEqual(parse_smod(blob).name, "Cine422")
        self.assertEqual(_RawSmodV2(blob).item_labels, ["Video Mode", "4K Bitrate", "GOP", "Debayer"])

    def test_a6400_oril_refuses_writes(self):
        fake = bytearray(0x1200000)
        struct.pack_into("<IIII", fake, 0, 0xEA00000A, 0x4C49524F, 4, 0)
        struct.pack_into("<II", fake, 0xB8, 0x644F1000, 0x000D0798)
        m = Cine422Machine(MOD_PATH.read_bytes(), fake, {})
        before = bytes(m.avcam)
        m.call(m.smod.on_off, 1)
        self.assertEqual(bytes(m.avcam), before)
        self.assertIn("st=oril_err", _log(m)[-1])

    @unittest.skipUnless(AVCAM_PATH.is_file() and SABIN.is_dir(), "Local ILCE-7M3 4.04 firmware missing")
    def test_real_firmware_modes_and_bit_exact_off(self):
        raw = AVCAM_PATH.read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(), AVCAM_SHA)
        sabin = {n: (SABIN / n).read_bytes() for n in DCV_NAMES}
        m = _machine(raw, sabin)
        stock = bytes(m.avcam)

        # 1. Defaults: 4K 422, Stock 100M, Short no-B, DCV Soft.
        m.set_cfg(0, 0, 0, 0, 0)
        m.call(m.smod.on_off, 1)
        self.assertIn("CINE_ON rsn=1 cfg=00000 st=ok dcv=mmm nr=-", _log(m)[-1])
        for r in range(6):
            self.assertEqual(m.read_avcam_bytes(ROW0 + r * 0x64 + 0x25, 6), PROF_422)
            self.assertEqual(m.read_avcam_bytes(CH0 + r * 0x28, 6), CH_422)
        self.assertEqual(m.read_avcam_u32(ROW0 + 0x1C), 0x00060001)
        self.assertEqual(m.read_avcam_u32(ROW0 + 0x20), 0x0800000C)
        for r in range(10, 15):
            self.assertEqual(m.read_avcam_bytes(ROW0 + r * 0x64 + 0x25, 6), PROF_422)
            self.assertEqual(m.read_avcam_bytes(CH0 + r * 0x28, 6), CH_422)
            self.assertEqual(m.read_avcam_u32(ROW0 + r * 0x64 + 0x38), 0x00172068)
        for pa, s, _t in HD_SITES:
            self.assertEqual(m.read_avcam_bytes(pa, len(s) // 2).hex(), s)
        self.assertEqual(m.read_avcam_u32(YC_MODE[0]), 0x295)
        for n in DCV_NAMES:
            self.assertEqual(_fnv1a(m.files[m.mounts[f"/usr/sabin/{n}"]]), DCV_CORR_FNV[n])
        # Rows outside the mod's set are untouched (second 4K set 37..42, stock 4:2:2 rows 43..65).
        for r in list(range(15, 66)):
            off = ROW0 + r * 0x64 - AVCAM_PA
            self.assertEqual(m.avcam[off : off + 0x64], stock[off : off + 0x64], f"row {r}")

        # 2. HD 422 uncompressed, 200 Mbps, Stock GOP, DCV Stock.
        m.set_cfg(1, 2, 2, 1, 0)
        m.call(m.smod.cfg_off, 2)
        self.assertIn("CINE_ON rsn=2 cfg=12210 st=ok dcv=uuu nr=-", _log(m)[-1])
        for pa, _s, t in HD_SITES:
            self.assertEqual(m.read_avcam_bytes(pa, len(t) // 2).hex(), t)
        for pa in YC_MODE:
            self.assertEqual(struct.unpack_from("<II", m.avcam, pa - AVCAM_PA), (0x2D9, 0))
        self.assertEqual(m.read_avcam_u32(ROW0 + 0x38), 0x002E40D1)
        self.assertEqual(m.read_avcam_u32(ROW0 + 0x1C), 0x000F0003)
        self.assertEqual(len(m.mounts), 0)

        # 3. Stock 420 while ON: every site and row back to stock.
        m.set_cfg(2, 0, 2, 1, 0)
        m.call(m.smod.cfg_off, 2)
        self.assertIn("st=ok", _log(m)[-1])
        self.assertEqual(bytes(m.avcam), stock)

        # 4. Back to HD 422, then OFF: bit-exact restore.
        m.set_cfg(1, 3, 0, 0, 0)
        m.call(m.smod.cfg_off, 2)
        self.assertIn("st=ok dcv=mmm", _log(m)[-1])
        m.call(m.smod.off_off, 1)
        self.assertIn("CINE_OFF", _log(m)[-1])
        self.assertEqual(bytes(m.avcam), stock)
        self.assertEqual(len(m.mounts), 0)

    @unittest.skipUnless(AVCAM_PATH.is_file(), "Local ILCE-7M3 4.04 firmware missing")
    def test_hd_mode_refuses_unknown_yc_table_and_rolls_back(self):
        raw = AVCAM_PATH.read_bytes()
        m = _machine(raw, {}, yc_stock=False)  # YC mode words not in their booted stock state
        stock = bytes(m.avcam)
        m.set_cfg(1, 0, 0, 1, 0)
        m.call(m.smod.on_off, 1)
        self.assertIn("st=write_err_rb", _log(m)[-1])
        self.assertEqual(bytes(m.avcam), stock)


if __name__ == "__main__":
    unittest.main()
