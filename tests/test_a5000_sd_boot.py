"""Hermetic tests for the a5000 clean-boot autostart config generation.

No emulator, no guest, no firmware input: only the pure env.txt / install-script builders.
"""
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.join(HERE, "..", "mods", "a5000", "sd_boot", "install_autostart.py")
spec = importlib.util.spec_from_file_location("a5000_install_autostart", MOD)
ia = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ia)


class EnvTxtTest(unittest.TestCase):
    def test_preload_line_first(self):
        self.assertEqual(ia.env_txt("/setting/a5k/loader.so", []),
                         "LD_PRELOAD=/setting/a5k/loader.so\n")

    def test_extra_env_one_per_line_in_order(self):
        body = ia.env_txt("/setting/a5k/loader.so", ["MODS_DIR=/android/mnt/sdcard/MODS", "DEBUG=1"])
        self.assertEqual(body.splitlines(),
                         ["LD_PRELOAD=/setting/a5k/loader.so",
                          "MODS_DIR=/android/mnt/sdcard/MODS", "DEBUG=1"])
        self.assertTrue(body.endswith("\n"))

    def test_payload_path_must_be_one_token(self):
        for bad in ("", "/a b/x.so", "/a\nb.so"):
            with self.assertRaises(ValueError):
                ia.env_txt(bad, [])

    def test_extra_env_must_be_name_value_without_whitespace(self):
        for bad in ("NOEQUALS", "=novalue", "A B=1", "A=b c"):
            with self.assertRaises(ValueError):
                ia.env_txt("/setting/a5k/loader.so", [bad])


class InstallScriptTest(unittest.TestCase):
    def test_writes_setting_only_and_touches_dmode(self):
        lines = ia.env_lines("/setting/a5k/loader.so", ["MODS_DIR=/android/mnt/sdcard/MODS"])
        s = ia.install_script("/setting/a5k/loader.so", lines)
        self.assertIn(": > /setting/env.txt", s)
        self.assertIn(": > /setting/mode/dmode", s)
        self.assertIn("cp /android/a5k/loader.so /setting/a5k/loader.so", s)
        # the payload lands under /setting, never under the read-only /usr
        self.assertNotIn("/usr/", s)

    def test_uses_echo_not_printf(self):
        # the guest busybox has no printf/wc/head/tr; env.txt must be written with echo
        s = ia.install_script("/setting/a5k/loader.so", ia.env_lines("/setting/a5k/loader.so", []))
        self.assertNotIn("printf", s)
        self.assertIn("echo 'LD_PRELOAD=/setting/a5k/loader.so' >> /setting/env.txt", s)

    def test_each_env_line_appended_in_order(self):
        lines = ia.env_lines("/setting/a5k/loader.so", ["A=1", "B=2"])
        s = ia.install_script("/setting/a5k/loader.so", lines)
        # truncate precedes the first append, and each line is its own echo append
        self.assertLess(s.index(": > /setting/env.txt"), s.index("echo 'LD_PRELOAD"))
        self.assertLess(s.index("echo 'A=1'"), s.index("echo 'B=2'"))

    def test_remove_clears_both_files(self):
        self.assertIn("rm -f /setting/env.txt /setting/mode/dmode", ia.REMOVE_SCRIPT)

    def test_env_line_is_shell_quoted(self):
        s = ia.install_script("/setting/a5k/loader.so", ["LD_PRELOAD=x", "A='q'"])
        # single quotes in a line are escaped so the value cannot break out of the echo
        self.assertIn("'\\''", s)


if __name__ == "__main__":
    unittest.main()
