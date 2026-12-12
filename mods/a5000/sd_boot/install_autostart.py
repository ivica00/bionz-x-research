#!/usr/bin/env python3
"""a5000 (ILCE-5000) clean-boot autostart: Sony init's own LD_PRELOAD path.

This is the camera's OWN stock mechanism, not a QEMU or kernel change. `/sbin/init`'s
`check_mode_file()` sets `is_oreore_env=1` whenever `/setting/mode/dmode` exists;
`set_oreore_env()` then `putenv`s every `NAME=VALUE` token from `/setting/env.txt`, and that
environment is inherited by `bootin.elf` and thus by `im.elf` (LD_PRELOAD is cleared only after
bootin is launched). So a `.so` named in env.txt's `LD_PRELOAD` is loaded into `im.elf` at boot,
with no ptrace, so the menu and key input stay fully operable. This is exactly how the
OpenMemories autostart works on the device, and it is the entry point an SD mod loader for this
body would use (the loader payload itself is NOT part of this tool; see
`docs/a5000/SD_LOADER_PORT.md`).

Both files live on `/setting` (rw FAT, NAND-backed, reboot-recoverable). `/usr` (`nflasha15`) is a
read-only FTL that rejects large writes, so the payload `.so` must live under `/setting` too.

This tool installs or removes ONLY that autostart plumbing; it does not write any Sony firmware
byte and it carries no payload of its own. On a real camera, writing `/setting` is a NAND change
governed by the loader repo's hardware-verification rule, not by this one; everything here was
exercised only in the `sony-a5000` QEMU machine.

    install_autostart.py --port 46310 --so loader.so [--dst /setting/a5k/loader.so] [--env N=V ...]
    install_autostart.py --port 46310 --remove

Env: A5K_EMU = the a5000 emulator checkout (tools/a5kshell.py).
"""
import argparse
import os
import subprocess
import sys

EMU = os.environ.get("A5K_EMU", "")
DEFAULT_DST = "/setting/a5k/loader.so"
GD = "/android/a5k"  # writable tmpfs the stock android mount provides


def env_lines(dst, extra):
    """The /setting/env.txt lines: LD_PRELOAD first, then each extra NAME=VALUE. Pure function.

    init's parser splits on whitespace, so one token per line. Validated so each line is a single
    whitespace-free token and so the shell writer below cannot be broken out of.
    """
    if not dst or any(c in dst for c in " \n\t"):
        raise ValueError("payload path must be a single whitespace-free token: %r" % dst)
    lines = ["LD_PRELOAD=" + dst]
    for e in extra:
        if "=" not in e or e[0] == "=" or any(c in e for c in " \n\t"):
            raise ValueError("--env must be NAME=VALUE with no whitespace: %r" % e)
        lines.append(e)
    return lines


def env_txt(dst, extra):
    """The /setting/env.txt body (one line per token, trailing newline). For the file contract."""
    return "\n".join(env_lines(dst, extra)) + "\n"


def install_script(dst, lines):
    """The guest shell one-liner that places the .so and writes env.txt + dmode. Pure function.

    The guest busybox (ash) has no `printf`, `wc`, `head` or `tr`, so env.txt is written with the
    `echo` builtin, one appended line at a time, after truncating the file.
    """
    base = os.path.basename(dst)
    writes = ": > /setting/env.txt; " + "".join(
        "echo %s >> /setting/env.txt; " % _shq(line) for line in lines)
    return (
        "mkdir -p %s %s /setting/mode; " % (os.path.dirname(dst), GD)
        + "cp %s/%s %s; chmod 755 %s; " % (GD, base, dst, dst)
        + writes
        + ": > /setting/mode/dmode; sync; echo INSTALLED; cat /setting/env.txt"
    )


REMOVE_SCRIPT = "rm -f /setting/env.txt /setting/mode/dmode; sync; echo REMOVED"


def _shq(s):
    return "'" + s.replace("'", "'\\''") + "'"


def _sh(port, cmd):
    out = subprocess.run(
        [sys.executable, "-I", EMU + "/tools/a5kshell.py", "--port", str(port), "run", cmd],
        capture_output=True, text=True, timeout=180)
    return out.stdout + out.stderr


def _push(port, src, dst_rel):
    subprocess.run(
        [sys.executable, "-I", EMU + "/tools/a5kshell.py", "--port", str(port), "push", src, dst_rel],
        check=True, timeout=180)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", default="46310", help="A5K_SHELL guest shell port")
    ap.add_argument("--so", help="host path to the payload .so to preload")
    ap.add_argument("--dst", default=DEFAULT_DST, help="guest path under /setting for the .so")
    ap.add_argument("--env", action="append", default=[], help="extra NAME=VALUE for env.txt")
    ap.add_argument("--remove", action="store_true", help="disable autostart (rm env.txt/dmode)")
    a = ap.parse_args()
    if not EMU:
        sys.exit("set A5K_EMU to the a5000 emulator checkout")

    if a.remove:
        print(_sh(a.port, REMOVE_SCRIPT))
        print("autostart removed; reboot (keeping /setting) to return to pure stock")
        return
    if not a.so:
        ap.error("--so is required unless --remove")

    lines = env_lines(a.dst, a.env)
    _push(a.port, a.so, os.path.join(GD, os.path.basename(a.dst)))
    print(_sh(a.port, install_script(a.dst, lines)))
    print("reboot the SAME nand (keep /setting) to load %s into im.elf at boot" % a.dst)


if __name__ == "__main__":
    main()
