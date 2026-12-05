# E9558 — viewUnified2 V2B: ACT_HLG and MovieRecView bodies decompiled

Date: 2026-12-04. Offline static analysis of the packaged ILCE-6400 2.00 updater.
No camera, USB or network access; no firmware code was executed. This record raises,
in shard V2B (`docs/viewunified2-map/shards/V2B_movie_rec_hlg_audio.json`) only:

- tag `ACT_HLG` `LOCATED -> DECOMPILED`;
- tag `MovieRecView` `LOCATED -> DECOMPILED`.

It keeps `movie-rec-169-layout-abi` at `LOCATED` and records why a bounded
read-to-last-instruction promotion is not yet possible (see "Layout ABI boundary").

## Inputs and tools

| Input | SHA-256 |
| --- | --- |
| `lib/viewUnified2.so` | `1e2867b6bff2d4fd4d3b93bacf8c7da0b9a86f266b4ba1763230e33badb6e7f2` |

The image hash is from `artifacts/tests/sl1a/01_xrefs.log:2`. In the executable
load segment, virtual addresses equal file offsets.

Analysis used Capstone 5.0.7 through `venv/bin/python` (the system interpreter
has no Capstone), the repository ELF cross-reference scanner
(`tools.research.elf_tag_xrefs`), the `.ARM.exidx` row reader
(`tools.research.elf_abi_tables.ElfImage.exidx_rows`), and the repository
disassembler (`tools.research.bl_disasm`). Receipts are under
`artifacts/tests/sl1a/` (git-ignored) and are cited as `file:line` for every
number below (D-010).

| Receipt | Content |
| --- | --- |
| `01_xrefs.log` | image SHA-256 |
| `02_xrefs_venv.log` | tag ledger (17 and 2 verified references) |
| `03_exidx_rows.log` | `.ARM.exidx` row map for every body |
| `05_hlg_annotated.log` | annotated `ACT_HLG` bodies with call/symbol notes |
| `06_consts_strings.log` | `ACT_HLG` pool constants and format strings |
| `07_hlg_literals.log` | resolved `ACT_HLG` PC-relative literals |
| `08_movierec_annotated.log` | annotated `MovieRecView` bodies |
| `09_hlg_accessor.log` | `FeatureManager` byte accessor at `0x19DDA0` |
| `10_ref_counts.log` | references per consuming body |
| `11_abi_rows.log` | exidx containment for the layout constructors/factory |
| `12_movierec_strings.log` | resolved `m_mode` format string |

## ACT_HLG

The tag has 17 verified references in V2B (`02_xrefs_venv.log:8`,
`10_ref_counts.log:1`). They are distributed over four bodies:

| Body | Row bytes | Verified refs | Terminating instruction |
| --- | ---: | ---: | --- |
| `0x50CC8C` | 584 (`03_exidx_rows.log:2`) | 11 (`10_ref_counts.log:2`) | `0x50CE50 pop {r4,r5,r6,r7,pc}` (`05_hlg_annotated.log:202`) |
| `0x50CED4` row, block `0x50CEEC` | 148 (`05_hlg_annotated.log:265`) | 1 (`10_ref_counts.log:3`) | `0x50CEEA pop {r4,r5,r7,pc}` (`05_hlg_annotated.log:274`); block ends `0x50CF4C b.w 0x50CC8C` (`05_hlg_annotated.log:316`) |
| `0x50CF68` | 84 (`03_exidx_rows.log:4`) | 1 (`10_ref_counts.log:4`) | `0x50CFAE pop {r4,r7,pc}` (`05_hlg_annotated.log:362`) |
| `0x50CFBC` | 416 (`03_exidx_rows.log:5`) | 4 (`10_ref_counts.log:5`) | `0x50D0DE pop {r4,r5,r6,r7,pc}` (`05_hlg_annotated.log:503`) |

Correction to E9377: `0x50CEEC` is **not** a `.ARM.exidx` row start. The row
starts at `0x50CED4` and `0x50CEEC` is a branch target inside it
(`03_exidx_rows.log:3`). The row's first body (`0x50CED4..0x50CEEA`) and the
target block (`0x50CEEC..0x50CF4C`) are both read to a terminating instruction:
the block ends with a backward tail-branch to `0x50CC8C`.

### Body `0x50CC8C`: gate, gamma compare, icon, display state

- Calls the inline accessor at `0x19DDA0` (`05_hlg_annotated.log:20`). That
  accessor is one of four byte getters in row `0x19DD68`; the third reads
  `ldrb r0, [r3, #0x131]` and returns (`09_hlg_accessor.log:35`,
  `09_hlg_accessor.log:36`). So this body gates on `FeatureManager+0x131`.
- Proceeds only when that byte equals `4`
  (`0x50CCB2 cmp r0,#4`, `05_hlg_annotated.log:21`); the not-taken path jumps
  to the cleanup/epilogue at `0x50CE1A` (`05_hlg_annotated.log:180`).
- Builds two `ParamList` objects with the `ParamList(unsigned)` constructor
  (`0x153C28` at `0x50CCD0` and `0x50CCD8`,
  `05_hlg_annotated.log:33`, `05_hlg_annotated.log:36`).
- Queries the feature/parameter helper at `0x4014D4` twice
  (`05_hlg_annotated.log:44`, `05_hlg_annotated.log:91`) and reads two
  `ParamList` fields through the thin wrappers at `0x158154` and `0x1582C8`
  (`05_hlg_annotated.log:59`, `05_hlg_annotated.log:106`).
- Compares a word against `0xE` (`0x50CDCE cmp r3,#0xe`,
  `05_hlg_annotated.log:147`) and formats the
  `pRDD18Meta->GAMMA=%d` diagnostic (`0x7D1389`,
  `07_hlg_literals.log:21`).
- Calls the `GEN_Icon` image helper at `0x575C40`
  (`05_hlg_annotated.log:196`) and then
  `LayoutableWidgetBase::setDispState(bool)` (`0x1530B4`,
  `05_hlg_annotated.log:199`) before returning
  (`05_hlg_annotated.log:202`).

### Body `0x50CED4` / block `0x50CEEC`: child-widget wiring

The short body returns at `0x50CEEA`. The `0x50CEEC` block is the larger path:
it logs at `0x7D135D` (`02_xrefs_venv.log:132`), attaches a child widget with
`ux::wgtsys::Widget::setParent` (`0x1549A8`, `05_hlg_annotated.log:294`),
calls `LayoutableWidgetBase::attachEventId` (`0x151A64`,
`05_hlg_annotated.log:304`) and
`LayoutableWidgetBase::AttachInfoEvent` (`0x153138`,
`05_hlg_annotated.log:312`), then tail-branches back to `0x50CC8C`
(`05_hlg_annotated.log:316`).

### Body `0x50CF68`: dial-rec-view bit test

- Reads the singleton (`CmnViewBigModelUtil::getInstance`, `0x15327C`,
  `05_hlg_annotated.log:335`) and calls
  `getRecViewFromDial(false)` (`0x151728`, `05_hlg_annotated.log:338`).
- Rejects indices above `0x14` (`0x50CF78 cmp r0,#0x14`,
  `05_hlg_annotated.log:339`), shifts `1 << index`, and tests the mask
  `0x00180080` (`07_hlg_literals.log:39`, `05_hlg_annotated.log:344`), i.e.
  bits 7, 19 and 20.
- Returns 1 when a bit is set and 0 otherwise
  (`05_hlg_annotated.log:345`, `05_hlg_annotated.log:357`,
  `05_hlg_annotated.log:359`).

### Body `0x50CFBC`: backup-backed gamma selection

- Calls `0x50CF68` first (`05_hlg_annotated.log:393`).
- Reads a 16-bit backup value either through
  `BackupManager::Bkup_Read_Setting_Attr` (`0x14F318`,
  `05_hlg_annotated.log:398`, parameter id `0x01070EE2`,
  `07_hlg_literals.log:46`) or through
  `BackupManager::Bkup_Read` (`0x150784`, `05_hlg_annotated.log:402`,
  parameter id `0x0107031C`, `07_hlg_literals.log:47`).
- Loads that halfword as gamma (`0x50D01E ldrsb`, `05_hlg_annotated.log:416`),
  subtracts 1 and bounds the TBB to indices 1..10
  (`05_hlg_annotated.log:418`, `05_hlg_annotated.log:419`,
  `05_hlg_annotated.log:421`).
- The TBB byte table at `0x50D02C` is
  `05 25 08 0b 0e 11 14 17 1a 1d` (`06_consts_strings.log:4`); the targets load
  parameter-id pairs such as `0x01070E96/0x01070299` and
  `0x0107117B/0x0107029F` (`07_hlg_literals.log:50`,
  `07_hlg_literals.log:51`, `07_hlg_literals.log:60`,
  `07_hlg_literals.log:61`).
- Reads the selected stored gamma byte (`05_hlg_annotated.log:475`) and returns
  true only when it lies in 13..16: subtract `0xD`, `cmp #3`, `bhi` to the false
  path (`05_hlg_annotated.log:485`, `05_hlg_annotated.log:486`,
  `05_hlg_annotated.log:487`, `05_hlg_annotated.log:488`).

## MovieRecView

The tag has 2 verified references (`02_xrefs_venv.log:201`,
`10_ref_counts.log:6`), one in each of two bodies.

### `0x50FCE4`: mode/frame dispatch

- Row size 152 B (`03_exidx_rows.log:6`). Guards on `[this+0x3E0] != 0`
  (`08_movierec_annotated.log:8`) and on `[this+0x1D8] <= 0xB`
  (`08_movierec_annotated.log:11`).
- TBB on `[this+0x1D8]` (`08_movierec_annotated.log:14`) selects a `(mode,
  frame)` pair passed to `0x50FC80`: e.g. mode 1 -> frame 6
  (`08_movierec_annotated.log:23`, `08_movierec_annotated.log:24`), mode 3 ->
  `0x13` (`08_movierec_annotated.log:28`, `08_movierec_annotated.log:29`),
  mode 4 -> `0xF` (`08_movierec_annotated.log:31`,
  `08_movierec_annotated.log:37`), mode 11 -> `0x15`
  (`08_movierec_annotated.log:58`, `08_movierec_annotated.log:59`).
- The diagnostic target emits the `[MovieRecView]` format (`0x7D1650`,
  `08_movierec_annotated.log:48`, `12_movierec_strings.log:6`) at line `0x85`
  (`08_movierec_annotated.log:45`) before returning mode 7/frame `0x15`
  (`08_movierec_annotated.log:51`, `08_movierec_annotated.log:59`).
- Tail-calls `0x50FC80` (`08_movierec_annotated.log:63`) or returns directly
  (`08_movierec_annotated.log:66`).

### `0x510F34`: per-mode update

- Row size 160 B (`03_exidx_rows.log:7`). Bails when `[this+0x1D8] == 0xC`
  (`08_movierec_annotated.log:386`) or `[this+0x1DC] == 6`
  (`08_movierec_annotated.log:389`) or `[this+0x3E0] == 0`
  (`08_movierec_annotated.log:391`).
- Calls `0x2F576C` and stores its result at `[this+0x3E4]`
  (`08_movierec_annotated.log:394`, `08_movierec_annotated.log:395`).
- TBB on `[this+0x1D8]` (`08_movierec_annotated.log:401`) into update counts
  `6`, `0x13`, `0x10`, `0xF`, `8`, `7`, `0x15`
  (`08_movierec_annotated.log:409`, `:412`, `:415`, `:418`, `:422`, `:435`,
  `:438`), one branch emitting the `m_mode=%d` format at `0x7D1681`
  (`08_movierec_annotated.log:47`, `12_movierec_strings.log:3`) at line
  `0x17C` (`08_movierec_annotated.log:37`).
- Calls `0x510E18` (`08_movierec_annotated.log:439`), clears `[this+0x1E0]`
  (`08_movierec_annotated.log:441`), and returns
  (`08_movierec_annotated.log:444`).

### Supporting bodies (read in full)

- `0x50FD7C` (274 B, `03_exidx_rows.log:10`): geometry/vector helper reaching
  `ux::core::Vector2::Vector2(float,float)` and returning at
  `08_movierec_annotated.log:166`.
- `0x50FE8E` (264 B, `03_exidx_rows.log:9`): calls
  `CmnViewFeatureManager::isPanelAspect16_9()` through the PLT stub `0x1527EC`
  at `08_movierec_annotated.log:196` and `08_movierec_annotated.log:229`,
  passes the result to `0x50FD7C` (`08_movierec_annotated.log:265`), and returns
  at `08_movierec_annotated.log:268`.
- `0x510E18` (284 B, `03_exidx_rows.log:8`): loops over movie-format entries,
  calls `0x50FE8E` at `08_movierec_annotated.log:322`, and returns at
  `08_movierec_annotated.log:371`.
- `0x5116BC` (108 B, `03_exidx_rows.log:11`): calls `0x510F34` at
  `08_movierec_annotated.log:488` and returns at
  `08_movierec_annotated.log:493`.

## Layout ABI boundary (kept `LOCATED`)

The eight constructor entries, the factory cases and the wrapper are real
function entries, but they are not bounded by their own `.ARM.exidx` rows
(`11_abi_rows.log`):

| Region | Address | Exidx containment |
| --- | --- | --- |
| 8 layout constructors | `0x3AA244`, `0x3AA28C`, `0x3A8A5C`, `0x3A8C9C`, `0x3A8C78`, `0x3AA220`, `0x3AA004`, `0x3A8CE4` | all inside row `0x3A7D24` (10,656 B) |
| factory cases | `0x3ABF24`, `0x3AC06E`, `0x3AC084`, `0x3AC0B0`, `0x3ACBEC`, `0x3ACD18`, `0x3ACD2C`, `0x3ACD54` | all inside row `0x3AA6DC` (10,396 B) |
| wrapper | `0x3ACF78` | row `0x3ACF78` (20 B) |

The wrapper is a 20 B row and could be read to its end, but the eight
constructors share one 10,656 B row and the factory dispatch shares one
10,396 B row. Reading those bodies to a last instruction requires either
symbolic entry bounds or a flow reconstruction beyond a bounded linear
disassembly, so this record leaves `movie-rec-169-layout-abi` at `LOCATED`
with this boundary stated rather than promoting it on a partial read.

## Confirmed / not claimed

Confirmed by reading: the four `ACT_HLG` consuming bodies (gate, gamma compare,
icon/display-state calls, mask test, backup gamma selection) and the six
`MovieRecView` bodies (mode/frame dispatch, per-mode update counts,
`isPanelAspect16_9` positioning) to a terminating instruction, plus all tag
reference counts and exidx row boundaries cited above.

Not claimed: runtime values (which `FeatureManager+0x131` byte or backup gamma
arrives at run time, which layout ID the camera requests per panel setting),
any link between the layout factory and `isPanelAspect16_9`, and any state above
`DECOMPILED`. The layout ABI stays `LOCATED` for the reason above. No firmware
bytes were executed.

## Reproduce

Set `image` to the file in the input table. Run from the repository root with
`venv/bin/python` (Capstone 5.0.7).

```sh
shasum -a 256 "$image"
venv/bin/python -m tools.research.elf_tag_xrefs --image "$image" \
  --map-dir docs/viewunified2-map --ledger /tmp/v2b.jsonl --evidence E9558
venv/bin/python - <<'PY'
import json
for line in open("/tmp/v2b.jsonl"):
    d = json.loads(line)
    if d.get("domain") == "V2B" and d.get("tag") in ("ACT_HLG", "MovieRecView"):
        print(d["tag"], d["code_ref_count"])
PY
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x50cc8c 0x248
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x50ced4 0x94
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x50cf68 0x54
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x50cfbc 0x1a0
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x510f34 0xa0
venv/bin/python -m tools.research.bl_disasm --file "$image" --base 0 dis 0x50fce4 0x98
```

The cross-reference counts are 17 for `ACT_HLG` and 2 for `MovieRecView`
(`02_xrefs_venv.log:8`, `02_xrefs_venv.log:201`). The annotated receipts in
`artifacts/tests/sl1a/` were produced by the helper scripts `annotate.py`,
`literals.py` and the exidx/containment snippets cited above.

## Ledger

2 items promoted in `docs/viewunified2-map/shards/V2B_movie_rec_hlg_audio.json`
with this record's E-id (the two tags). `movie-rec-169-layout-abi` stays
`LOCATED`; the V2B `functions` block and all denominators are unchanged. V2B
domain maturity moves 0.60 % -> 1.15 %.
