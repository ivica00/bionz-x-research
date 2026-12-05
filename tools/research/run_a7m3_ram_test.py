"""Fail-safe host runner for the ILCE-7M3 (a7 III) FW 4.04 RAM-only Mod Loader v2 test.

Executes the E0811 Senser/Jiritsu SET_FILE2 launch sequence against an ILCE-7M3 on
firmware 4.04 with MLV2.TAR staged in SD card Slot 1:
  1. Verifies MLV2.TAR and libJit.so SHA-256 digests before touching USB.
  2. Checks USB PID (accepts only 054C:0C02 Mass Storage or 054C:0336 service mode).
  3. Enters service mode, authenticates, mounts /tmp/jiritsu, uploads libJit.so,
     deletes libJit.so, unmounts, and exits service mode in a guaranteed cleanup block.

Default mode is --check (read-only preflight). Pass --run to execute on a camera.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
from pathlib import Path
import struct
import sys
import time

PINNED_FILES = {
    "MLV2.TAR": (
        727040,
        "82b2264d9adc1a7ab8067df938d89836654e7b97ac408c509ff1d4f2d9aa48fe",
    ),
    "libJit.so": (
        21212,
        "27f3f9a541c38a8bda630a33e9589f810c7e600da9ff30ade80dfa5381654d57",
    ),
}

SONY_VID = 0x054C
PID_AUTO = 0x0C01
PID_MASS_STORAGE = 0x0C02
PID_SERVICE = 0x0336

JIRITSU_CATEGORY = 0x1001
JIRITSU_MOUNT = 0x4002
JIRITSU_SET_FILE_PATH = 0x400F
JIRITSU_SET_FILE2 = 0x4010
JIRITSU_FILE_DELETE2 = 0x4012
LIBJIT_TARGET = "/tmp/jiritsu/libJit.so"


class JiritsuStatus(RuntimeError):
    def __init__(self, code: int, status: int):
        self.code = code
        self.status = status
        super().__init__(f"Jiritsu command {code:#06x} failed with status {status:#010x}")


def _utc_now() -> str:
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def _default_bundle_dir() -> Path:
    here = Path(__file__).resolve().parent
    if (here / "MLV2.TAR").is_file() and (here / "libJit.so").is_file():
        return here
    repo_pack = here.parents[1] / "mods" / "ilce_7m3"
    if (repo_pack / "MLV2.TAR").is_file() and (repo_pack / "libJit.so").is_file():
        return repo_pack
    return here.parents[1] / "artifacts" / "tests" / "a7m3-senser-ramkit-test"


def _default_pmca_dir() -> Path | None:
    here = Path(__file__).resolve().parent
    for base in (here, here.parent, here.parents[1]):
        cand = base / "research" / "zve10"
        if (cand / "pmca").is_dir():
            return cand
        if (base / "pmca").is_dir():
            return base
    return None


def verify_bundle(bundle_dir: Path) -> dict[str, dict[str, object]]:
    """Verify MLV2.TAR and libJit.so exist and match pinned (or manifest) digests."""
    expected = dict(PINNED_FILES)
    manifest_path = bundle_dir / "manifest.json"
    if manifest_path.is_file():
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for name in ("MLV2.TAR", "libJit.so"):
            if name in manifest.get("files", {}):
                entry = manifest["files"][name]
                exp_bytes, exp_sha = expected[name]
                if entry["bytes"] != exp_bytes or entry["sha256"] != exp_sha:
                    raise ValueError(
                        f"manifest.json mismatch for {name}: "
                        f"expected ({exp_bytes}, {exp_sha}), got ({entry['bytes']}, {entry['sha256']})"
                    )
    results: dict[str, dict[str, object]] = {}
    for name, (exp_bytes, exp_sha) in expected.items():
        path = bundle_dir / name
        if not path.is_file():
            raise FileNotFoundError(f"Missing required bundle file: {path}")
        data = path.read_bytes()
        sha = hashlib.sha256(data).hexdigest()
        if len(data) != exp_bytes or sha != exp_sha:
            raise ValueError(
                f"{name} digest mismatch: expected ({exp_bytes} B, {exp_sha}), "
                f"got ({len(data)} B, {sha})"
            )
        results[name] = {"path": str(path), "bytes": len(data), "sha256": sha}
    return results


def load_usb_stack(pmca_dir: Path | None):
    """Import pyusb/libusb and Sony-PMCA-RE lazily."""
    if pmca_dir is not None and str(pmca_dir) not in sys.path:
        sys.path.insert(0, str(pmca_dir))
    import libusb_package  # noqa: PLC0415
    import usb.backend.libusb1 as libusb1  # noqa: PLC0415
    import usb.core  # noqa: PLC0415
    import usb.util  # noqa: PLC0415
    from pmca.usb.driver.generic import GenericUsbDriver  # noqa: PLC0415
    from pmca.usb.driver.generic.libusb import UsbBackend  # noqa: PLC0415
    from pmca.usb.sony import SonySenserAuthDevice, SonySenserDevice  # noqa: PLC0415

    backend = libusb1.get_backend(find_library=libusb_package.find_library)
    return {
        "usb_core": usb.core,
        "usb_util": usb.util,
        "backend": backend,
        "GenericUsbDriver": GenericUsbDriver,
        "UsbBackend": UsbBackend,
        "SonySenserAuthDevice": SonySenserAuthDevice,
        "SonySenserDevice": SonySenserDevice,
    }


def scan_sony_pids(stack) -> dict[int, object]:
    devices = stack["usb_core"].find(find_all=True, idVendor=SONY_VID, backend=stack["backend"])
    return {d.idProduct: d for d in devices}


def validate_camera_pids(pids: dict[int, object]) -> int:
    """Ensure only ILCE-7M3 Mass Storage (0C02) or service mode (0336) is selected."""
    if PID_SERVICE in pids:
        return PID_SERVICE
    if PID_MASS_STORAGE in pids:
        return PID_MASS_STORAGE
    if PID_AUTO in pids:
        raise RuntimeError(
            "Camera is in USB Auto mode (054C:0C01). "
            "Set Setup -> USB Connection -> Mass Storage and reconnect."
        )
    if pids:
        found = ", ".join(f"054C:{p:04X}" for p in sorted(pids))
        raise RuntimeError(f"Unsupported Sony camera PID {found} (expected ILCE-7M3 054C:0C02).")
    raise RuntimeError("No Sony camera (054C:0C02) detected over USB.")


def jiritsu_cmd(senser_dev, code: int, body: bytes, events: list[dict]) -> bytes:
    if code not in (JIRITSU_MOUNT, JIRITSU_SET_FILE_PATH, JIRITSU_SET_FILE2, JIRITSU_FILE_DELETE2):
        raise ValueError(f"Disallowed Jiritsu command {code:#06x}")
    pkt = struct.pack("<HH", JIRITSU_CATEGORY, code) + body
    res, data = senser_dev.sendSenserPacket(0x40, pkt)
    data = bytes(data)
    if res != 0 or len(data) < 4:
        raise RuntimeError(f"Senser envelope error for {code:#06x}: res={res!r} len={len(data)}")
    status = struct.unpack_from("<I", data)[0]
    events.append({"t": _utc_now(), "code": f"{code:#06x}", "req_bytes": len(body), "status": f"{status:#010x}"})
    if status != 0:
        raise JiritsuStatus(code, status)
    return data[4:]


def _claim_interface0(stack, device, events: list[dict]) -> None:
    try:
        device.set_configuration()
    except Exception as exc:  # noqa: BLE001 - recorded, non-fatal if already configured
        events.append({"t": _utc_now(), "event": f"set_configuration: {exc!r}"})
    # macOS/Linux: the OS mass-storage driver owns interface 0 until it is detached.
    try:
        if device.is_kernel_driver_active(0):
            device.detach_kernel_driver(0)
            events.append({"t": _utc_now(), "event": "kernel_driver_detached"})
    except (NotImplementedError, AttributeError):
        pass
    except Exception as exc:  # noqa: BLE001 - recorded; claim_interface reports the real failure
        events.append({"t": _utc_now(), "event": f"detach_kernel_driver: {exc!r}"})
    stack["usb_util"].claim_interface(device, 0)


def execute_ram_launch(stack, libjit_bytes: bytes, events: list[dict], *, poll_sleep: float = 0.5) -> None:
    """Run the E0811 Jiritsu SET_FILE2 sequence with guaranteed cleanup."""
    pids = scan_sony_pids(stack)
    pid = validate_camera_pids(pids)
    events.append({"t": _utc_now(), "event": "usb_detected", "pids": [f"{p:04X}" for p in sorted(pids)]})

    if pid == PID_MASS_STORAGE:
        ms_dev = pids[PID_MASS_STORAGE]
        _claim_interface0(stack, ms_dev, events)
        ms_auth = stack["SonySenserAuthDevice"](stack["GenericUsbDriver"](stack["UsbBackend"](ms_dev)))
        ms_auth.start()
        ms_auth.authenticate()
        ms_auth.stop()
        stack["usb_util"].dispose_resources(ms_dev)
        events.append({"t": _utc_now(), "event": "entry_auth_ok"})
        for _ in range(60):
            time.sleep(poll_sleep)
            if PID_SERVICE in scan_sony_pids(stack):
                break
        else:
            raise RuntimeError("Camera did not re-enumerate as service mode 054C:0336.")
        if poll_sleep > 0:
            time.sleep(min(2.0, poll_sleep * 4))

    svc_pids = scan_sony_pids(stack)
    if PID_SERVICE not in svc_pids:
        raise RuntimeError("054C:0336 service device not found.")
    svc_dev = svc_pids[PID_SERVICE]
    _claim_interface0(stack, svc_dev, events)
    svc_auth = stack["SonySenserAuthDevice"](stack["GenericUsbDriver"](stack["UsbBackend"](svc_dev)))
    svc_auth.start()
    svc_auth.authenticate()
    events.append({"t": _utc_now(), "event": "service_auth_ok"})
    senser = stack["SonySenserDevice"](svc_auth.driver)

    mounted = False
    uploaded = False
    try:
        jiritsu_cmd(senser, JIRITSU_MOUNT, b"\x00\x00", events)
        mounted = True
        path_payload = b"\x00" + LIBJIT_TARGET.encode("ascii") + b"\x00"
        jiritsu_cmd(senser, JIRITSU_SET_FILE_PATH, path_payload, events)
        uploaded = True
        jiritsu_cmd(senser, JIRITSU_SET_FILE2, b"\x00\xff\x00" + libjit_bytes, events)
        events.append({"t": _utc_now(), "event": "libjit_set_file2_ok"})
    finally:
        if uploaded:
            try:
                jiritsu_cmd(senser, JIRITSU_SET_FILE_PATH, b"\x00" + LIBJIT_TARGET.encode("ascii") + b"\x00", events)
                jiritsu_cmd(senser, JIRITSU_FILE_DELETE2, b"\x00", events)
                events.append({"t": _utc_now(), "event": "libjit_deleted"})
            except Exception as exc:  # noqa: BLE001
                events.append({"t": _utc_now(), "event": f"cleanup_delete_error: {exc!r}"})
        if mounted:
            try:
                jiritsu_cmd(senser, JIRITSU_MOUNT, b"\x00\x01", events)
                events.append({"t": _utc_now(), "event": "unmounted"})
            except Exception as exc:  # noqa: BLE001
                events.append({"t": _utc_now(), "event": f"cleanup_umount_error: {exc!r}"})
        try:
            svc_auth.stop()
            events.append({"t": _utc_now(), "event": "service_stop_ok"})
        finally:
            stack["usb_util"].dispose_resources(svc_dev)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--bundle-dir", type=Path, default=_default_bundle_dir())
    parser.add_argument("--pmca-dir", type=Path, default=_default_pmca_dir())
    parser.add_argument("--check", action="store_true", help="Verify hashes and USB readiness only (default)")
    parser.add_argument("--run", action="store_true", help="Execute the RAM-only test on a connected ILCE-7M3")
    parser.add_argument("--yes", action="store_true", help="Skip interactive confirmation for --run")
    args = parser.parse_args(argv)

    try:
        verified = verify_bundle(args.bundle_dir)
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL bundle verification: {exc}", file=sys.stderr)
        return 1

    print("Bundle OK:")
    for name, info in verified.items():
        print(f"  {name}: {info['bytes']} B  sha256={info['sha256']}")

    try:
        stack = load_usb_stack(args.pmca_dir)
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL USB/PMCA stack unavailable: {exc}", file=sys.stderr)
        print("Install pyusb + libusb-package (or run with repo research/zve10 on PYTHONPATH).", file=sys.stderr)
        return 1

    pids = scan_sony_pids(stack)
    print("USB 054C devices:", [f"054C:{p:04X}" for p in sorted(pids)] or "none")

    if not args.run:
        try:
            pid = validate_camera_pids(pids)
            print(f"PREFLIGHT READY: detected 054C:{pid:04X}")
        except RuntimeError as exc:
            print(f"PREFLIGHT NOTE: {exc}")
        return 0

    if not args.yes:
        reply = input("Type YES to run RAM-only test on ILCE-7M3 FW 4.04: ").strip()
        if reply != "YES":
            print("Aborted by user.")
            return 2

    events: list[dict] = []
    libjit_bytes = Path(verified["libJit.so"]["path"]).read_bytes()
    exit_code = 0
    try:
        execute_ram_launch(stack, libjit_bytes, events)
        print("SUCCESS: libJit.so launched, deleted, and camera exited service mode.")
        print("Check MENU -> tab 7 (Mods). Pull battery anytime to return 100% to stock.")
    except Exception as exc:  # noqa: BLE001
        print(f"ERROR: {exc}", file=sys.stderr)
        exit_code = 1
    finally:
        log_path = args.bundle_dir / "a7m3_ram_test_log.json"
        log_path.write_text(
            json.dumps({"bundle": verified, "events": events, "exit_code": exit_code}, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"Receipt log: {log_path}")
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
