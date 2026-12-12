# a5000 SD mod loader

`loader.c` builds `mods_loader.so`, loaded into `im.elf` at boot by the autostart in
[`mods/a5000/sd_boot`](../sd_boot/README.md). It is the CXD90014 counterpart of
[Mod Loader v2](../../../tools/native_camera/mlv2) and reuses its on-disk **SMOD v2** format
(`mlv2.h`) and syscall helpers (`mlv2_sys.h`).

## What it does

- **Default (safe, verified in the emulator):** the constructor self-gates to `im.elf`, scans
  `/android/mnt/sdcard/MODS` and `/setting/a5k/mods` for `.mod` files, reads and validates each
  SMOD v2 header (magic, version, code/bss sizes, entry offsets, hook count) and logs it to
  `/setting/a5k/mods_loader.log`. It does **not** map or run mod code in the constructor, so the UI
  comes up normally.
  Anything beyond discovery runs in a **deferred worker thread** (a raw `clone` sharing `im.elf`'s
  address space, waiting ~45 s past boot — the constructor is too early and wedges the UI), selected
  by a marker file in the mods directory:
- **`MENU_ROWS` (recommended) — toggle rows in Sony's own MENU, verified in the emulator.** The worker
  builds a row for each discovered mod on the **Application tab**, labelled with the mod's name (minus
  `.mod`), with the stock On/Off options. Choosing **On** applies the mod (map RWX → FNV-1a verify →
  hooks → `on(2)`); **Off** runs its `off(2)`. This is an in-process port of
  [`mods/a5000/mods_menu`](../mods_menu/README.md): the row value handlers live in this `.so`, so the
  five `CmnViewProcessDataMgr` vtable slots point straight at them (no code cave), and the
  row/option/page `CmnViewSettingNode`s are built in one anonymous mapping and spliced onto the live
  Application tab (library bases resolved from `/proc/self/maps`). Verified: two mods appeared as named
  rows, switching one On ran its `on(2)` inside `im.elf` with the whole UI healthy (receipt §7).
- **`APPLY_WORKER` — auto-apply, verified in the emulator.** The worker maps, FNV-verifies and runs
  `on(2)` for every auto-on mod (no menu rows). Verified: a hook-free auto-on mod's `on(2)` ran inside
  `im.elf` with the UI healthy (receipt §6).
- **`APPLY_IN_CTOR` — apply in the constructor. Wedges `im.elf`** (too early); kept only to show the
  engine, not for use.

  Default is discovery-only. Both working paths needed a per-CPU `ml_cacheflush` (not `ml_flush_all`'s
  affinity juggling, which hangs off the main thread) and PIC mod code (`-fpie`). Remaining work is
  tracked in [`docs/a5000/SD_LOADER_PORT.md`](../../../docs/a5000/SD_LOADER_PORT.md).

## Build

```
mods/a5000/mods_loader/build.sh OUTDIR            # OUTDIR/mods_loader.so
mods/a5000/mods_loader/build.sh OUTDIR testmod    # + OUTDIR/testmod.elf (hook-free test mod)
```

The test mod is packed into SMOD v2 with the shared tool:

```
python -m tools.research.pack_mod_v2 --elf OUTDIR/testmod.elf --name "A5K Test" \
    --on tm_on --off tm_off --bss 4 --auto-on --out A5KTest.mod
```

## Scope and safety

- RAM-only: the loader maps mod code into `im.elf` with `mmap`/`mprotect`; it writes no Sony firmware
  byte on disk. A power cycle is stock once the autostart is removed.
- Everything was exercised only in the `sony-a5000` QEMU machine; no camera was used.
- Switching a row Off runs the mod's `off(2)`, reverts its hook bytes and unmaps the code; On again
  re-applies. The On/Off/On cycle was verified in the emulator with a hook-free mod.
- Not yet: the RLC1/SMNU/TGT1/EXC1 SMOD v2 trailers; per-a5000-library hook-site tables for real
  feature mods (the hook apply/revert engine is exercised only by the test contract and a hook-free
  toggle, not yet against a live a5000 hook site).
- Header-validation, the default-off apply gate, and the menu-row encoding are pinned by
  `tests/test_a5000_mods_loader.py` (no emulator or firmware input).
