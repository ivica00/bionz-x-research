# E0829 — ILCE-6400 mods on the ILCE-7RM4A 1.13: ModsTabLook, MenuTouchFull, RearLcd60fps and DcvSoft, checked in QEMU and Unicorn

Date: 2026-12-04. Offline only: QEMU (`sony-a7rm4a`, `RECIPE=ilce_7rm4a`, `TOUCHSCREEN=1`, E0828),
static analysis of the 1.13 files and Unicorn. No camera was involved. Firmware files and `.mod`
packages are not in the repository; the builds are reproducible from the sources (sec. 5).

Labels: [C] confirmed by a run log, a screenshot, a memory dump or the 1.13 binaries; [I] inference.

## 0. Short answer

Four ILCE-6400 `SMOD v2` mods now build for `--target ilce_7rm4a`. They load under the E0828 Mod
Loader v2 target. In one QEMU session all four ran together, with 0 kernel Oops.

| Mod | Result |
| --- | --- |
| ModsTabLook | [C] The menu draws the MODS tab artwork where E0828 showed the ★ icon. |
| DcvSoft | [C] The ILCE-6400 package, unchanged: the 1.13 tables are byte-identical. ON bind-mounts the three halved tables. |
| RearLcd60fps | [C] Hook applied, live apply ON→OFF→ON works. [open] The override never fired: nothing in the emulator reads BK4 `0x01071489`. |
| MenuTouchFull | [C] Tab tap, row select, row open, popup option, popup close by an outside tap, horizontal page swipe. Rows of the Mods tab are not touch-handled, by design. |

Not ported: SilentShutterUnlock (its hook bytes are absent in 1.13), BitrateBoost, MovieNR and
SLog3Ext (they use 8.2.5.7 `av-cam` RAM addresses; E0826 triages the same problem on the ILCE-7M3).

## 1. Sites

[C] `tools/native_camera/mlv2/ilce7rm4a_mods.py` lists the 39 1.13 sites the three hooked mods
call, hook or read. For each one it records library, offset and how it was found:

- a `.dynsym` name;
- an ARM PLT stub;
- a vtable found through its RTTI name;
- a unique byte head;
- the target of a `bl` at a known site.

`verify(lib_dir)` reads the 1.13 libraries and refuses any row that does not match (39 rows OK).
Optional extra checks pin a GOT slot name, a literal or a `bl` target. Two short accessors
(`MT_MENU_MAIN_STATE`, `MT_POPUP_OPEN`) are not unique in 1.13. They are pinned by a 64-byte head
and by the call that reaches them.

The menu code is the ILCE-6400 2.00 one, as in E0828. The `PAS_MenuListTab` functions sit at the
8.2.5.7 offset plus `0x136bc4`..`0x136ca8`, the popup functions plus `0x1383e0`. The members
MenuTouchFull reads (tab, row, popup and node offsets) are therefore the ILCE-6400 ones. The popup
taps in sec. 3.4 confirm them.

The mods' addresses are reference addresses of a new layout,
`tools/native_camera/mlv2/reference_layout_ilce7rm4a.txt`. It holds the `im.elf` library maps of
QEMU run `mp1`, with the anonymous `.bss` after each library and no `/dev/mem` lines. Its sidecar
`reference_layout_ilce7rm4a.bss.json` comes from `tools.research.layout_bss_caps` (97 libraries,
18 with anonymous `.bss`). `pack_mod_v2 --reloc-layout` then moves each literal and hook by its
library's live base.

### 1.1 ModsTabLook

[C] The 8.2.5.7 lookup `libObj.so + 0x79d526` is at `+0x85fbde` in 1.13. The same 12 bytes
`f8b500af0d460446fff7e2ff` are there, unique, and the `bl` reaches `+0x85fbae`.
`mods_tab_look_trampoline.S` gains the call and resume words. `core.c` `mtl_present()` now checks
the hook word at `+0x85fbde`. `ilce7rm4a_layout.verify_libobj()` checks the lookup site.

### 1.2 RearLcd60fps

[C] The hook is `libbackup.so` `Backup_read` (`+0x1204`; the symbol is `+0x1205`).

| Name | 1.13 address | Found by |
| --- | --- | --- |
| mount-adapter getter | `viewUnified2.so + 0x344bf0` | GOT slot `FeatureManager::TARGET_SETS_val`, byte `+0xc1` |
| panel-out device | `viewUnified2.so + 0x35fd74` | model 6, property `0x1200600b` |
| `setCameraDispResolutionEEFrameRateNoAdapter` | `viewUnified2.so + 0x446ab8` | `.dynsym` |

1.13 changed one call: `CmnViewModelIfWrapper::getModelInfo` takes an `int` model id (6), not a
string. `setEE…NoAdapter` is instruction-identical to the 8.2.5.7 one (`+0x4029a0`), and its 13 BK4
key literals are the same, `0x01071489` included.

### 1.3 MenuTouchFull

[C] The two hooks are the 8.2.5.7 release and press handlers, at `libObj.so + 0x625ee8` and
`+0x625ff4`. Both are masked-identical to 8.2.5.7 over 256 bytes, with the same 12-byte prologues.
The 29 call, vtable and slot addresses are in `menu_touch_full.c` under `TARGET_ILCE7RM4A`. As on
8.2.5.7 and the ILCE-7M3, `push_async_event` dereferences `g_pEvtMgr` once.

### 1.4 DcvSoft

[C] DcvSoft is hookless and has no target. The 1.13 `/usr/sabin/dcv_psf_table_movie{,_4k,_bayer}.bin`
match the 8.2.5.7 ones in size and FNV-1a (`0xc895f1e0`, `0xf7a5de6e`, `0x3075f916`), and 1.13
`av-cam` names the same files. `mods/ilce_6400_8257/DcvSoft.mod` (`481713ef…`) is used as is; a
rebuild is byte-identical.

## 2. Tests

- `tests/test_mods_ilce7rm4a_ports.py` (new).
  - Always: the layout and its sidecar parse, and every site lies inside its library. Each source
    holds the layout base plus the offset of every row it uses. The core checks `+0x85fbde`. DcvSoft
    has no hook and no relocation.
  - With the 1.13 libraries (`ILCE7RM4A_LIB_DIR`): every site verifies, `verify_libobj` passes, a
    row moved by 2 bytes is refused, and the DCV tables match.
- `tests/test_mlv2_target_wiring.py`: `ilce_7rm4a` leaves the "sixth tab icon" pin and has its own
  pin for the hook-word check.
- `tools/native_camera/mlv2/test_mlv2_ilce7rm4a_unicorn.py` maps the real libObj page of the lookup.
  One new case: with the MTL hook in place the core logs `tab_icon_mtl`. Result: `PASS 0`.
- `test_mods_ilce7rm4a_ports`, `test_mlv2_ilce7rm4a_layout` and `test_mlv2_target_wiring`: 33 tests
  OK with the libraries, 33 OK (12 skipped) without them.
- The ILCE-6400 MTF harness (`mods/menu_touch_full/test_mtf_v2_unicorn.py`) still passes on the
  default build.
- 17 builds of the other targets are byte-identical before and after this change: the loader for
  `ilce_6400`, `ilce_6400a`, `a6100`, `a7c`, `ilce_7m3`, `ilce_7rm3a` and `zv_e10`; MTL for
  6400/6400a/8257; MTF for 6400/6400a/8257/7m3; RLCD for 6400/6400a/7m3.

## 3. QEMU

Runs on local disk (sec. 6), with the E0825 QEMU build and the E0828 recipe. The loader is installed
from the serial console as in E0828. The mods are staged from `/setting` into `/tmp_bt/mods`.
Receipts are in `artifacts/qemu-work/a7rm4a/runs-e0829/` (git-ignored): serial logs, events, HMP
dumps and screenshots.

- `mp1`: library maps for the reference layout.
- `mt1`: ModsTabLook alone.
- `m3`: all four mods.
- `d1`: two MenuTouchFull diagnostic builds (sec. 3.4).

In `m3` the guard froze 190 threads, as in E0828. It skipped no thread (`skip=0`) because no
`psm_dig_level_m` thread existed in that boot. `dmesg` showed 0 Oops at the end.

### 3.1 ModsTabLook

[C] In `mt1` and `m3` the seventh tab shows the teal MODS artwork. The row `Mods Tab Look` is ON at
start (auto-ON). The core's `tab_icon_tab6` line is logged at `core_init`, before the mod loads;
`mtl_present()` is evaluated at every draw.

### 3.2 DcvSoft

[C] ON logs `DCV_ON g=1/2 mov=m 4k=m bay=m`, and `/proc/mounts` shows three tmpfs binds on
`/usr/sabin`.

### 3.3 RearLcd60fps

[C] ON logs `on=1 apply=1 dev=1 adp=1`: the panel-out device and mount-adapter getters answer, and
the live `NoAdapter(1)` apply runs. OFF and ON from the Mods tab log `apply=2`, then `apply=1`. The
live `Backup_read` starts with `f8df f004` (`ldr.w pc`), so the hook is in place.

[open] `ovr=0 hits=0` throughout: no `Backup_read` of `0x01071489` reached the hook. The menu showed
Display Quality High. `0x01070c8a`, the first key `setEE…NoAdapter` reads, held 1; it was also forced
to 0 with `bk w` before the toggles (on the ILCE-6400, 0 means High, E0740; on 1.13 the menu showed
High while it held 1, so its meaning here is not settled). `0x01071489` holds 2 in this backup
(`bk r`). [I] The emulated
display path never takes the branch that reads it. The override is therefore backed by the site
analysis (sec. 1.2) and the ILCE-6400 record (E0740), not by a run; a camera run must confirm it.

### 3.4 MenuTouchFull

[C] Sony's `Touch Operation` setting is Off in the QEMU backup. With it Off the firmware delivers no
touch to the menu, and the first taps did nothing. With it On (Setup2), in `m3`:

- a tab tap switched tab (tab 1, tab 2, tab 1);
- a first row tap selected the row, and a second one opened its popup;
- tapping `Standard` in the JPEG Quality popup applied the value;
- a horizontal swipe changed the page (1/15 → 2/15).

The first outside-popup taps, at (13,240) and (620,465), did nothing. Diagnostic builds (`d1`,
loaded with the E0576 reload request) record every press and release hook call. These two taps
reach neither hook, with or without a popup open, so the firmware drops them before the widget
system.

A tap beside the popup at (37,240) reached both hooks and logged `POPUP_CANCEL`, and the popup
closed (`d1-v-popup`, `d1-w-closed`). Outside-tap close therefore works. The dead edge comes from
the touch input path of this emulated body, not from the mod. [I] Whether a real 7RM4A panel
reports those edge points is not known.

[C] A row tap in the injected Mods tab does not move the cursor. This is by design:
`handle_menu_touch` handles rows only in tabs whose content is a plain setting tree, and the
MenuTouchFull README says rows in My Menu and Mods are not touch-handled. Tab taps work from the
Mods tab.

## 4. Not ported

- **SilentShutterUnlock:** 1.13 has no `movw r0, #0xC0B6` hook site. The mod depends on parameter
  and feature ids and on the `libSysDef` DefInh table, so it needs its own analysis.
- **BitrateBoost, MovieNR, SLog3Ext:** they patch fixed `av-cam` RAM addresses of 8.2.5.7. E0826
  shows how the same tables were triaged on the ILCE-7M3.

## 5. Build

```bash
bash mods/mods_tab_look/build_mtl_v2_wsl.sh OUT/mtl --target ilce_7rm4a      # ModsTabLook.mod   1,996 B  827984d4…
bash mods/menu_touch_full/build_mtf_v2_wsl.sh OUT/mtf --target ilce_7rm4a    # MenuTouchFull.mod 3,688 B  e7157718…
bash mods/rear_lcd_60fps/build_v2_wsl.sh OUT/rlcd --target ilce_7rm4a        # RearLcd60fps.mod    768 B  71a4616d…
CI_SKIP_SYSROOT=1 MLV2_TARGET=ilce_7rm4a bash tools/native_camera/mlv2/build_wsl.sh OUT/loader   # core.bin 14,324 B 800710d9…
# DcvSoft: mods/ilce_6400_8257/DcvSoft.mod (2,344 B, 481713ef…)
```

These are the files of the QEMU runs; a rebuild from the sources gives the same SHA-256. CI builds
the three hooked mods for this target.

## 6. Host

`~/dev` (repository and `artifacts/qemu-work`) has been an NFS4 share since 2026-12-04. The QEMU
runs ran on local disk and were copied to `artifacts/qemu-work` afterwards. A file deleted while
still open on NFS becomes `.nfs*`, so a temporary-directory cleanup can fail with "Directory not
empty"; such errors are not code defects. No test in this record showed one.
