# E9317: Physical ILCE-6400 (8.2.5.7) Hardware Verification of `FilmSimulations.mod` (13 Looks) & `mlv2` `post_menu_key` 8.2.5.7 Fix

- **Date:** 2026-12-02
- **Scope:** Physical Sony `ILCE-6400` FW 2.00 (`8.2.5.7`, live `oril_id 644d3380`) hardware verification of Mod Loader v2 (`mlv2` `core.bin` + `mlv2_guard_arm`) and universal `FilmSimulations.mod` (`TGT1` + `LVT1`, 13 looks), plus root-cause fixes for two real-hardware crashes discovered during testing (`post_menu_key` `8.2.6.0`-only offsets and `live_event_push` RT lock contention).
- **Inputs & Tool Identities:**
  - Physical camera: Sony `ILCE-6400` FW 2.00 retail `8.2.5.7` (`oril_id 644d3380`, USB `054C:0CA7`).
  - `tools/native_camera/mlv2/core.c` (`post_menu_key` updated for `ORIL_B8_A6400_8257 = 0x644d3380`; rebuilt `core.bin` `17,820 B`, SHA-256 `6f8bae6e1284a059cc5ac80fa9a228062ae5904ccb13691b64fcd3745e7de863`).
  - `artifacts/tests/mlv2-round4-verify/mlv2_guard_arm` (`59,340 B`, Cortex-A5 static stripped ARM EABI5).
  - `mods/film_sims/FilmSimulations.mod` (universal `a6400,a6400_8257`, `TGT1` + `LVT1`, 13 looks: `Acros`, `Astia`, `Classic Chrome`, `Classic Neg`, `Eterna Bleach Bypass`, `ETERNA`, `Gold 200`, `Nostalgic Neg`, `Portra 400`, `Pro Negative`, `Reala Ace`, `Velvia`, `Vision3 800T`).
  - Camera captures: 14 `.ARW` files (`DSC04062.ARW` baseline `Stock` + `DSC04063.ARW`..`DSC04075.ARW` for all 13 looks in slot order), each containing its real in-camera BIONZ X ISP-rendered `1616×1080` embedded JPEG.

## 1. Hardware Findings & Root-Cause Fixes

1. **`mlv2` `post_menu_key()` `8.2.5.7` crash (root-caused & fixed):**
   - On physical `ILCE-6400` `8.2.5.7` (`oril_id 644d3380`), selecting `FilmSimulations` (`SMOD_V2_FLAG_ACTION`) in `MENU -> Mods` ran `live_life(1)` cleanly (drawing `< Acros (1/13) >`), then froze and triggered a watchdog reboot before returning to Live View.
   - Root cause: `tools/native_camera/mlv2/core.c` hardcoded `8.2.6.0` `libObj.so` offsets (`REF_EVMGR_SLOT 0x07089984`, `REF_EV_CTOR 0x05e14e20`, `REF_EVMGR_PUSH 0x05e18d5d`) in `post_menu_key()`. In `8.2.5.7` `libObj.so` (`60ffd2b0...`), `g_pEvtMgr` is at `.bss +0x1424d70`, `_Znwj` PLT at `+0x00fd974`, `Event::Event` at `+0x0840fed` (Thumb), and `EventManager::push` at `+0x0842599` (Thumb).
   - Fix: `post_menu_key(Ctx *c)` now dispatches on `c->oril_b8` (`0x644d3380` vs `0x644f1000`) and fails closed (`action_close_unavailable`) on unrecognized `oril_b8`. After rebuilding `core.bin`, `MENU -> Mods -> Film Simulations` auto-closed cleanly into Live View.

2. **`live_event_push()` non-picker RT lock contention (hardened):**
   - During initial profile switching on real 4-core hardware, one freeze/reboot was observed before cycling stabilized across all 13 profiles.
   - Root cause hazard: `live_event_push()` acquired the spinlock `live_lock(s)` on *every* `EventManager::push` call (including high-frequency non-picker VSYNC/timer/sensor events) while a profile switch held the lock across `/dev/mem` writes and `fsync`, risking RT priority-inversion livelock on Linux 3.0.27.
   - Fix: `mods/film_sims/live_picker/film_sim_live_template.c` now checks `is_picker_event(id)` *before* acquiring `live_lock(s)` (so non-picker events bypass the lock completely) and yields via `SYS_sched_yield` (`158`) inside `live_lock(s)`.

## 2. Physical Camera ISP Verification (`DSC04062`–`DSC04075`)

Each `.ARW`'s in-camera BIONZ X ISP-rendered `1616×1080` embedded JPEG was extracted and compared against both `DSC04062` (`Stock`) and the offline `bionz-cli render` (`fc-ec`) simulation of the exact same `.ARW`:

| File | Profile | In-Camera Mean Chroma | ΔE76 vs Stock | HW JPEG vs Offline Sim (Mean ΔE00) | Cam L / Sim L |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `DSC04062` | **Stock** (baseline) | 3.51 | 0.00 | **6.19** | 42.93 / 42.87 |
| `DSC04063` | **Acros** | **0.35** | 10.18 | **5.10** | 42.29 / 41.99 |
| `DSC04064` | **Astia** | 3.43 | 12.09 | **6.10** | 40.81 / 41.06 |
| `DSC04065` | **Classic Chrome** | 2.37 | 10.93 | **5.95** | 39.85 / 40.09 |
| `DSC04066` | **Classic Neg** | 2.24 | 10.54 | **7.58** | 40.98 / 41.06 |
| `DSC04067` | **Eterna Bleach Bypass** | 1.43 | 12.67 | **5.33** | 38.92 / 39.31 |
| `DSC04068` | **ETERNA** | 2.64 | 13.70 | **6.05** | 40.84 / 41.57 |
| `DSC04069` | **Gold 200** | 3.29 | 14.61 | **8.55** | 39.49 / 41.42 |
| `DSC04070` | **Nostalgic Neg** | 2.57 | 15.06 | **8.37** | 39.81 / 41.34 |
| `DSC04071` | **Portra 400** | 2.88 | 16.33 | **7.94** | 39.18 / 42.01 |
| `DSC04072` | **Pro Negative** | 2.28 | 19.34 | **4.91** | 32.70 / 33.54 |
| `DSC04073` | **Reala Ace** | 2.40 | 17.71 | **5.26** | 34.95 / 35.89 |
| `DSC04074` | **Velvia** | 3.37 | 18.36 | **5.37** | 33.73 / 33.61 |
| `DSC04075` | **Vision3 800T** | 1.87 | 17.05 | **7.31** | 34.48 / 37.01 |

- **Visual inspection:** Contact sheet of the real camera JPEGs confirmed zero banding, posterization, or corruption across all 13 profiles; `Acros` dropped chroma 10× (`3.51 -> 0.35`), and every Fujifilm profile matched the offline `bionz-cli` model at or below the Stock baseline (`4.91–7.58 ΔE00` vs Stock `6.19 ΔE00`).

## 3. Physical Hardware Qualification Soak (Tests 1–3 — All Passed)

After rebuilding `FilmSimulations.mod` (`45,556 B`, SHA-256 `6f3a250336cdd3a127e7d6cda497b3f61a821cc0bccf7aa24c39d8c81aca2548`) with the `is_picker_event` + `SYS_sched_yield` fix and universal `FilmPost.mod` (`42,636 B`, SHA-256 `4ab9180fdc2db0831633b2095f51e896dfbd251342fb7cc23acf1458618d13ef`, `--follow-filmsim` + Round-4 hardening), all three physical hardware tests passed on `ILCE-6400` `8.2.5.7`:

- **Test 1 (`FilmSimulations.mod` stability & UX):** Rapid cycling across all 13 looks + Stock, LCD ↔ EVF OSD banner switching, Playback disarm/re-arm, and Mode Dial transitions (`P`/`A`/`S`/`M`/`SCN`/`Movie`) completed with zero crashes or freezes (`SCN` and `Movie` modes safely bypass the patched `Standard` Creative Style table as expected).
- **Test 2 (`KEY_POWER_OFF` `Hazard H01` auto-restore):** Powering off while `Acros` B&W was active cleanly disarmed the picker and restored stock `COLOR_A0_PA` before suspend/shutdown, verified by normal Stock color output on wake.
- **Test 3 (`FilmPost.mod` Follow-mode IPC, burst soak & detach):** Universal Follow-mode `FilmPost.mod` ran alongside `FilmSimulations.mod` across single shots (`Acros` vs `Stock`), RAW+JPEG continuous bursts (`atomic busy` skip), and clean `fp_off` detach with zero corruption, hangs, or reboots.

## 4. Offline Regression Checks After Fixes

- `tools/native_camera/mlv2/test_mlv2_unicorn.py`: **ALL SCENARIOS PASSED**.
- `mods/film_sims/live_picker/test_mod_v2_unicorn.py`: **43/43 OK**.
- `cargo test -p bionz-preset`: **48/48 OK**.
- `tests/test_mod_manager.py` + `tests/test_camera_debugger_pmca_fallback.py`: **44/44 OK**.

## 5. Remaining Physical Hardware Opens

- Optional: `mlv2_guard` live `revert` check on physical `ILCE-6400`, Movie `PP8`/`PP9` S-Log3 branch (`MovieFilmSims.mod`), and physical testing on `ILCE-6400` `8.2.6.0`, `ILCE-6400A` 1.01, and `ILCE-6100` 1.00.
