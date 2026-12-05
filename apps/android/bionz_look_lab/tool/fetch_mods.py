#!/usr/bin/env python3
"""Pin, fetch and list the catalog mods the phone can install, for every camera the Mod Manager covers.

The Mod Manager's catalog (``src/a6400/mod_manager/catalog.py``) has two targets with
runtime mods: ``ilce_6400`` (ILCE-6400, firmware 2.00) and ``ilce_6400a`` (ILCE-6400A,
firmware 1.01). The phone mirrors them: it picks the target from the camera's identity
(model and firmware, read positively), as the Mac's plan refuses a target that does not
match the camera.

What the Mac does not do is tell the two internal builds of ILCE-6400 firmware 2.00
apart: Sony's public updater installs build 8.2.5.7, the captured build the repository's
``ilce_6400`` mods target is 8.2.6.0, both show "2.00", and neither the Mac nor the phone
reads anything that separates them (the updater's QUERY_VERSION gives major and minor
only). Their fixed addresses differ, so most mods exist once per build. The Mac ships
the 8.2.6.0 files (``tools/mod_manager.spec``: ``mods/menu_touch_full``,
``mods/rear_lcd_60fps``, ``mods/open_gate``) and relies on the camera to refuse a wrong
one: Mod Loader v2 compares every hook target with the mod's original bytes before it
switches a mod on (``tools/native_camera/mlv2/core.c`` ``toggle()``: ``tgl_err 2``, the
mod shows ERR, nothing is patched), and Open Gate checks its own data header
(``err=oril_hdr``, ``mods/ilce_6400_8257/README.md``).

The phone tells the builds apart, read-only, as the WiFiSync mod does: the FNV-1a 32 of
the first 4096 bytes of ``/usr/lib/libInfraFsys.so`` (``fnv_file_prefix()`` and
``LIBFSYS_FNV4096`` per target in ``mods/wifisync/wifisync_mod.c``; its README: the
default package pins the live build 8.2.6.0, ``ilce_6400_8257`` the public updater's
8.2.5.7). This tool reads those constants from the source at a pinned upstream commit
(``BUILD_PROBE_COMMIT``) into ``build_probe``. The phone sends a file made for one build
only when the fingerprint names that build; an unknown fingerprint gets no such file
(controller ruling of 30/11). Mod Loader's own checks stay behind it.

For each target, build and catalog mod, this tool keeps the one published file, with its
source, size and SHA-256, or the reason there is none:

- ILCE-6400 2.00, build 8.2.5.7: ``MenuTouchFull.mod`` from release ``mlv2-layout-build-5``
  (its notes: "MenuTouchFull SMOD v2 for 8.2.5.7"); ``OpenGateSensor.mod`` and
  ``OpenGate32.mod`` from ``mods/ilce_6400_8257/`` (its README: emulator only);
  ``RearLcd60fps.mod``, the same file as for 8.2.6.0: its hook and the three functions it
  calls sit at the same offsets with the same code in both builds
  (``tools/research/check_mod_across_builds.py``, ``mods/rear_lcd_60fps/README.md``).
- ILCE-6400 2.00, build 8.2.6.0: the files the Mod Manager itself bundles,
  ``mods/menu_touch_full/MenuTouchFull.mod`` (SMOD v1), ``mods/rear_lcd_60fps/`` and
  ``mods/open_gate/``, and ``mods/mods_tab_look/ModsTabLook.mod``. None has been run from the
  phone on an 8.2.6.0 camera yet.
- ModsTabLook on build 8.2.5.7: its port (``mods/ilce_6400_8257/ModsTabLook.mod``) is not
  offered until a Mod Loader v2 release looks for its hook there (``MTL_8257_WAITS``).
- FilmSimulations and FilmPost on both builds: one file each in ``mods/film_sims/``, with
  their hooks in a per-build "TGT1" table that the core of ``mlv2-layout-build-5`` cannot
  read; not offered until a Mod Loader v2 release can (``FILM_SIMS_WAITS``).
- ILCE-6400A 1.01: ``mods/ilce_6400a/*.mod``, as the Mod Manager bundles them. No Mod
  Loader v2 build is published for this body (the Mac needs one built locally), so the
  phone cannot install them yet.
- Arrivederci on build 8.2.5.7: ``mods/ilce_6400_8257/Arrivederci.mod``, the tone curve only
  (no colour matrix), so nothing it writes is saved in Backup.bin (its README). On 8.2.6.0
  and the ILCE-6400A: computer only (``ARRIVEDERCI_COMPUTER_ONLY``): those files can leave
  their colour matrix saved in Backup.bin, and a phone install must be undone by a restart.
- WiFiSync, on every target and build: ``mods/wifisync/WiFiSync.mod``, one package with a
  camera profile per body and build (its README), the file the Mod Manager bundles.

Repository files come from ivica00/bionz-x-research at commit ``f958fd4e`` (MIT licensed,
LICENSE at its root), WiFiSync's at the commit that added it (``WIFISYNC_COMMIT``).
The binaries are never committed: ``--from DIR`` (release files), the pinned commit in
this clone (``git show``, repository files, never the working tree) or ``--download`` put
them under ``android/app/src/main/assets/mods/<target>[-<build>]/``
(git-ignored), and every file must match its size and SHA-256 and parse with the Mac's
own ``smod.py`` at the pinned SMOD version. The phone checks size and SHA-256 again before
anything is sent to the camera. Mod Loader v2 itself comes from
``tool/fetch_mlv2_release.py``.

``assets/mods/phone_mods.json`` (committed, text only) is written from the pins below and
catalog.py; the app reads it to show what is available for each camera.

Usage:
    python3 tool/fetch_mods.py --from DIR         # copy DIR/<file>, pinned commit for repo files
    python3 tool/fetch_mods.py --download         # release assets and raw files at the pinned commit
    python3 tool/fetch_mods.py --clean            # remove the copied files
    python3 tool/fetch_mods.py --write-manifest   # write assets/mods/phone_mods.json
    python3 tool/fetch_mods.py --check-manifest   # fail if it is stale
    python3 tool/fetch_mods.py --list             # the table: target, build, mod, source, hash

Standard library only.
"""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import types
import urllib.request

APP = Path(__file__).resolve().parents[1]
REPO_ROOT = APP.parents[2]
MOD_MANAGER_DIR = REPO_ROOT / "src" / "a6400" / "mod_manager"
DEST = APP / "android" / "app" / "src" / "main" / "assets" / "mods"
MANIFEST = APP / "assets" / "mods" / "phone_mods.json"

REPOSITORY = "ivica00/bionz-x-research"
RELEASE_TAG = "mlv2-layout-build-5"
RELEASE_URL = f"https://github.com/{REPOSITORY}/releases/download/{RELEASE_TAG}"
# Commit of ivica00/bionz-x-research main that added mods/ilce_6400_8257/ (2026-11-28);
# every other pinned repository file is the same at this commit and on main (2026-11-30).
REPO_COMMIT = "f958fd4ea2e209de7961766b2bf3f1b6cbf07c28"
RAW_URL = f"https://raw.githubusercontent.com/{REPOSITORY}"
# Commit that added the ILCE-6400 ModsTabLook files (branch feat/mods-tab-look-6400; update it
# if that branch is rebased before it is merged).
MTL_COMMIT = "8e0bcb7ad3a048482def77028033360c99b387ed"

BUILD_8257 = "8.2.5.7"
BUILD_8260 = "8.2.6.0"

# Read-only build identification, from the WiFiSync mod's own pins (mods/wifisync/), at
# the ivica00/bionz-x-research main commit that has both targets (2026-11-30).
BUILD_PROBE_COMMIT = "8dfd4f2766981071b499140bb761da8be997450e"
BUILD_PROBE_SOURCE = "mods/wifisync/wifisync_mod.c"
BUILD_PROBE_FILE = "/usr/lib/libInfraFsys.so"
BUILD_PROBE_BYTES = 4096

# The Mod Manager's targets with runtime mods (catalog.SUPPORTED_CATALOG_TARGETS), as the
# phone serves them. "builds": the internal builds the phone has files for, the first one
# the default; an empty build means the target has no build split.
TARGETS: list[dict[str, object]] = [
    {
        "target_id": "ilce_6400",
        "model": "ILCE-6400",
        "firmware_version": "2.00",
        "specs": "BUILTIN_RUNTIME_MODS",
        "loader_release": RELEASE_TAG,
        "loader_reason": None,
        "builds": [BUILD_8257, BUILD_8260],
        "build_probe": True,
    },
    {
        "target_id": "ilce_6400a",
        "model": "ILCE-6400A",
        "firmware_version": "1.01",
        "specs": "BUILTIN_RUNTIME_MODS_ILCE6400A",
        "loader_release": None,
        # tools_bundle.resolve_mlv2_build(): no release for this target, only a bundled or
        # local build; the Mod Manager release (mod-manager-v0.1.0) bundles none. And the Mac's
        # detect_msc_camera() does not read the firmware of a jiritsu_ram_only body, so the
        # phone cannot confirm it (controller ruling of 30/11: computer only for now).
        "loader_reason": (
            "Install from the computer for now: no Mod Loader v2 build is published for the "
            "ILCE-6400A (the Mod Manager needs one built locally, --target ilce_6400a), and its "
            "firmware is not read over USB, so the phone cannot confirm it."
        ),
        "builds": [""],
        "build_probe": False,
    },
]


def _release(asset: str) -> dict[str, str]:
    return {
        "kind": "release",
        "repository": REPOSITORY,
        "tag": RELEASE_TAG,
        "asset": asset,
        "url": f"{RELEASE_URL}/{asset}",
    }


def _repo(path: str, commit: str = REPO_COMMIT) -> dict[str, str]:
    return {
        "kind": "repository",
        "repository": REPOSITORY,
        "commit": commit,
        "path": path,
        "url": f"{RAW_URL}/{commit}/{path}",
    }


def _pin(filename: str, size: int, sha256: str, smod_version: int, version: str, source: dict[str, str],
         note: str | None = None, warning: str | None = None):
    pin = {
        "filename": filename,
        "size": size,
        "sha256": sha256,
        "smod_version": smod_version,
        "version": version,
        "source": source,
        "note": note,
    }
    # Only for a file whose risk differs from the catalog's per-mod warning: it replaces
    # that warning for this build (phone_mods.json "warning" on the file).
    if warning is not None:
        pin["warning"] = warning
    return pin


def _bundled(path: str, size: int, sha256: str, smod_version: int, layout: str, note: str | None = None,
             commit: str = REPO_COMMIT):
    return _pin(
        path.rsplit("/", 1)[1], size, sha256, smod_version,
        f"{layout}, repository {commit[:8]} (the file the Mod Manager bundles)", _repo(path, commit), note,
    )


NOT_RUN_8260 = f"Not run from the phone on an {BUILD_8260} camera yet."

# One file for both builds: RearLcd60fps.mod, checked offline on both firmware images
# (tools/research/check_mod_across_builds.py; mods/rear_lcd_60fps/README.md, "FW 2.00 builds").
REAR_LCD_60FPS = ("mods/rear_lcd_60fps/RearLcd60fps.mod", 768,
                  "7767a887ffed98217d99fe7a6b7701a7e33bca2c299e7b2109c312700d3eb2af")
SAME_FILE_8257 = (
    f"The same file as for build {BUILD_8260}: its hook (Backup_read, libbackup.so + 0x1204) and the "
    f"three viewUnified2.so functions it calls sit at the same offsets with the same code in {BUILD_8257}. "
    f"Ran on one ILCE-6400 {BUILD_8257} (owner's observation reported 2026-12-04; no log collected), "
    "not run from the phone yet."
)
NOTE_8260 = (
    f"Not run on an {BUILD_8260} camera yet: checked offline in Unicorn against that build's files. "
    "Not run from the phone yet."
)


def build_probe() -> dict[str, object]:
    """The fingerprint table: FNV-1a 32 of libInfraFsys.so's first 4096 bytes -> build."""

    def show(path: str) -> str:
        try:
            return subprocess.run(
                ["git", "show", f"{BUILD_PROBE_COMMIT}:{path}"],
                cwd=REPO_ROOT, check=True, capture_output=True, text=True,
            ).stdout
        except (OSError, subprocess.CalledProcessError) as exc:
            raise SystemExit(
                f"{path} at {BUILD_PROBE_COMMIT[:8]} is not in this clone (git fetch the upstream main): {exc}"
            ) from exc

    src = show(BUILD_PROBE_SOURCE)
    readme = show("mods/wifisync/README.md")
    if f'fnv_file_prefix("{BUILD_PROBE_FILE}", {BUILD_PROBE_BYTES})' not in src:
        raise SystemExit(f"{BUILD_PROBE_SOURCE}: the {BUILD_PROBE_FILE} fingerprint is no longer {BUILD_PROBE_BYTES} bytes")
    if f"`{BUILD_8260}`" not in readme or f"`{BUILD_8257}`" not in readme:
        raise SystemExit("mods/wifisync/README.md no longer names both builds")
    blocks = [
        m for m in re.finditer(r"#ifdef TARGET_ILCE6400_8257(.*?)#else(.*?)#endif", src, re.S)
        if "LIBFSYS_FNV4096" in m.group(1) and "LIBFSYS_FNV4096" in m.group(2)
    ]
    if len(blocks) != 1:
        raise SystemExit(f"{BUILD_PROBE_SOURCE}: expected one TARGET_ILCE6400_8257 block with LIBFSYS_FNV4096")
    block = blocks[0]

    def fnv(text: str) -> str:
        m = re.search(r"#define LIBFSYS_FNV4096\s+0x([0-9A-Fa-f]{8})u", text)
        if m is None:
            raise SystemExit(f"{BUILD_PROBE_SOURCE}: LIBFSYS_FNV4096 not found")
        return m.group(1).lower()

    # The 8257 branch pins the public updater's build; the default one the live 8.2.6.0.
    table = {fnv(block.group(1)): BUILD_8257, fnv(block.group(2)): BUILD_8260}
    if len(table) != 2:
        raise SystemExit("both builds have the same fingerprint")
    return {
        "path": BUILD_PROBE_FILE,
        "bytes": BUILD_PROBE_BYTES,
        "fnv1a32": table,
        "source": f"{BUILD_PROBE_SOURCE} LIBFSYS_FNV4096 at {BUILD_PROBE_COMMIT[:8]}",
    }


# (target, build) -> catalog id -> the published file.
PINS: dict[tuple[str, str], dict[str, dict[str, object]]] = {
    ("ilce_6400", BUILD_8257): {
        "menu_touch_full": _pin(
            "MenuTouchFull.mod", 3_016, "6abfd294cbd72f36cfda4e6ad4e02ece3754886b145128f823e6593c0b796ad5", 2,
            f"MTF2 for {BUILD_8257}, release {RELEASE_TAG}", _release("MenuTouchFull.mod"),
        ),
        "open_gate_sensor": _pin(
            "OpenGateSensor.mod", 6_672, "ae4d498b4f628db50e9a1478136d8a1d97393ca4a2f25f8928391509fbd57ee6", 2,
            f"{BUILD_8257} port, emulator only, repository {REPO_COMMIT[:8]}",
            _repo("mods/ilce_6400_8257/OpenGateSensor.mod"),
        ),
        "open_gate_32": _pin(
            "OpenGate32.mod", 9_780, "dd06fa2671da5d7b1c4693f9d18e4b12a659aeee40b514f54a26f33b46af2de4", 2,
            f"{BUILD_8257} port, emulator only, repository {REPO_COMMIT[:8]}",
            _repo("mods/ilce_6400_8257/OpenGate32.mod"),
        ),
        "rear_lcd_60fps": _bundled(
            *REAR_LCD_60FPS, 2, f"captured 2.00 build {BUILD_8260}, same code in {BUILD_8257}",
            note=SAME_FILE_8257,
        ),
    },
    ("ilce_6400", BUILD_8260): {
        "menu_touch_full": _bundled(
            "mods/menu_touch_full/MenuTouchFull.mod", 2_940,
            "334a3dd491d04a87e5318694ac652fca65dfe7cd2575e7e6886620bc282b1b80", 1, f"captured 2.00 build {BUILD_8260}",
            note=f"SMOD v1, as the Mod Manager bundles it. {NOT_RUN_8260}",
        ),
        "rear_lcd_60fps": _bundled(*REAR_LCD_60FPS, 2, f"captured 2.00 build {BUILD_8260}", note=NOTE_8260),
        "mods_tab_look": _pin(
            "ModsTabLook.mod", 2_000, "07a684c6c29e08b4001708b92cc10c4847a05ec8247f60859de5e8b110e05f15", 2,
            f"captured 2.00 build {BUILD_8260}, repository {MTL_COMMIT[:8]}",
            _repo("mods/mods_tab_look/ModsTabLook.mod", MTL_COMMIT),
            note=(
                "Built with mods/mods_tab_look/build_mtl_v2_wsl.sh --target ilce_6400, checked in Unicorn "
                f"with the Mod Loader v2 core. {NOT_RUN_8260}"
            ),
        ),
        "open_gate_sensor": _bundled(
            "mods/open_gate/OpenGateSensor.mod", 6_672,
            "f6cfed5215cfa69b160b9a2ca9fafecb2f97edd4f60ff9210a7ced492170839f", 2, f"captured 2.00 build {BUILD_8260}",
            note=NOT_RUN_8260,
        ),
        "open_gate_32": _bundled(
            "mods/open_gate/OpenGate32.mod", 9_788,
            "cf782455097396083362a4b1a6dc876bd44af4633b167ea2376ed924e6384c1d", 2, f"captured 2.00 build {BUILD_8260}",
            note=NOT_RUN_8260,
        ),
    },
    ("ilce_6400a", ""): {
        mod_id: _bundled(f"mods/ilce_6400a/{name}", size, sha, 2, "ILCE-6400A 1.01")
        for mod_id, name, size, sha in (
            ("menu_touch_full", "MenuTouchFull.mod", 3_032, "b4e30572bf3282f860b9c21564b054e31302a98a3f4c811d54b96cd3beb9f35c"),
            ("mods_tab_look", "ModsTabLook.mod", 2_000, "e8d526bcb54e2561cfe5d489365808f69a4fbdb0078186859e04ff432afaf9eb"),
            ("rear_lcd_60fps", "RearLcd60fps.mod", 768, "4412826ec817b7745c31be0fffa0716bbf242443bf60e3980486781727f85719"),
            ("open_gate_sensor", "OpenGateSensor.mod", 6_672, "4237297ff3aa32463ef2c0d042ae66551755a92e45290625b29db4bb93807dd9"),
            ("open_gate_32", "OpenGate32.mod", 9_788, "bfc03026fec4f1cac951017d5f909721bdf81c8f0b31f788b244fc18ee7414dd"),
            ("open_gate_5400_test", "OpenGate_5400_Test.mod", 1_388, "11524dbf4abd8b9aa1ad375450dc76e6ef9ac7860335f84adef5aa44f46d515f"),
            ("rcraw_enable_test", "RCRAW_Enable_Test.mod", 1_184, "43953573166bd8be5410122626615b1d3ffb9c58a23cae5ec83320ee103ce487"),
            ("rcraw_w2_probe", "RCRAW_W2_Probe.mod", 780, "213983f17e7e08d5ad0e7e7c97fc452f10333c260b0ff8db4314459df0083a0d"),
            ("photon_bin_6mp", "PhotonBin6MP.mod", 6_188, "ef5af925becb321b29da55440d1c8e6ace650b099690cda1b3193747a219017f"),
            ("usb_streaming_test", "UsbStreamingTest.mod", 2_784, "431482047d39bb9cf23a7c042b20d93cf4189e8046344c34a48634c39ecad289"),
        )
    },
}

# WiFiSync: one package for every body and build it has a camera profile for, pinned at
# the commit that added it. Upstream merges pull requests with merge commits (#1034 and
# #1035 kept their commits), so this one is on the upstream branch once merged.
# This is the universal package (#1224): it has the card catalog (/status catalog 1).
WIFISYNC_COMMIT = "05179687bee5995234b6821acd371b8d57fefa9c"
WIFISYNC = ("mods/wifisync/WiFiSync.mod", 122_448, "7802fe52c354b8e84a989a9075ca1dd6eae2ae0f7c88ba5de232fea5e0410258")
WIFISYNC_LAYOUT = "one package, a camera profile per body and build"
WIFISYNC_NOTES = {
    ("ilce_6400", BUILD_8257): (
        f"Ran on one ILCE-6400 {BUILD_8257} on 2026-12-05 (owner's observation: default "
        "resolver=shadow, 80 MHz, loaded from the phone; connected, card previews through the "
        "catalog, new shots as previews first, one full file on request, then OFF; no /status or "
        "camera log collected)."
    ),
    ("ilce_6400", BUILD_8260): (
        f"Not run on an {BUILD_8260} camera: its camera profile is checked offline in "
        "Unicorn against that build's files."
    ),
    ("ilce_6400a", ""): (
        "Not run on a physical ILCE-6400A. Not run in the ILCE-6400A emulator either with this file."
    ),
}
for _key, _note in WIFISYNC_NOTES.items():
    PINS[_key]["wifisync"] = _bundled(*WIFISYNC, 2, WIFISYNC_LAYOUT, note=_note, commit=WIFISYNC_COMMIT)

# ModsTabLook's 8.2.5.7 port exists, but the core the phone installs could not show it.
MTL_8257_WAITS = (
    f"ModsTabLook.mod for build {BUILD_8257} is in the repository (mods/ilce_6400_8257/), but the Mod "
    f"Loader v2 core the phone installs (release {RELEASE_TAG}) looks for its hook at the {BUILD_8260} "
    "address only: the mod would switch on and the Mods tab would keep the sixth tab's icon. It is "
    "offered once a Mod Loader release has the 8.2.5.7 check (core.c mtl_present())."
)


def _per_build_table_waits(path: str) -> str:
    """Why a mod whose hooks sit in a per-build "TGT1" table is not offered (both builds)."""
    name = path.rsplit("/", 1)[1]
    return (
        f"{name} ({path}) keeps its hooks in a per-build table (SMOD v2 flag 64, \"TGT1\") that Mod "
        "Loader v2 reads since c05299ab (core.c targets_parse(), 2026-12-01). The Mod Loader v2 core "
        f"the phone installs (release {RELEASE_TAG}) has no such reader: the mod would switch on "
        "with none of its hooks. It is offered once a Mod Loader release reads that table."
    )


# FilmSimulations and FilmPost (catalog since #1188): one file for both builds, hooks per build.
FILM_SIMS_WAITS = {
    "film_simulations": _per_build_table_waits("mods/film_sims/FilmSimulations.mod"),
    "film_post": _per_build_table_waits("mods/film_sims/film_post_mod/FilmPost.mod"),
}

# (target, build) -> catalog id -> why there is no file for that build.
NOT_PUBLISHED: dict[tuple[str, str], dict[str, str]] = {
    ("ilce_6400", BUILD_8257): {"mods_tab_look": MTL_8257_WAITS, **FILM_SIMS_WAITS},
    ("ilce_6400", BUILD_8260): dict(FILM_SIMS_WAITS),
    ("ilce_6400a", ""): {},
}

# Catalog id -> why the phone leaves it to the computer on every target and build, though
# files are published. Empty since Arrivederci has a phone file for build 8.2.5.7; the
# per-build refusals are in NOT_PUBLISHED.
COMPUTER_ONLY: dict[str, str] = {}

# Arrivederci v5 (129,444 bytes in release mlv2-layout-build-5, and its port in
# mods/ilce_6400a/) can leave its colour matrix saved in Backup.bin, while a phone install
# must stay RAM-only and be undone by a restart (controller ruling of 30/11): computer only
# on 8.2.6.0 and on the ILCE-6400A. No other mod of either catalog writes Backup.bin.
ARRIVEDERCI_V5 = {
    "filename": "Arrivederci.mod",
    "size": 129_444,
    "sha256": "46c41981e7b37231a6cadb0d033f514c5b05a17ecb38c85f68d909d64a0b64b7",
    "source": _release("Arrivederci.mod"),
}
ARRIVEDERCI_COMPUTER_ONLY = (
    "Computer only for now: Arrivederci can leave its colour matrix saved in the "
    "camera's settings (Backup.bin), and a phone install must be undone by a restart."
)
NOT_PUBLISHED[("ilce_6400", BUILD_8260)]["arrivederci"] = ARRIVEDERCI_COMPUTER_ONLY
NOT_PUBLISHED[("ilce_6400a", "")]["arrivederci"] = ARRIVEDERCI_COMPUTER_ONLY

# Arrivederci for build 8.2.5.7: the tone curve only (EC record 31), no colour matrix, no
# sabin mounts, no CC tuning or RefAdr write, so a restart undoes it (mods/ilce_6400_8257/).
# Commit that added the file (branch feat/arrivederci-8257; update it if that branch is rebased).
# The catalog's Arrivederci warning (catalog.py) is about the colour matrix saved in Backup.bin;
# it stays for 8.2.6.0 and the ILCE-6400A. This file writes no matrix, so its own warning says so.
ARRI_8257_WARNING = (
    f"Tone curve only on {BUILD_8257}: no colour matrix, nothing is saved at power-off, and a restart "
    "returns to stock. Turn Arrivederci OFF in camera MENU -> Mods before recording normal footage."
)
ARRI_8257_COMMIT = "fa9f5cc734aca3a97f1234f50a12d762bca55ff3"
PINS[("ilce_6400", BUILD_8257)]["arrivederci"] = _pin(
    "Arrivederci.mod", 1_692, "a34256b880d2d798d33e3c2765c665149490764e85bb62ee996091a9d2b0ca13", 2,
    f"{BUILD_8257} tone curve only, repository {ARRI_8257_COMMIT[:8]}",
    _repo("mods/ilce_6400_8257/Arrivederci.mod", ARRI_8257_COMMIT),
    note=(
        f"Tone curve only on {BUILD_8257}: no colour matrix, so nothing is saved in Backup.bin and a "
        "restart undoes it. Built with mods/arri_isp/arrivederci/build_v3_wsl.sh --target "
        f"ilce_6400_8257, checked offline in Unicorn and in the {BUILD_8257} emulator (ON, OFF, ON). "
        "Not run on a camera yet."
    ),
    warning=ARRI_8257_WARNING,
)

_PACKAGE = "_phone_mods_source"


def _load_mac_modules() -> tuple[types.ModuleType, types.ModuleType]:
    """smod.py and catalog.py from their files, as tool/gen_mods_catalog.py loads them."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    try:
        from gen_mods_catalog import _tools_bundle_stand_in  # noqa: PLC0415
    finally:
        sys.path.pop(0)
    package = types.ModuleType(_PACKAGE)
    package.__path__ = [str(MOD_MANAGER_DIR)]
    sys.modules[_PACKAGE] = package
    stand_in = _tools_bundle_stand_in()
    stand_in.__name__ = f"{_PACKAGE}.tools_bundle"
    sys.modules[f"{_PACKAGE}.tools_bundle"] = stand_in
    loaded = {}
    for name in ("smod", "catalog"):
        full = f"{_PACKAGE}.{name}"
        if full not in sys.modules:
            spec = importlib.util.spec_from_file_location(full, MOD_MANAGER_DIR / f"{name}.py")
            module = importlib.util.module_from_spec(spec)
            sys.modules[full] = module
            spec.loader.exec_module(module)
        loaded[name] = sys.modules[full]
    return loaded["smod"], loaded["catalog"]


def asset_dir(target_id: str, build: str) -> str:
    """Where a target's files sit under the APK's assets/mods/ ("ilce_6400-8.2.5.7")."""
    return f"{target_id}-{build}" if build else target_id


def _all_pins():
    for (target_id, build), pins in PINS.items():
        for mod_id, pin in pins.items():
            yield target_id, build, mod_id, pin


def build_manifest() -> dict[str, object]:
    """phone_mods.json: every target's catalog mods, in catalog order, with a file or a reason per build."""
    _, catalog = _load_mac_modules()
    targets = []
    for t in TARGETS:
        target_id = str(t["target_id"])
        specs = getattr(catalog, str(t["specs"]))
        ids = [s.id for s in specs]
        builds = [str(b) for b in t["builds"]]
        for build in builds:
            pinned = set(PINS[(target_id, build)])
            reasons = set(NOT_PUBLISHED[(target_id, build)])
            known = pinned | reasons | (set(COMPUTER_ONLY) & set(ids))
            unknown, missing = known - set(ids), set(ids) - known
            both = pinned & (reasons | set(COMPUTER_ONLY))
            if unknown or missing or both:
                raise SystemExit(
                    f"{target_id} {build or '(one build)'}: pins out of step with catalog.py: "
                    f"unknown {sorted(unknown)}, missing {sorted(missing)}, pinned and refused {sorted(both)}"
                )
        mods = []
        for spec in specs:
            # What plan_install() reads from a catalog entry, as catalog.py sets it.
            entry: dict[str, object] = {
                "id": spec.id,
                "filename": spec.filename,
                "title": spec.title,
                "exclusive_group": spec.exclusive_group,
                "requires_ack": spec.requires_ack,
                "warning": spec.warning,
                "computer_only": spec.id in COMPUTER_ONLY,
                "reason": COMPUTER_ONLY.get(spec.id),
            }
            files = []
            for build in builds:
                pin = PINS[(target_id, build)].get(spec.id)
                if spec.id in COMPUTER_ONLY:
                    continue
                if pin is not None:
                    if pin["filename"] != spec.filename:
                        raise SystemExit(f"{target_id} {spec.id}: pinned {pin['filename']}, catalog says {spec.filename}")
                    files.append({
                        "build": build,
                        "available": True,
                        "asset": f"{asset_dir(target_id, build)}/{spec.filename}",
                        "size": pin["size"],
                        "sha256": pin["sha256"],
                        "smod_version": pin["smod_version"],
                        "version": pin["version"],
                        "source": pin["source"],
                        "note": pin["note"],
                        "reason": None,
                        **({"warning": pin["warning"]} if "warning" in pin else {}),
                    })
                else:
                    files.append({"build": build, "available": False, "reason": NOT_PUBLISHED[(target_id, build)][spec.id]})
            entry["files"] = files
            mods.append(entry)
        targets.append({
            "target_id": target_id,
            "model": t["model"],
            "firmware_version": t["firmware_version"],
            "builds": builds,
            "build_probe": build_probe() if t["build_probe"] else None,
            "loader_release": t["loader_release"],
            "loader_reason": t["loader_reason"],
            "mods": mods,
        })
    return {
        "generator": "apps/android/bionz_look_lab/tool/fetch_mods.py",
        "catalog_source": "src/a6400/mod_manager/catalog.py",
        "asset_dir": "mods",
        "targets": targets,
    }


# Why a mod made for one build is not sent when the camera's build is not known.
UNKNOWN_BUILD_REASON = (
    "The camera's build was not read, or its fingerprint is not one of the builds the phone "
    "has files for: no file made for one build is sent (the phone never guesses)."
)


def catalog_view(manifest: dict[str, object], target_id: str, build: str | None) -> list[dict[str, object]]:
    """One target and build as the planner sees it: each mod available with its file, or why not.

    [build] None on a target with a build probe: the build is unknown, every file made for
    one build is refused (CameraScanner does the same).
    """
    target = next(t for t in manifest["targets"] if t["target_id"] == target_id)
    if target["build_probe"] is None:
        build = target["builds"][0]
    out = []
    for m in target["mods"]:
        f = next((f for f in m["files"] if f["build"] == build), None)
        available = bool(f and f["available"])
        if m["computer_only"]:
            reason = m["reason"]
        elif available:
            reason = None
        elif build is None:
            reason = UNKNOWN_BUILD_REASON
        else:
            reason = f and f["reason"]
        out.append({
            **{k: m[k] for k in ("id", "filename", "title", "exclusive_group", "requires_ack")},
            # A file's own warning replaces the catalog's for that build.
            "warning": (f.get("warning") if available else None) or m["warning"],
            "available": available,
            "reason": reason,
            "asset": f["asset"] if available else None,
            "sha256": f["sha256"] if available else None,
        })
    return out


def render_manifest() -> str:
    return json.dumps(build_manifest(), indent=2, ensure_ascii=False) + "\n"


def check(target_id: str, build: str, mod_id: str, data: bytes) -> None:
    """Size, SHA-256, then the Mac's own SMOD parser at the pinned SMOD version."""
    pin = PINS[(target_id, build)][mod_id]
    actual = hashlib.sha256(data).hexdigest()
    if len(data) != pin["size"] or actual != pin["sha256"]:
        raise SystemExit(
            f"{pin['filename']} ({target_id} {build}): {len(data)} bytes, sha256 {actual}; "
            f"expected {pin['size']} bytes, {pin['sha256']}"
        )
    smod, _ = _load_mac_modules()
    info = smod.parse_smod(data, filename=str(pin["filename"]))
    if info.version != pin["smod_version"]:
        raise SystemExit(f"{pin['filename']} ({target_id} {build}): SMOD v{info.version}, pinned v{pin['smod_version']}")


def _at_commit(commit: str, path: str) -> bytes | None:
    """The file at the pinned commit from this clone, or None when the clone lacks it (shallow)."""
    try:
        return subprocess.run(
            ["git", "show", f"{commit}:{path}"], cwd=REPO_ROOT, check=True, capture_output=True,
        ).stdout
    except (OSError, subprocess.CalledProcessError):
        return None


def _read(pin: dict[str, object], source_dir: Path | None, download: bool) -> bytes:
    name = str(pin["filename"])
    src = pin["source"]
    if source_dir is not None and (source_dir / name).is_file() and src["kind"] == "release":
        return (source_dir / name).read_bytes()
    # A repository file is read at its pinned commit, never from the working tree: the
    # tree can hold a newer build at the same path (mods/wifisync/WiFiSync.mod).
    if src["kind"] == "repository":
        data = _at_commit(str(src["commit"]), str(src["path"]))
        if data is not None:
            return data
    if download:
        with urllib.request.urlopen(src["url"], timeout=60) as response:
            return response.read()
    raise SystemExit(f"{name}: not found in {source_dir or 'this clone at its pinned commit'}; use --download or --from DIR")


def print_table() -> None:
    manifest = build_manifest()
    for t in manifest["targets"]:
        print(f"Target {t['target_id']}: {t['model']} FW {t['firmware_version']}, loader "
              f"{t['loader_release'] or 'none: ' + str(t['loader_reason'])}")
        if t["build_probe"]:
            p = t["build_probe"]
            print(f"  build from FNV-1a of {p['path']} [0:{p['bytes']}]: "
                  + ", ".join(f"{k} = {v}" for k, v in p["fnv1a32"].items()))
        for m in t["mods"]:
            if m["computer_only"]:
                print(f"  {m['filename']:24} computer only")
                continue
            for f in m["files"]:
                label = f["build"] or "-"
                if f["available"]:
                    src = f["source"]
                    where = f"{src['tag']}/{src['asset']}" if src["kind"] == "release" else f"{src['path']}@{src['commit'][:8]}"
                    print(f"  {m['filename']:24} {label:8} yes {f['size']:>7} B  SMOD v{f['smod_version']}  {where}  {f['sha256']}")
                else:
                    print(f"  {m['filename']:24} {label:8} no  {f['reason']}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--from", dest="source", type=Path, help="folder holding the release files")
    group.add_argument("--download", action="store_true", help="download them (release and pinned commit)")
    group.add_argument("--clean", action="store_true", help="remove the copied files")
    group.add_argument("--write-manifest", action="store_true", help="write assets/mods/phone_mods.json")
    group.add_argument("--check-manifest", action="store_true", help="exit 1 when phone_mods.json is stale")
    group.add_argument("--list", action="store_true", help="print the catalog table")
    args = parser.parse_args()

    if args.clean:
        shutil.rmtree(DEST, ignore_errors=True)
        print(f"removed {DEST}")
        return 0
    if args.list:
        print_table()
        return 0
    if args.write_manifest or args.check_manifest:
        text = render_manifest()
        if args.check_manifest:
            current = MANIFEST.read_text(encoding="utf-8") if MANIFEST.is_file() else ""
            if current != text:
                print(f"{MANIFEST.relative_to(REPO_ROOT)} is out of date; run {Path(__file__).name} --write-manifest.")
                return 1
            print(f"{MANIFEST.relative_to(REPO_ROOT)} is up to date.")
            return 0
        MANIFEST.parent.mkdir(parents=True, exist_ok=True)
        MANIFEST.write_text(text, encoding="utf-8")
        print(f"Wrote {MANIFEST.relative_to(REPO_ROOT)}")
        return 0

    files: dict[str, bytes] = {}
    total = 0
    for target_id, build, mod_id, pin in _all_pins():
        data = _read(pin, args.source, args.download)
        check(target_id, build, mod_id, data)
        files[f"{asset_dir(target_id, build)}/{pin['filename']}"] = data
        total += len(data)
    shutil.rmtree(DEST, ignore_errors=True)
    for rel, data in files.items():
        dest = DEST / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.parent / f".{dest.name}.tmp"
        tmp.write_bytes(data)
        tmp.replace(dest)
        print(f"{rel}: {len(data)} bytes, sha256 ok")
    print(f"{len(files)} files, {total} bytes in {DEST.relative_to(APP)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
