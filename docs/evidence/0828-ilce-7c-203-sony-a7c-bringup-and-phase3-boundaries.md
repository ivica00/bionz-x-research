# E0828 — ILCE-7C FW 2.03 QEMU (`sony-a7c`) Bringup, Offset Maps, and Phase 3 Boundaries

- **ID:** E0828
- **Date:** 2026-12-04
- **Claim:** Parameterizing `sony_a6400.c` (`SonyBodyProfile`), `cxd90045_cam.c` (`sg-clock-hz`), and `cxd90014_vph.c` (`aif-busy-us`) for `sony-a7c` (`ilce_7c`), mapping `sony-a7c.fe_xram` (`0xFE220000..0xFEFFFFFF`) at priority `-1`, and adding the 20 ms PCIe SD card-detect poll (`cxd90045_pcie_card_cd_tick`) and 2-frame `cakey_latch` enables `ILCE-7C` FW 2.03 (`Update_ILCE7CV203.exe`) to boot cleanly in QEMU 11.1.3 to `im.elf`, double-buffered OSD (`[VPH] ch53`), active `[VPH] ch51` YUV liveview bars, and mounted FAT32 `pcie-sd0` (`mmca10: p1`) with Sony `AVF_INFO`/`PRIVATE/M4ROOT` DB creation, while preserving all `-M sony-a6400` defaults. Remaining Phase 3 boundaries are also recorded below.
- **Status:** partly verified (QEMU only; no physical camera). Kernel/OSD/liveview/SD-mount/DB-init and FW 2.03 layout checks pass; post-`ch51` shooting-mode UI keys, `WATCHDOG=0` requirement, `loadvm` resume fault (`0x6377ad8a`), and `MLV2_TARGET_A7C_203` C wiring remain open.
- **Firmware:** `ILCE-7C` FW 2.03 (`Update_ILCE7CV203.exe`, SHA-256 `e382c3deecb8d0fe8463a2451ddbfa897cd131a1797170d05936fabc4ffaf6f8`, 367,091,632 B).
- **Builds on:**
  - [E9317](9317-ilce-7c-camcore-sequence-errors-and-s-ele-refresh-assert.md) (S-Ele Refresh / SGC3 / VPH AIF busy / SG clock / F304 on `sony-a7c`).
  - [E9318](9318-ilce-7c-mod-loader-core-load-cpu-pin-and-menu-relayout.md) (Mod Loader v2 `a7c` target).
  - [E9204](9204-ilce-7c-menu-after-liveview-and-focus-bracket.md) (sub-micro slot-A key polling & FocusBracket).

## 1. FW 2.03 Unpack, Packaged Inputs, and Offset Maps

- **Packaged partitions & binaries (`nflasha3` / `nflasha15` / `nflasha5` / `nflasha7`):**
  - `vmlinux.bin` (4,117,760 B): `01d7229106f96142ef28c2096994f1b7b2fb6c93cfb69e6d8629c7426aeee7fe`; 24,519 decoded `kallsyms` symbols; all 6 USB gadget symbols in `src/a6400/targets/bodies/ilce_7c.py` match FW 2.03.
  - `av-cam.bin` (17,398,676 B): `0c77df5708ce672306a431ec26f4bce41765598b487402fe32eb887f3169c3b9` (ORIL v4 at `0x635c6000`).
  - `SUBMICRO_RX_BY_BODY["ilce_7c"] = (0x034433A4, 0x03443524)` added to `tools/research/qemu_packaged_inputs.py`; packaged into `artifacts/ilce7c-203/qemu-inputs/` (`emmc.img`, `idt_cam.bin` `45ffdff1...`, `submicro-frames-powered.bin` `2d1bd115...`).
  - Across 13 FW 2.03 `.ko` modules (`emmc.ko`, `mmc_core.ko`, `mmc_drv.ko`, `mmcioWrapper.ko`, `liro.ko`, `dmm.ko`, `osal_uipc.ko`, `usb*`): `vermagic 3.0.27_nl-rt106+ SMP preempt mod_unload ARMv7`, zero unresolved function symbols. `usb_extcmd.ko` (`050ff391...`) and `libusbcmd.so` (`23b94deb...`) drifted from the FW 2.00 live pull in `ilce_7c.py`.
- **`mlv2` FW 2.03 layout (`tools/native_camera/mlv2/a7c_layout.py`):**
  - `viewUnified2.so` (`236532d4...`, 13,605,332 B): `SET_TEXT` PLT `0x1821ec` / GOT `0xb84860`, `SET_MODE` PLT `0x18910c` / GOT `0xb86928`, `set_root` `0x800bc0`, `refresh` `0x800ff8`, `open_item` `0x8015bc`, `MENU_REFRESH_OFF` `0x801688`, `rect_tbl1_slot6` `0xa00460`, `rect_tbl2_slot6` `0xa004e0`, `V1_ANCHOR` `0xd9f98c`. `verify_fw203_view()` passes all 7 checks.
  - `libObj.so` (`a05b335e...`, 21,285,392 B): `event_new` `0x00108c40`, `event_ctor` `0x008a02e9`, `event_push` `0x008a1895`, `event_mgr` `0x0148d210`, `GOT_RELOC` `0x013d9e74`. `verify_fw203_libobj()` passes all 5 checks.
  - `libtestcmd.so` (`c0f79975...`, 10,128 B): `rx_filesz = 0x203c`, `shim_offset = 0x2800`. `im.elf` (`ed01c9b3...`, 23,240 B): `entry = 0x92b1`, `main = 0xa229`.

## 2. QEMU `sony-a7c` Implementation & Verified Behaviour

- **`SonyBodyProfile` & QMP isolation (`sony_a6400.c`, `cxd90045_cam.c`, `cxd90014_vph.c`):**
  - `ilce_7c` profile sets `ram1_size = 256 * MiB`, `sg_clock_hz = 43156837ULL`, `vph_aif_busy_us = 2000`.
  - QMP `qom-list` / `qom-get` on `/machine` (88 properties) confirms `-M sony-a7c` differs from `-M sony-a6400` only on `camera-model` (`'ilce_7c'`), `sg-clock-hz` (`43156837`), `type` (`'sony-a7c-machine'`), and `vph-aif-busy` (`True`); all other 84 properties match `sony-a6400` defaults.
- **Unmodelled `0xFE5F5450` null-deref fix (`sony_a6400.c`):**
  - Initial FW 2.03 liveview boot crashed at 41.9 s in `liro-kliro_65` (`PC=0x63daea30`, page domain fault at `0x00000022`) because `PGD[0xfe5]` maps `0xFE5F0000` 1:1 to PA `0xFE5F0000` beyond `CXD90045_SRAM_SIZE` (`0x220000`). Mapping `sony-a7c.fe_xram` (`0xFE220000..0xFEFFFFFF`) at priority `-1` (gated on `sony_body_is_a7c()`) eliminated the fault with zero `S-Ele Refresh` or `CamCore` errors.
- **PCIe Card Reader, Rear Controls, and 2-frame `cakey_latch` (`sony_a6400.c`):**
  - Added 20 ms `cxd90045_pcie_card_cd_tick()` polling SDHCI `0x34` bit 6 when `pcie-sd0`/`pcie-sd1` is attached, plus `sony_body_is_a7c()`-gated ADC1/GPIO rear-control mappings (`Fn`=45 / `Delete`=520, mode dial ADC1 ch4/ch5, EV dial ADC1 ch6/ch7, wheel `±1`, `A` on GPIO 2, `C` on GPIO 3, `H` half-press) and 2-frame `cakey_latch` in `sony_a6400_rear_key` / `sony_a6400_submicro_patch_slot_a`.
- **End-to-end `-M sony-a7c` boot with FAT32 `pcie-sd0`:**
  - Clean boot to `LIRO` (`9.355519s`), `im.elf` (`!!! GLES Vecgen disabled.`), double-buffered OSD (`[VPH] ch53 base=0x22ab2000`/`0x22b48000`, `ctrl=0x2`, `lb=0x500`, `lines=480`, `en144=0x3000232`), active E-mount `fe50f18` I2C (`0x85`/`0x8a`), and `pcie-sd0` FAT32 detection (`[UHS-II]Host Ver = 2`, `mmc_mmcp_detect_uhs()`, `mmca10: p1` at ~80–81 s) with Sony DB initialization (`AVF_INFO/*`, `PRIVATE/M4ROOT/*`).
  - Dismissing the initial Language/Area/Date/Time wizard (`ret`/`up`+`ret`) reaches `[VPH] ch51` YUV liveview bars (`0x16a00000`/`0x16b2c000`, `lines=570`/`684`, `en144=0x1000233`). Slot-A polling (`tx21=190`, `tx61=190`, `tx31=319` in 8 s) remains active during `ch51` liveview.

## 3. Open Phase 3 Boundaries

- **Watchdog:** Default `WATCHDOG=1` (`cxd4115-wdt: ch0 expired`) resets the guest at ~123 s; long interactive runs require `WATCHDOG=0`.
- **Post-`ch51` shooting-mode UI keys:** Once `[VPH] ch51` liveview is active, the OSD settles to a minimal `P` badge (`sha=54d293c1e69f31b6`) and shooting-mode UI keys (`m` MENU, `p` PLAY, `f` Fn, `up` DISP, `5` Mode Dial) produce `changed=False` in `screendump`, blocking `MENU -> Shooting -> Drive Mode`, SD Format, Playback, and `PC Remote` menu enablement (`DCTL` remains `0x00000000` after `usb-vbus=true`).
- **Still / XAVC S capture:** Two-stage shutter (`s` -> `spc`) blanks `vph` with zero `[CAIF]`/`[JPEG]`/`.JPG`/`.ARW` output; movie (`r`) initializes `AVF_INFO`/`PRIVATE/M4ROOT` with zero `[IMOLA]`/`.MP4`/`.MTS` output.
- **`savevm`/`loadvm`:** `LOADVM=liveview_ready` triggers a `liro-kliro_101` page domain fault at `0x6377ad8a` (`pbl_aif_set_func` chain, `[0x64280bac+0x38]==0`) on resume; cold boots have zero faults.
- **`mlv2` FW 2.03 C target:** `a7c_layout.py` and `FocusBracket.mod` (`SMOD` v2) are ready, but `mlv2.h` / `mlv2_guard.c` / `core.c` / `build_wsl.sh` still compile only `MLV2_TARGET_A7C` (FW 2.00 `0x7fada8`), not `MLV2_TARGET_A7C_203` (`0x801688`).
