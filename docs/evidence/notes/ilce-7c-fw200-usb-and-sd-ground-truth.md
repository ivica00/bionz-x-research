# ILCE-7C (FW 2.00) USB Descriptors and Ground-Truth SD Card Snapshot

Date: 2026-12-05
Target: Stock Sony ILCE-7C, Firmware `2.00` (host-observed on Windows 11)

## 1. USB Descriptors by Mode

Common USB attributes:
- `VID`: `0x054C`
- `bcdDevice`: `0x0200` (`REV_0200`)
- Serial: `D010204E9039`
- `BusReportedDeviceDesc`: `ILCE-7C`

| Mode | Menu Location (FW 2.00) | Observed `VID:PID` | Expected (`ilce_7c.py`) | Host-Reported Details |
|---|---|---|---|---|
| MTP (`mtp`) | `Setup -> USB Connection -> MTP` | `054C:0D28` | `054C:0D2A` | WPD (`ILCE-7C`), `USB\MS_COMP_MTP`, `Class_08&SubClass_06&Prot_50` |
| Mass Storage (`mass_storage`) | `Setup -> USB Connection -> Mass Storage` | `054C:0D29` | `054C:0D29` | 2 `Sony DSC` rev `1.00` LUNs: SD card (`FAT32`) + `PMHOME` (`FAT`, ~2.0 MB) |
| PC Remote (`pc_remote`) | `Network -> PC Remote Function -> PC Remote: On` (`USB`) | `054C:0D2B` | `054C:0D2B` | `Sony Remote Control Camera`, `Class_06&SubClass_01&Prot_01` |
| USB Streaming (`usb_streaming`) | `Camera Settings 2 -> USB Streaming` (Movie dial) | `054C:0DE6` | `054C:0DE6` | Composite: `MI_00` (`USB Video Device`, UVC `Class_0e&SubClass_03&Prot_00`) + `MI_02` (`USB Audio Device`, UAC `Class_01&SubClass_02&Prot_00`) |

### Notes
- On this FW 2.00 body, `MTP` consistently enumerated as `054C:0D28` rather than `054C:0D2A` (Issue #60).
- `Setup -> USB Connection` only lists `Auto`, `Mass Storage`, and `MTP`; `PC Remote` is configured under `Network -> PC Remote Function`, and `USB Streaming` is under `Camera Settings 2` in Movie mode.

## 2. Ground-Truth SD Card Snapshot

Procedure: In-camera `Menu -> Setup -> Format` on a 16 GB SDHC card (`FAT32`, 15,515,779,072 B), followed by 1 RAW+JPEG still capture and 1 short XAVC S clip (50p).

### Directory Tree & Sizes
- `PRIVATE/SONY/SONYCARD.IND` (`0 B`, `ReadOnly, Hidden`)
- `PRIVATE/M4ROOT/STATUS.BIN` (`7 B`: `01 01 00 00 00 00 00`)
- `PRIVATE/M4ROOT/MEDIAPRO.XML` (`785 B`)
- `PRIVATE/M4ROOT/CLIP/C0001.MP4` (`41,949,508 B`, `ftypXAVC`, brands `XAVC`/`mp42`/`iso2`)
- `PRIVATE/M4ROOT/CLIP/C0001M01.XML` (`1,931 B`)
- `PRIVATE/M4ROOT/THMBNL/C0001T01.JPG` (`169,909 B`, Exif JPEG)
- `PRIVATE/M4ROOT/SUB/` (empty)
- `PRIVATE/M4ROOT/GENERAL/` (empty)
- `AVF_INFO/` (`ReadOnly, Hidden` directory):
  - `AVIN0001.INT` (`2,457,600 B`, `0xFF`-filled header)
  - `AVIN0001.BNP` (`33,554,432 B`, header `00 00 40 00 00 00 01 0c ...`)
  - `AVIN0001.INP` (`33,554,432 B`, matching header `00 00 40 00 00 00 01 0c ...`)
  - `PRV00001.BIN` (`4,536,512 B`, header `01 00 00 00 04 c6 5d 1e ...`)
- `DCIM/100MSDCF/DSC00001.JPG` (`3,064,731 B`, Exif JPEG)
- `DCIM/100MSDCF/DSC00001.ARW` (`11,088,896 B`, TIFF/ARW)

### `PRIVATE/M4ROOT/MEDIAPRO.XML`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<MediaProfile xmlns="http://xmlns.sony.net/pro/metadata/mediaprofile" createdAt="2020-01-17T00:35:55-05:00" version="2.10">
	<Properties>
		<System systemId="78F505FFFE4222AD" systemKind="ILCE-7C" masterVersion="XAVC-M4@1.10.00"/>
		<Attached mediaId="12519705658805C722AD78F505FFFE42" mediaKind="AffordableMemoryCard" mediaName=""/>
	</Properties>
	<Contents>
		<Material uri="./CLIP/C0001.MP4" type="MP4" videoType="AVC_1920_1080_HP@L42" audioType="LPCM16" fps="50p" dur="240" ch="2" aspectRatio="16:9" offset="0" umid="060A2B340101010501010D4313000000260C5E06658805D978F505FFFE4222AD">
			<RelevantInfo uri="./CLIP/C0001M01.XML" type="XML"/>
			<RelevantInfo uri="./THMBNL/C0001T01.JPG" type="JPG"/>
		</Material>
	</Contents>
</MediaProfile>
```

### `PRIVATE/M4ROOT/CLIP/C0001M01.XML`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<NonRealTimeMeta xmlns="urn:schemas-professionalDisc:nonRealTimeMeta:ver.2.20" xmlns:lib="urn:schemas-professionalDisc:lib:ver.2.00" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" lastUpdate="2020-01-17T00:35:49-05:00">
	<TargetMaterial umidRef="060A2B340101010501010D4313000000260C5E06658805D978F505FFFE4222AD"/>
	<Duration value="240"/>
	<LtcChangeTable tcFps="25" halfStep="true">
		<LtcChange frameCount="0" value="00000000" status="increment"/>
		<LtcChange frameCount="239" value="19040080" status="end"/>
	</LtcChangeTable>
	<CreationDate value="2020-01-17T00:35:49-05:00"/>
	<VideoFormat>
		<VideoRecPort port="DIRECT"/>
		<VideoFrame videoCodec="AVC_1920_1080_HP@L42" captureFps="50p" formatFps="50p"/>
		<VideoLayout pixel="1920" numOfVerticalLine="1080" aspectRatio="16:9"/>
	</VideoFormat>
	<AudioFormat numOfChannel="2">
		<AudioRecPort port="DIRECT" audioCodec="LPCM16" trackDst="CH1"/>
		<AudioRecPort port="DIRECT" audioCodec="LPCM16" trackDst="CH2"/>
	</AudioFormat>
	<Device manufacturer="Sony" modelName="ILCE-7C" serialNo="4294967295"/>
	<RecordingMode type="normal" cacheRec="false"/>
	<AcquisitionRecord>
		<Group name="CameraUnitMetadataSet">
			<Item name="CaptureGammaEquation" value="rec709-xvycc"/>
			<Item name="CaptureColorPrimaries" value="rec709"/>
			<Item name="CodingEquations" value="rec709"/>
		</Group>
		<ChangeTable name="ImagerControlInformation">
			<Event status="start" frameCount="0"/>
		</ChangeTable>
		<ChangeTable name="LensControlInformation">
			<Event status="start" frameCount="0"/>
		</ChangeTable>
		<ChangeTable name="DistortionCorrection">
			<Event status="start" frameCount="0"/>
		</ChangeTable>
		<ChangeTable name="Gyroscope">
			<Event status="start" frameCount="0"/>
		</ChangeTable>
		<ChangeTable name="Accelerometor">
			<Event status="start" frameCount="0"/>
		</ChangeTable>
	</AcquisitionRecord>
</NonRealTimeMeta>
```

## 3. Senser Read-Only ABI Pull & `/etc/ld.so.preload` Observation

- `pmca` MSC detection on this body reported `ILCE-7C (code=0032852226, FW=2.00)` (note `0032852226` vs `0032852231` in Issue #60).
- Senser read-only pull (`054C:0D29` -> `054C:0336`) verified exact SHA-256 matches against `ilce_7c` in `src/a6400/targets/usb_debugger_compat.py`:
  - `/usr/kmod/usb_extcmd.ko`: `14,808 B`, SHA-256 `db7383e9ad731cc23d5334dffdd4756e53dbb6aa9e32039dc503f2e2d8a246ef` (normalized SHA-256 `9d7c97bdb8015cde3882d39379a18ebb2b0678ba5b517e50e620a5f54019d0d8`)
  - `/usr/lib/libusbcmd.so`: `15,948 B`, SHA-256 `9fbf3339792e40caa73faa63d6b2dfa962ca4c47853320b49ff589595283ba71`
  - `/etc/ld.so.preload` was initially absent (`Senser file control error 130`).
- Deploying `/setting/a6400_usb_debugd.elf` + `/setting/usb_debug_launcher.so` + `/etc/ld.so.preload` succeeded with read-back verification, and `/etc/ld.so.preload` persisted across cold battery-pull reboots, **but `usb_debug_launcher.so` did not execute** (neither `/setting/a6400_usb_debug_launcher.log` nor `/tmp/a6400_usb_debug_launcher.lock` was created, and `camera_debugger.py info` returned `Sense 0x5 0x20 0x0`).
- All three deployed files were cleanly deleted via Senser and verified absent (`error 130`), restoring the camera to stock.
