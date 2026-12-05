"""Builds and runs the WiFiSync sender thread on the host (mods/wifisync/test_tx_host.c).

The adapter shim compiles the sender out (raw futex and clone). This test copies
the mod's tx block, sock_ready() to the end of sock_send_async() in
wifisync_mod.c, verbatim into the harness and runs it with real threads,
futexes and clone() on the mod's stack address rule: OFF during a send, a
stalled client, the state zeroed under a sender, a sender stuck in the kernel
(no shutdown(), only its own socket left open, OFF still bounded).

Linux x86-64 or aarch64 with gcc only (the mod passes pointers as 32-bit ints:
linked non-PIE, buffers below 2 GiB). Skipped otherwise. Takes about 30 s.
"""
from __future__ import annotations

import platform
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "mods" / "wifisync"


def tx_block(text: str) -> str:
    start = text.index("static int sock_ready(int fd, short events) {")
    end = text.index("#else\n#define WS_TX_STUCK (-2)\nstatic void tx_start(void) {}", start)
    return text[start:end] + "#endif\n"


@unittest.skipUnless(sys.platform.startswith("linux") and platform.machine() in ("x86_64", "aarch64")
                     and shutil.which("gcc"), "the sender harness needs Linux x86-64 or aarch64 and gcc")
class SenderThreadTest(unittest.TestCase):
    def test_sender_thread(self) -> None:
        with tempfile.TemporaryDirectory(prefix="wifisync-tx-") as tmp:
            out = Path(tmp)
            text = (MOD / "wifisync_mod.c").read_text(encoding="utf-8")
            (out / "tx_extract.inc").write_text(tx_block(text), encoding="utf-8")
            exe = out / "tx_host"
            try:
                subprocess.run([
                    "gcc", "-std=gnu11", "-O1", "-g", "-no-pie", "-fno-pie", "-Wall",
                    "-Wno-pointer-to-int-cast", "-Wno-int-to-pointer-cast", "-Wno-unused-function",
                    "-I", str(out), str(MOD / "test_tx_host.c"), "-lpthread", "-o", str(exe),
                ], check=True, capture_output=True, text=True, timeout=120)
            except subprocess.CalledProcessError as exc:
                self.fail(f"harness build failed:\n{exc.stdout}\n{exc.stderr}")
            r = subprocess.run([str(exe)], capture_output=True, text=True, timeout=120)
        fails = [line for line in r.stdout.splitlines() if line.startswith("FAIL")]
        self.assertEqual(fails, [], r.stdout[-4000:])
        self.assertEqual(r.returncode, 0, r.stdout[-2000:] + r.stderr[-2000:])
        self.assertRegex(r.stdout, r"checks=[1-9][0-9]* failures=0")


if __name__ == "__main__":
    unittest.main()
