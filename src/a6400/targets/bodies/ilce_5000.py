"""Sony ILCE-5000 (a5000) reference profile: CXD90014, not a BIONZ X CXD90045 body.

Registered in ``CXD90014_REGISTRY`` only, so CXD90045 runners that walk
``DEFAULT_REGISTRY`` never see it.
"""
from __future__ import annotations

from src.a6400.targets.bodies._common import ref
from src.a6400.targets.profile import SOC_CXD90014, STATUS_REFERENCE, TargetProfile

A5000_MODS = "docs/evidence/external-a5000-mods/README.md"

ILCE_5000 = TargetProfile(
    target_id="ilce_5000",
    model_name="Sony ILCE-5000 (a5000)",
    status=STATUS_REFERENCE,
    soc=SOC_CXD90014,
    soc_verified=True,
    firmware_version="1.10",
    kernel_version="3.0.27_nl-rt106",
    sources={
        "firmware_version": ref(A5000_MODS, "public updater Update_ILCE5000V110.exe, booted in sony-a5000"),
        "kernel_version": ref(A5000_MODS, "uname -a in the guest shell of an emulated 1.10 boot"),
    },
    boundaries=(
        "Different SoC: CXD90014 (quad Cortex-A5). No CXD90045 address, module, USB or "
        "boot-layout claim applies to this body.",
        "soc_verified rests on the updater's crypterName: CXD90014 and the mach-cxd90014 "
        "paths in its 1.10 vmlinux.bin, not on /proc/cpuinfo of a body.",
        "Emulator observations only (the sony-a5000 QEMU machine of Oein/a5000-cfw, which is "
        "not part of this repository); no camera was used.",
        "No kallsyms, uipc_queues or USB identity are claimed yet.",
        "Mod Loader v2, SD auto-boot and the Mod Manager do not support this body; only the "
        "RAM-only menu rows in mods/a5000/mods_menu exist.",
    ),
    notes="Menu rows: mods/a5000/mods_menu (the a6000 Mods menu method).",
)
