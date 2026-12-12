# a5000 clean-boot autostart (SD-boot entry point)

`install_autostart.py` installs the camera's **own** stock LD_PRELOAD autostart on the ILCE-5000, so
a payload `.so` loads into `im.elf` at every power-on without ptrace. It is the entry point an SD mod
loader for this body would use; the loader payload itself is **not** part of this tool and is still
open (see [`docs/a5000/SD_LOADER_PORT.md`](../../../docs/a5000/SD_LOADER_PORT.md)).

## Mechanism (Sony init, not a patch)

`/sbin/init`'s `check_mode_file()` sets `is_oreore_env=1` when `/setting/mode/dmode` exists;
`set_oreore_env()` then `putenv`s each `NAME=VALUE` from `/setting/env.txt`. That environment is
inherited by `bootin.elf` and then `im.elf`, so a `.so` named in `LD_PRELOAD` is loaded into `im.elf`
at boot. This is the same technique OpenMemories autostart uses on the device.

Both files live on `/setting` (rw FAT, NAND-backed, reboot-recoverable); `/usr` is a read-only FTL,
so the payload `.so` is placed under `/setting` too.

## Use

```
A5K_EMU=<a5000 emulator checkout> \
  python3 mods/a5000/sd_boot/install_autostart.py --port 46310 --so loader.so
# reboot the SAME nand (keep /setting) -> loader.so is in im.elf at boot
A5K_EMU=... python3 mods/a5000/sd_boot/install_autostart.py --port 46310 --remove
```

`--dst` sets the guest path (default `/setting/a5k/loader.so`); `--env NAME=VALUE` adds extra env
lines (for example a mods directory for the payload to scan).

## Scope and safety

- This tool writes only the autostart plumbing (`/setting/env.txt`, `/setting/mode/dmode`) and copies
  a `.so` the caller supplies. It writes no Sony firmware byte and carries no payload of its own.
- Everything here was exercised only in the `sony-a5000` QEMU machine. On a real camera, writing
  `/setting` is a NAND change governed by the loader repo's hardware-verification and recovery rule,
  not by this repository. Removing the two files (or restoring `/setting` from a backup) returns the
  camera to pure stock.
- The config builders (`env_txt`, `install_script`) are pure functions, covered by
  `tests/test_a5000_sd_boot.py` with no emulator or firmware input.
