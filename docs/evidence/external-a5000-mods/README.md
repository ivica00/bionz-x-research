# External receipt: a5000 Mods menu rows on ILCE-5000 FW 1.10 — 2026-12-12

External contributor receipt. It is not a numbered upstream milestone and does not advance the a6400
status. Body: none. Everything ran in the `sony-a5000` QEMU machine of
[Oein/a5000-cfw](https://github.com/Oein/a5000-cfw) (`packages/emulator`, repository commit `d65414d`,
QEMU branch commit `5ae5f85`) on a clone of a provisioned NAND image, firmware **1.10**, UI language
Korean. No camera was used.

Mod: [`mods/a5000/mods_menu`](../../../mods/a5000/mods_menu/README.md). RAM-only: the installer writes
`im.elf` process memory only, and a power cycle is stock.

Labels: **[E]** emulator, **[H]** host test, **[S]** static analysis, **[I]** inference.

## Inputs (official `Update_ILCE5000V110.exe`, unpacked with fwtool, `nflasha15`)

| File | SHA-256 |
| --- | --- |
| `lib/viewUnified2.so` | `2eb191b1c021c9cdc6e19bad1690745bad97680618621b8e78e9e260a86c708c` |
| `lib/CautionConfig.so` | `bd4c6123774062b1910422f0a3d6416bcbb97c225cdcd5485f528322ef9d16a9` |
| `lib/libptp.so` | `3f1545bce28d724620885ecd250f8ef8f1175ae58503aa1b212074b22e223113` |
| `lib/libmprdummy.so` | `335410c77d1d35fb49cff36d3c81163cb5a8d071f3f7ca3fd201da03d5e798a0` |
| `share/app/string_korean.uxc` | `20e694a00b65a28a0a790ec5f14ad754bc41e7d054bc409a04214013cefba373` |

Body identity: the updater's `config.yaml` (fwtool) has `crypterName: CXD90014`, and its
`vmlinux.bin` (`nflasha3`) holds `arch/arm/mach-cxd90014/` paths. [E] `uname -a` in the guest shell:
`Linux localhost 3.0.27_nl-rt106 #1 SMP PREEMPT RT Tue Oct 7 01:51:57 JST 2014 armv7l`. This backs
the `ilce_5000` reference profile (`src/a6400/targets/bodies/ilce_5000.py`, `CXD90014_REGISTRY`).

`libptp.so` and `libmprdummy.so` have the hashes listed for the ILCE-6000 3.21 in the
[a6000 Mods receipt](../external-a6000-mods/README.md).

Tools: clang 19 / ld.lld (armv7a, Thumb-2, `-Os`, no FPU, no runtime helpers), llvm-objdump,
pyelftools, capstone, Python 3.13. Guest access: the emulator's root shell on UART2
(`tools/a5kshell.py`), keys and screen dumps through the QEMU monitor.

## 1. Static layout

- [S] `CmnViewProcessDataMgr::CmnViewProcessDataMgr(ViewBaseProduct*)` (`viewUnified2+0x1942cc`)
  stores the vtable address point `viewUnified2+0x414f70`. Slots `+0xC`, `+0x20`, `+0x24`, `+0x30`,
  `+0x38` hold `+0x1944ef`, `+0x19442b`, `+0x194413`, `+0x1943d3`, `+0x1943a3`. Each calls the ProcId
  lookup at `+0x1942fc` (returns 0 for ids above `0xE3`) and forwards to the same virtual offsets as
  on the a6000 (`+0x14`, `+0x2c`, `+0x30`, `+0x3c`, `+0x44`).
- [S] `CautionConfig.so` exports the node vtable `_ZTV18CmnViewSettingNode` (`+0x17af90`) and the
  `SetupDemoMode` property lists. Root: `{0, 5, 0xA=2, 0xB=0, 0xD=0x87}`; On: `{0, 5, 0xA=0, 0xB=2,
  0xE=0, 0xF=0}`; Off: `{0, 5, 0xA=0, 0xB=2, 0xE=1, 0xF=1}`. These ids are one lower than the ids
  the a6000 installer uses (`0xB`, `0xC`, `0xE`, `0xF`, `0x10`).
- [S] Menu root `viewUnified2+0x4822d4` (model type 23), tab 4 node `+0x480fc0` with one page
  `+0x4823ec` (Application List, Introduction). From `docs/RE/menu/0001` of Oein/a5000-cfw.
- [S] Free space: libptp.so R E filesz `0x1e2f0` (zero to `+0x1f000`); libmprdummy.so is 5700 B, so
  its rw page holds file bytes up to `+0x9644`; viewUnified2.so RW memsz ends at `+0x488164`.
- [S] 208 files under `lib/` and `bin/` plus the non-string, non-image `.uxc` files were scanned for
  `0x0204xxxx` words; the installer uses string resids absent from that set.

## 2. Emulator runs

Boot A (fresh NAND clone, im.elf pid 145, MENU not opened before the install):

- [E] `probe`: tab and page nodes have the `CmnViewSettingNode` vptr, the page has 2 rows, both stock
  props objects hold 6 properties. Before the first MENU open the page entries are CautionConfig
  `.bss` nodes and the node fields from `+0x10` are zero.
- [E] `install` (2 demo rows): every region passed the precheck, write and read-back. MENU >
  Application showed "Prism Test" and "Prism Mode" under the two stock rows, both "Off" (끔).
- [E] "Prism Test" opened a popup with On / Off, the current value marked. Choosing On showed "On"
  (켬) on the row. "Prism Mode" opened Off / Alpha / Beta; choosing Beta showed "Beta" on the row.
  `status`: values `[0, 2]`, `set_calls` 2, the five slots ours.
- [E] `revert`: every pointer region restored, node memory and cave cleared. MENU opened afterwards.
- [E] `install --mods 14` after that (MENU had been opened and closed): 16 rows on pages 1-3 of the
  tab (4 + 6 + 6), counter "1 2 3". "Mod 12" on page 3 set to On: `status` shows row 13 = 0.
- [E] `revert`, then `install --mods 38`: 40 rows on 7 pages, counter "1 … 7". Regions: `rw_mpd`
  2412 B, `rw_vu` 3380 B, `cave` 2792 B, 42 strings. "Mod 34" on page 7 set to On and shown as On.
- [E] `revert` of the 40 rows: all regions restored or cleared; the Application tab was back to one
  page with the two stock rows.
- [E] im.elf kept pid 145 through all of it (uptime about 40 min).
- [E] After both reverts, Enter on the Application tile of the tile menu opened the Camera tab,
  page 1, once each; paging to the Application tab worked. Not investigated: the monitor keys are
  timing-sensitive in this emulator, and the cursor memory of the cleared nodes may also play in.

Earlier boots of the same session:

- [E] After MENU has been opened once, the entries of a stock page array are heap objects and the
  page node has its parent set. An install after that works as well (boot A, third item).
- [E] The rows also appeared on Setup page 3 (`viewUnified2+0x481dac`) in an earlier run of the
  same handlers; that page was not kept as the target.
- [E] Writes to `/proc/<pid>/mem` work on the stock kernel (3.0.27) for the rw page, the r-x cave
  and the read-only string mapping.

## 3. Host test

- [H] `python3 -m unittest tests.test_a5000_mods_menu`: node and property-list encoding, page split,
  allocator region boundaries, and the install / revert script structure. No firmware input.

## 4. Not done

- No camera run. The emulator runs Sony's unmodified firmware, but a real ILCE-5000 was not used.
- Only Korean was the UI language. Label lengths and the free strings depend on the mapped file.
- [I] A resid that code computes instead of storing would not be seen by the scan. No stock screen
  showed a relabelled string in these runs; not every screen was visited.
- The idle power save turned the emulated camera off once (warm off). After the wake-up the keys did
  not respond, with nothing installed; the runs above are from cold boots.
- Tab icon and a cold-boot (SD) loader for this body are open.

## 5. SD card, auto-boot and Mod Manager (survey only)

With an SD image attached (`A5K_SD`), these were observed and recorded in
[docs/a5000/SD_LOADER_PORT.md](../../a5000/SD_LOADER_PORT.md), which also sets out what a `CXD90014`
port of Mod Loader v2, SD auto-boot and the Mod Manager would each need. None has been built or run.

- [E] The card is a FUSE mount at `/android/mnt/sdcard` (`fuse.FuFsys rw`), owned by `im.elf`, and
  is read-write (made `MODS/` and wrote then read a file back). The raw block devices `/dev/mmca`
  (250:10) and `/dev/mmca1` (250:11) are present as well.
- [E] `im.elf` links glibc 2.11.2 with `libdl` and `libpthread` mapped.
- [E] `/setting` is writable and `/setting/mode` is empty (no `dmode`, no `env.txt`). There is no
  `/tmp_bt`; the writable tmpfs is `/android` (and `/tmp`).
- The repository's `CXD90045` Mod Loader v2, SD auto-boot and Mod Manager do not support this body;
  the a6000 (`CXD90014`) does not use them either. a5000 was **not** added to any Mod Manager target
  list, which would otherwise claim support for a body that has never been run.

### SD-boot entry point verified end to end [E]

`mods/a5000/sd_boot/install_autostart.py` was exercised in the emulator with a benign marker `.so`
(constructor self-gates on `comm == "im.elf"`, writes one line to `/setting/a5k/boot_marker.txt`;
no SD read, no firmware patch, no hooks):

- [E] `install` on a booted guest wrote `/setting/env.txt` (`LD_PRELOAD=/setting/a5k/marker.so`,
  `MARKER=1`, 43 B), created `/setting/mode/dmode`, and copied the `.so` under `/setting`.
- [E] After a cold reboot of the same NAND (so `/setting` persists), `/setting/a5k/boot_marker.txt`
  held `marker-in-im.elf` and `/proc/<im.elf>/maps` showed `/setting/a5k/marker.so` mapped (5
  segments) — the stock loader loaded the preload into `im.elf` at boot, with no ptrace.
- [E] `--remove` deleted both `/setting/env.txt` and `/setting/mode/dmode`.
- The first install attempt wrote an empty `env.txt`: the guest busybox `ash` has no `printf`. The
  tool was changed to write env.txt with the `echo` builtin, one line at a time
  (`tests/test_a5000_sd_boot.py::test_uses_echo_not_printf`).
- Not done: this proves only the autostart path; the mod-loader payload the autostart would carry
  is covered next (§6).

## 6. SD mod loader: discovery verified, application gated off [E]

`mods/a5000/mods_loader` builds a preload `.so` (CXD90014 counterpart of Mod Loader v2, reusing its
SMOD v2 format and syscall helpers). Loaded into `im.elf` by the autostart, its constructor
self-gates to `im.elf` and scans `/android/mnt/sdcard/MODS` and `/setting/a5k/mods`.

- [E] A hook-free SMOD v2 test mod (`mods/a5000/mods_loader/testmod.c`, packed with
  `tools.research.pack_mod_v2 --auto-on`, 284 B, 0 hooks) was placed in `/setting/a5k/mods`. After a
  cold boot, `/setting/a5k/mods_loader.log` held `loader_start apply=off`, `discovered
  /setting/a5k/mods/A5KTest.mod`, `code_size 216`, `loader_done`; `/proc/<im.elf>/maps` showed
  `mods_loader.so` mapped; `im.elf` stayed up and the MENU tile grid rendered (screendump). So the
  loader reads and validates mods from the card inside `im.elf` without disturbing the UI.
- [E] With `/setting/a5k/mods/APPLY_IN_CTOR` present (the off-by-default apply path, which maps the
  mod RWX, verifies its FNV-1a, and runs its `on(2)`), a cold boot **wedged `im.elf`**: the UI never
  came up and the guest shell stopped answering. Applying/running a mod in the preload constructor is
  too early.
- [E] A deferred worker thread (opt-in via `/setting/a5k/mods/APPLY_WORKER`) **applies the mod and
  works**: a raw `clone` thread sharing `im.elf`'s address space waits ~45 s past boot, scans, and
  applies. On a cold boot the log read, in order: `loader_start apply=worker`, `discovered …
  A5KTest.mod` / `code_size 220`, `loader_done`, `worker_spawned ok`, `worker_wake`, `discovered …`,
  `testmod-on-in-im.elf` (the mod's `on(2)` ran inside `im.elf`), `applied … A5KTest.mod`,
  `worker_done`. `im.elf` stayed up (pid 147), and after a key the **shooting-screen OSD rendered
  fully** — the camera UI is healthy with the mod applied. Two fixes made this work: a per-CPU
  `ml_cacheflush` instead of `ml_flush_all`'s affinity juggling (which hangs off the main thread),
  and PIC mod code (`-fpie`) so the mod runs at the loader's mmap base (a `-fno-pic` mod used
  absolute `movw/movt` and faulted).
- [E] The constructor-time apply path (`/setting/a5k/mods/APPLY_IN_CTOR`) still wedges `im.elf`
  (too early). It stays off; the worker path is the one that works.
- So the default is discovery-only, and application is the opt-in worker path. Remaining:
  hook-bearing feature mods need per-a5000-library hook-site tables — see
  [docs/a5000/SD_LOADER_PORT.md](../../a5000/SD_LOADER_PORT.md) §1.

## 7. SD mod loader: Mods-menu rows on the Application tab, with toggle→apply [E]

With `/setting/a5k/mods/MENU_ROWS` present, the deferred worker builds a toggle row for each
discovered mod on the **Application tab of Sony's own MENU** and applies the mod when its row is
switched On. This is an in-process port of `mods/a5000/mods_menu` (`mm_install.py`): the five
`CmnViewProcessDataMgr` vtable slots point at handlers in the loader `.so`, and the row/option/page
`CmnViewSettingNode`s are built in one anonymous mapping and spliced onto the live Application tab
(library bases resolved from `/proc/self/maps`).

- [E] Two hook-free test mods were placed in `/setting/a5k/mods` as `Blackout.mod` and
  `FreeCapture.mod`. After a cold boot the log read `loader_start apply=menu`, `discovered …` for
  both, `menu_rows`, `menu_installed`; `im.elf` stayed up.
- [E] Opening MENU → Application tab (screendump) showed, under the stock rows "애플리케이션 목록"
  (Application List) and "소개" (Introduction), two new rows labelled **`Blackout`** and
  **`FreeCapture`**, each with the stock On/Off options (shown "끔" = Off).
- [E] Selecting the `FreeCapture` row opened the stock On/Off popup (켬/끔); choosing **On** logged
  `testmod-on-in-im.elf` (the mod's `on(2)` ran inside `im.elf`) and `menu_on …/FreeCapture.mod`, the
  row's value flipped to "켬" (On) in the list, and the whole MENU/UI stayed healthy.
- [E] Before the label fix, `/proc/self/maps` parsing missed `string_korean.uxc`, so rows fell back to
  the stock "Off" resid and showed "끔"; fixing the `.uxc` match and writing the mod name (minus the
  `.mod` suffix) to an unreferenced string resid produced the named rows above.
- [E] The full On/Off/On cycle was then exercised on a single-mod install (`Blackout`): choosing On
  logged `menu_on` + `testmod-on-in-im.elf`; choosing Off logged `menu_off` + `testmod-off` (the mod's
  `off(2)` ran, then its hook bytes were reverted and the code unmapped — the test mod is hook-free, so
  the revert is a no-op but the `off(2)` + unmap path ran); choosing On again re-applied cleanly
  (`testmod-on-in-im.elf` again). `im.elf` stayed up (pid 146) throughout.
- Remaining: the hook apply/revert engine is exercised only by the header/test contract and a
  hook-free toggle (the verified test mod has no hooks); real feature mods still need
  per-a5000-library hook-site tables — see [docs/a5000/SD_LOADER_PORT.md](../../a5000/SD_LOADER_PORT.md) §1.
- The first loader draft hung `im.elf` because its `getdents64` loop had no `reclen` guard; fixed
  (`tests/test_a5000_mods_loader.py::test_getdents_loop_has_reclen_guard`).
- Host checks of the SMOD v2 header-validation contract and the default-off apply gate:
  `tests/test_a5000_mods_loader.py` (8 tests), no emulator or firmware input.
