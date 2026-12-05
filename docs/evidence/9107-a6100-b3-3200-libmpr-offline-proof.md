# E9107 — ILCE-6100 1.00: a libmpr write set for 4K recording at 3200x2160 (B3), proven offline in Unicorn, with its residual risks

- **Date:** 2026-12-05
- **Scope:** Offline only. Original ILCE-6100 1.00 `libmpr.so` bytes executed in Unicorn, plus static
  disassembly. Nothing in this record was run on a camera; the B3 build has not been recorded with.
  Labels: **Proven** = asserted by a re-runnable script on original bytes; **Inferred** = read from the
  disassembly, not executed; **Unknown**; **Runtime-only** = needs the camera.

## 1. Inputs and tools

| Input | Size (B) | SHA-256 | Source |
| --- | --- | --- | --- |
| ILCE-6100 1.00 `libmpr.so` | — | `2a6ed00d3b0413025aeb0f96943b0a4411131057f62cb27b14f8f1fb6c0fee5e` | same library as E9106; not committed |
| ILCE-6100 1.00 stock clip `C0006.MP4` (4K 24p XAVC S) | 50,336,448 | `22d1bbd876fea6835397cbb5de92aaaa0a260dbb4fb657e3190cb1a77b26f9ed` | owner's camera; not committed. Only its SPS and avcC/avc1 field values are used, hard-coded in `s3_b3_uni.py` |

Tools: Python 3.15.0, Unicorn 2.1.4, Capstone 5.0.7, pyelftools 0.33. Addresses are `libmpr.so` file
offsets (= VA in the library).

Commands (repository root; `A6100_LIBMPR` names your own copy of the library, which must match the pin):

```powershell
$env:A6100_LIBMPR = "<path to ILCE-6100 1.00 libmpr.so>"
python -m research.a6100_b3.n8_uni            # GetAspectRatio grid, close and repair paths
python -m research.a6100_b3.s3_b3_uni         # whole record chain, 100 inputs (imports n8_uni; ~1 min)
python -m research.a6100_b3.cls_agent_proof   # three classification predicates
```

All three exit 0 and assert every verdict they print. Two runs give identical output; the outputs are
kept in [`research/a6100_b3/receipts/`](../../research/a6100_b3/receipts/). Without the library the
scripts stop with a message naming the expected hash.

## 2. Goal

With the mod ON, libmpr should see 3200 everywhere on the 4K record path, so every libmpr check sees
one consistent size. B3 = the earlier B2 write set (owner's local work, not in this repository), plus
8 new libmpr write sites (10 bytes), minus B2 writes with no reader on the record path.

| # | site | stock | B3 | effect |
| --- | --- | --- | --- | --- |
| N1 | `0x96AC34` u16 | `00 0F` (3840) | `80 0C` (3200) | id-map row 0: 3200x2160 kind 0 → id 13 |
| N2 | `0x96AC40` u16 | `00 0F` | `80 0C` | id-map row 1: 3200x2160 kind 1 → id 14 |
| N3 | `0x7CA1D8` (imm8 of `cmp.w r2,#0xF00` at `0x7CA1D6`) | `70` | `48` | `CreateNewMovieResource` 4K branch takes 3200 |
| N4 | `0x7CB362` (at `0x7CB360`) | `70` | `48` | `AddVideoSampleDes` sample-entry branch |
| N5 | `0x7CB508` (at `0x7CB506`) | `70` | `48` | `AddVideoSampleDes` avcC level (XAVC brand) |
| N6 | `0x7CB5F0` (at `0x7CB5EE`) | `70` | `48` | `AddVideoSampleDes` avcC profile/level (MSNV brand) |
| N7 | `0x7CCA1A` (at `0x7CCA18`) | `70` | `48` | `MakeVideoSampleDesInfo` (HEVC entry; patched for consistency) |
| N8b | `0x7BF392` (`b 0x7bf3aa` after `cmp.w r4,#0xF00` at `0x7BF38E`, `GetAspectRatio`) | `0A` | `0B` | `b 0x7bf3ac`: every h=2160 width writes aspectRatio 1 (16:9), 3840 and 3200 alike |

N3–N7 change only the immediate: Capstone decodes the result as `cmp.w rN, #0xc80` (same register and
encoding). With the mod ON a stored 3840 takes the "other width" path; with the mod ON, 4K means 3200.

B2 writes dropped from B3: `0x7C7FD0` (aspect classifier `0x7C7E84`, playback only, always returns 0) and
`0xA2F114..54` (`GetStreamProperty` decoder table; playback, Inferred; owner decision). B2 writes kept:
`0x7C9868` (`SetRecAttribute` whitelist), `0x8EBC28` (pool of `0x8EBB30`, on the close path, **required**:
a 3200 profile on the stock pool gives `0xB0810001`), and `0x870266`, `0xA59E78`, `0xA5A0C4`, whose
readers were found but not asserted (§5, R23).

## 3. Results (Proven)

### 3.1 GetAspectRatio and N8b (`n8_uni.py`)

- Without a fix, the profile word `+8` (aspectRatio) of a 3200 clip is never written. `CloseRecFile`
  hands it to `0x8EBF40`, which accepts only 0 and 1, so closing would depend on leftover stack bytes:
  zero stack passes, a `0xA5` stack gives `0xB0810001`.
- Grid of 513 widths × 10 heights: N8b differs from stock only at h=2160 widths that stock left unwritten.
- Real chain `SetRecAttribute` → `GetRecAttribute` → `CreateNewMovieResource` (with its real copy helpers
  `0x7BF2AA`/`0x7BF2F0`) → If `0x7D4E50`, 100 inputs, stack pre-filled `0x00` and `0xA5`: 72 inputs reach
  close; the 3200 profile equals stock 3840's byte for byte except the width (`+4`); aspect 1;
  `0x8EBB30` gives stock results.
- Rejected alternative N8 (`0x7BF390` 70→48): fixes 3200, but a stock 3840 clip then leaves the aspect
  unwritten on the repair path while the mod is ON.
- Repair path run for real (If `0x7D4FB0` → `GetProfileInfoForRepair` `0x7C23EC` → profile builder →
  `GetAspectRatio`; the MP4 parser `0x7DAEE8` is stood in by handing back what the record side wrote):
  with N8b a stock 4K clip's repair profile is byte-identical to stock, and a 3200 clip gets aspect 1.

### 3.2 Whole record chain (`s3_b3_uni.py`)

One Unicorn object, 100 inputs (record mode `0x30..0x33`, `0x38` × brand XAVC/MSNV × TV system 0–9).
Chain: `SetRecAttribute` → `GetRecAttribute` → id map `0x271128` → `CreateNewMovieResource` → If
`0x7D45CC` → `AddAVCSeqParamSet` `0x7CB8BC` → `GetSpsExtAreaInfo` `0x7CB188` → `AddVideoSampleDes`
`0x7CB288` (with the arguments its caller builds) → `MakeVideoSampleDesInfo` → `AddVideoSample` `0x7CC040`
(first sample, up to the libmp4 writer `0x7DBADC`) → `If::GetProfileInfoForRec` → checker `0x8EBF40`.
Stock gets the clip's SPS; B3 gets the same SPS with only the width field changed to 3200 (one byte).

- Stock+3840 and B3+3200 run the same instructions in every emulated range. The only difference is that
  N8b skips `0x7BF3AA`. All return codes are equal.
- The 0x3000-byte object, the `MakeVideoSampleDesInfo` output, the profile and the structs handed to the
  box writers `0x7DB744` (sample entry) and `0x7DB934` (avcC) differ only in u16 fields that read 3840 on
  stock and 3200 on B3 (object `+0x64`, `+0xDA`, `+0x2308`, `+0x2354`). Arguments to stubbed callees
  differ only 3840 → 3200, plus the SPS width in macroblocks (240 → 200) in 3 calls to 2 log helpers.
- avcC handed to `0x7DB934` on XAVC: equals CNMR's own header and matches the real clip in every field
  except level (version 1, profile 100, compat 0, lengthSize 4, chroma 1, 8-bit; level 51 on 28 inputs
  as in the clip, 52 on 8, the same on stock and B3). Sample entry handed to `0x7DB744`: width, height
  and both dpi fields match the clip's `avc1` (3840 x 2160, 72).
- `GetSpsExtAreaInfo` reads no SPS byte past 4, all before the width field.
- Every N-site is asserted executed: N1–N4 and N7 on all 100 inputs; N5 on the 50 XAVC; N6 on 30 of 50
  MSNV; N8b on the 72 close-path inputs.
- Per-site ablation (stock byte back, rest B3): N1/N2 id → miss; N3 `CreateNewMovieResource`
  `0xB0810001`; N4 `AddVideoSampleDes` `0xB0810001`; N5 avcC level 51 → 52 on 40 inputs (no change on
  10: 8 are already 52, 2 fail CNMR); N6 avcC profile/level 100/50 → 77/40; N7 `0xB0100006`; N8b aspect
  = stack bytes → `0x8EBF40` error on the `0xA5` stack. A site that did not run changes nothing.
- Dropped B2 addresses are never read.

Harness checks: every exit from the emulated code must be a direct `bl`/`b` to the stubbed address, and
no exit may go through a register jump. An earlier version used a whole-memory read hook, which made
Unicorn 2.1.4 apply a stub's return late (the stub ran two real instructions first); read hooks are now
limited to the watched ranges.

### 3.3 Classification predicates (`cls_agent_proof.py`)

- `0x564554` returns 1 only for 3840x2160 (still playback).
- `0x1FEF9C` classifies 3200x2160 as class 4 and makes no calls. The "AspectRatio Not Found" log sits in
  its callers (`0x1B9198` and others), gated by `[r6+0x30]` (Inferred).
- `0x27DA0C` (table `0x968934`) remaps only 3840x2160 with aspect 2; 3200 keeps the aspect it came with
  (tested inputs: 3840/3200 × aspect 0–2).

## 4. Inferred (static only)

- In mp4FileLib (`0x7B0000–0x7E0000`) the stored width `[reg,#0x64]` is read by five functions: the
  three patched writers, `mp4FileLib_Play::GetMovieTimeInfo` (playback, no compare) and a debug dump.
- All 60 hits of the 3840 constant in libmpr were classified; besides N3–N7, `0x7C96AC` and `0x7BF38E`
  none is on a record path reached by direct calls. Examples: debug-console tables, DVD, RAW still,
  PlaybackManager, MXF, `GetMultiViewType` `0x27D894` (a 3200 clip is grouped as non-4K),
  `GetHorizontalResolution` `0x8F1F2E` (MEDIAPRO records 3840x2160 from the codec type).
- The real repair caller `0x91D93C` clears its 0x250-byte buffer before the repair call, so a 3200 clip
  repaired with the mod OFF gets aspect 0, which `0x8EBF40` accepts (not emulated).

## 5. Not proven offline (residual risks)

| # | risk | why not provable |
| --- | --- | --- |
| R1 | encoder hardware rejects 3200 (`sapl_mov_stop` timeout) | hardware |
| R2 | `apl_mov_get_table` PROC SIZE key (E0753 §10) | produced at run time |
| R3 | the request libmpr sends to av-cam really is 3200 | crosses a process boundary at run time |
| R4 | `CompareResolution` `0x8F068E` and the "file is 3840x2160" flag `0x91E96C` on REC | virtual calls, no static caller |
| R7 | a 3200 clip is labelled 16:9 (picture is about 1.48:1) | readers of the clip record, PC players |
| R8 | repair of a 3200 clip with the mod OFF; `AddClipInfo` `0x8EDD94` may compare w/h with stock tables | virtual chain not traced |
| R9 | `CloseRecFile` not run end to end (chain and `0x8EBF40` composed) | function size, stubs |
| R12 | remaining-time code `0x8CA990` may run during MP4 REC (its "MovRecRemain < 20[sec]" inhibit could stop REC) | run-time state |
| R13 | vtable calls covered only where the receiver class was identified | no run-time types offline |
| R14 | widths computed at run time (1920*2, macroblock counts) not searched | not a constant |
| R15 | every callee outside the emulated ranges is stubbed (returns 0, no side effects; list in the receipt) | emulation scope |
| R16 | box writers `0x7DB744`/`0x7DB934` and `AddAVCSeqParamSetSub` `0x7CB774` not run: inputs proven, written bytes Inferred | libmp4 writer size |
| R17 | "never read" covers emulated code and the memcpy stub, not a stubbed callee handed a pointer | stubs |
| R18 | 28 of 100 inputs fail CNMR on stock too; their later path depends on leftover stack bytes | stack contents |
| R19 | checker `0x8EBC30` reads a struct at `this+0x3A0..0x3C4` (M4MainRec `0x9191F4`, only when `this+0x320` and `this+0x39A` are set); the harness fed it the main profile, so its `0xB0810001` there proves nothing. Who fills the struct is Unknown (guess: proxy/sub-stream) | vtable call, writer not found |
| R21 | first sample: `AddVideoSample` reaches the libmp4 writer with placeholder sample arguments; it reads no width (Inferred), so stock = B3 is expected there; encoder output and file write are run-time | hardware |
| R23 | B2 writes kept without an asserted reader and compared key: `0x870266`, `0xA59E78`, `0xA5A0C4` (and av-cam rows from the owner's B1/B2 work, not in this repository) | readers copy; consumers Unknown; B1/B2 ran with them on the camera |
| R24 | repair proof stands in the MP4 parser `0x7DAEE8`; `0x7C600C`/`0x7C5C68` stubbed | parser not emulated |
| R25 | the encoder's real 3200 SPS differs from stock 4K only in the size fields, and the camera hands `AddAVCSeqParamSet` the SPS in the same form (with its NAL header byte); the AVSD run starts at If `0x7D45CC`, so spsId 0 and the SPS length are set by the harness | SPS made by hardware |
| R26 | all inputs use attribute rate 2, codec 3, progressive 1, field `+0x14` = 1; all 20 inputs with record mode `0x38` fail CNMR on stock too. Which record mode and attribute values the camera uses for 4K is Unknown | attribute built by the camera |

Other limits: `cls_agent_proof.py` uses the older emulator without the strict exit check and covers
hand-picked inputs; the clip values are hard-coded (checked by hand against the file).

## 6. Next boundary

A camera test of B3 is not done and needs the owner's explicit go-ahead. Pass criteria written before
the test: a file exists; its SPS reports 3200x2160; it plays on a PC; per-frame checks are clean.
Settings: Proxy REC OFF (R19), no on-camera playback while the mod is ON (dropped `0xA2F114..54`), never
record on the 3240 canvas (E9106 C9109), read aspect and metadata from the MP4 header on the PC (R7), and
do not rely on repairing a 3200 clip with the mod OFF (R8). Note the remaining-time display before and
during REC (R12).
