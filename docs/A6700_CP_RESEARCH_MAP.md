# ILCE-6700 CP static census map (`cpapp-b.bin`)

![ILCE-6700 CP static census progress](images/cpmap-status.svg)

Static mass census of the CP firmware, written to predict where the `sony-a6700-cp` co-sim
will hit unmodelled hardware next. Pattern of [DFEOUT_RESEARCH_MAP.md](DFEOUT_RESEARCH_MAP.md);
shards, schema, method and verification: [docs/a6700-cp/cp-map/](a6700-cp/cp-map/README.md);
evidence record: [E9510](evidence/9510-a6700-cp-static-mmio-intno-task-census.md).
Nothing here was run: no QEMU, no camera, no USB. Labels: **[O]** observed in disassembly,
**[I]** inferred, **[U]** unknown.

## For development agents (live; updated at the end of every round)

- **Round:** 5 partial ([E9526](evidence/9526-a6700-cp-static-census-round-5-partial-haiku-register-function-level-icdt-cp-side-gate-list-and-resume-list.md)); round 4 complete ([E9525](evidence/9525-a6700-cp-static-census-round-4-haiku-page-families-adf-p0-overrides-and-verified-failure-patterns.md)); all workers and verifiers are Haiku 5.5 (owner rule 2026-12-03). Overall maturity **40.9 %** (`python -m tools.research.cpmap_dashboard --check`). ADF readiness (E9519/E9550/E9551): INTID `0xFB` is the MTG RECV sync channel; 13 declared P0 items in [p0-overrides.json](a6700-cp/cp-map/p0-overrides.json) and the `items` section of sim-priority.json; chain in [adf-readiness-chain.md](a6700-cp/cp-map/contracts/adf-readiness-chain.md).
- **Query:** `python -m tools.research.cpmap_query <cp-address | page:0xF42A0000 | intid:0xA0 | task:0xE5 | fn:0x00BC7524 | domain id>`. Every answer prints the item **state** (`LOCATED` = tool-found lead, `DECODED` = code read, `CONTRACT`, `RESIDUE`), the **verifier mark** (`PASS` / `FAIL` / `unverified`) and a `reach [I static]` line. Shards: [docs/a6700-cp/cp-map/shards/](a6700-cp/cp-map/shards/); method: [cp-map/README.md](a6700-cp/cp-map/README.md).
- **Simulator priority:** [sim-priority.json](a6700-cp/cp-map/sim-priority.json) classes every page P0 (unmodelled/partial and reached early, or polled, or an IRQ source without a model), P1 (unmodelled/partial, reached via tasks/ISRs), P2 (opt-in/mapped with an unmodelled poll), P3. Counts (round 4): P0 15, P1 103, P2 4, P3 53, plus 13 declared P0 items (INTID/task/function). P0 pages: `0xF1247000`, `0xF1250000` (also reached early: boot list 1 depth 2), `0xF1388000`, `0xF13A8000`, `0xF3490000`, `0xF3590000`, `0xF35A0000`, `0xF35A1000`, `0xF42A0000`, `0xF5412000`. Contracts for them: `docs/a6700-cp/cp-map/contracts/` (round 3). Ranking by static reach: [reach-ranking.md](a6700-cp/cp-map/reach-ranking.md).
- **Quality caveats:** (1) `DECODED` + `unverified` is a worker reading nobody checked; rely on `PASS`. Round-1/2 verifier precision on random samples was 88-100 % per worker. A `FAIL` item is back at `LOCATED` and its note says what is wrong. (2) About 2,400 functions and 900 registers are `DECODED` by the deterministic classifier `cpmap_fieldscan` (verified 66/67 functions, 42/42 registers by an independent re-execution): that is **mechanics only** (address, width, direction, mask, shift, constants), not field meaning. (3) Sites are static candidates, never runtime observations. (4) Static reach is weak: only 6 of 163 pages are reached from boot lists 1/2 or the phase task, because 99 % of indirect calls (C++ virtual calls) are unresolved; "not reached statically" is not "unreachable". (5) Denominators miss computed-base pages (about 33) and some code outside Ghidra functions (the round-3 coverage audit is checking). Round 4: page-level CONTRACT claims by Haiku workers failed verification (13 of 13 AIF pages); rely on PASS marks and the escalation list in E9525; register-level Haiku work verified 90-100 %.
- **Verified co-sim next stops ([O], verifier PASS):**
  1. SCU `+0x100..+0x110` bit 24 waits without timeout (fns `0x00B58944`, `0x00B58A40`, `0x00B58AA4`, `0x00B58B88`, `0x00B58BE8`) **already pass** in the co-sim: `cp_is_scu_pll` returns bit 24 once bit 27 is set. The real SCU hazard is the command block `+0xF48..0xF58` (fn `0x00BEF642`): unbounded poll of `+0xF58` bit 8 and, when arg 1, `+0xF48 & 0x101 == 1`; `+0xF48` sits in a CLR-alias group and always reads 0 (contract: [f1388000-scu.md](a6700-cp/cp-map/contracts/f1388000-scu.md)).
  2. `0xF35A1000` `+0x284` bit-31 wait (fn `0x0079A0C8`, polls only if bit 31 is set on entry; page unmapped, image name `G9_PRC`). INTID `0x6C..0x72` ack stubs on `0xF3590104..0604` read and write back, then tail-call RAM pointers `0x0170B2CC..E4` installed at boot by `0x008552E8`.
  3. `0xF48081E0` store-1-then-spin-while-1 (fn `0x00A46F5A`, no timeout).
  4. PCIDMA init `0x00561320` writes eight DMAC registers and RMWs PHY `0xF11E0274` (E9239 section 2.4 says they are never accessed; check `cp-dmac-model`).
  5. `0xF13A8000` bounded poll `0xF13A8100/0x108` in ARM fn `0x010A0228` (returns 2 on timeout; exits on nibble 0xF or 8); JPEG enable-table dump `0x00496718` reads unmapped `0xF300B000+`; GPIO dump `0x00626AE4` reads the unmapped gpioint block `0xF1030000`.
  6. VPH: status core `0xF42A00A0` (read, `0xB9FFE0`), `+0xA4`/`+0xA8` (written, `0xB9FFEA`/`0xB9FFF4`); ISR `0x00BC7524` (INTID `0xA0`) maps status bits 4..7 to event flag `0x48` via `0x00BCC5D8` and writes the status back to `+0xA4`. The sync ISRs `0xBC72AA`/`0xBC7370` (INTIDs `0xC6`/`0xC5`) do **not** read or clear `+0x38` (E9510 item 5 is refuted): they RMW a RAM halfword and `0xB9FDFE` is the only code that writes `+0x38`.
  7. ADC (`0xF1040000 + ch*0x1000`, INTIDs 452/453, dispatch table `0x019CC650`); GPE init/handlers match E9502/E9503. cp-pipe `+0x400/+0x404/+0x408` "count polls" are bounded self-tests, not hardware waits. Interrupt handlers `0x52E2xx..0x52F0xx` end in `set_flg(0x47, bit)` and wake the flag-`0x47` dispatcher task `0xAF`.
- Rule for briefs: tell every co-sim/device-model agent to consult this page, `sim-priority.json` and `cpmap_query` first and to cite shard + verifier mark. Owner rule: as few emulator runs as possible; mine existing run data and this map first.

## Progress

| Metric | Weight | Denominator | Maturity | States (round 5, partial) |
| --- | ---: | ---: | ---: | --- |
| Research contracts | 20 % | 22 | 28.9 % | CONTRACT 2, DECODED 1, LOCATED 15, UNMAPPED 4 |
| Target device pages | 15 % | 175 | 43.3 % | CONTRACT 3, CONTRACT (needs-runtime) 7, DECODED 74, LOCATED 91 |
| Register addresses | 30 % | 3,151 | 46.8 % | DECODED 1,935, LOCATED 1,202, RESIDUE 14 |
| Accessor functions | 15 % | 4,099 | 53.2 % | DECODED 3,293, LOCATED 801, RESIDUE 5 |
| INTIDs | 10 % | 194 | 42.7 % | DECODED 98, LOCATED 96 |
| RTOS tasks | 10 % | 280 | 27.5 % | DECODED 20, LOCATED 260 |

History: Phase A 27.02 % -> round 1 29.05 % -> round 2 38.63 % -> round 3 38.56 % (denominators grew) -> round 4 40.87 % -> round 5 (partial) 40.90 % -> local-model batch 1 (E9556) 40.92 % -> batch 2 (E9557) 40.95 % -> batch 3 (E9558) 40.99 % -> batch 4 (E9559) 41.06 % -> batch 5 (E9560) 41.10 % -> batch 6 (E9561) 41.15 % -> batch 7 (E9562) 41.19 % -> batch 8 (E9563) 41.20 % -> batch 9 (E9564) 41.24 % -> batch 10 (E9565) 41.31 % (tasks lost 43 unresolvable DECODED; of which about 2,400 functions and 900 registers are classifier mechanics). Sections 1-5 below are the Phase-0 text ([E9510](evidence/9510-a6700-cp-static-mmio-intno-task-census.md), noisy MMIO leads); its denominators and ranked list are **superseded** by this page's top sections, [E9520](evidence/9520-a6700-cp-static-census-tooling-ghidra-extents-sweep-table-indirect-pages-and-fixed-denominators.md), [E9521](evidence/9521-a6700-cp-static-census-round-1-scu-bit24-spins-f48081e0-spin-e9239-contradiction-isp-base-table.md) and E9522.

| Item | Value |
| --- | --- |
| Input | `artifacts/a6700-boot/cp-fw/cpapp-b.bin`, SHA-256 `61b7fe5c...3559`, CP VA = file offset + `0x108000` |
| Swarm | 9 Haiku 5.5 workers (7 MMIO range shards, INTNO, tasks), 1 Sonnet 5.5 verifier (seed 5510) |
| Quality | INTNO and task shards 100 % on the sample; MMIO shards 0-88 % (below). Treat the raw MMIO counts as leads |
| Evidence | [E9510](evidence/9510-a6700-cp-static-mmio-intno-task-census.md) (Phase 0), [E9520](evidence/9520-a6700-cp-static-census-tooling-ghidra-extents-sweep-table-indirect-pages-and-fixed-denominators.md) (tooling), E9521-E9526 (rounds 1-5), [E9556](evidence/9556-a6700-cp-static-census-local-model-batch-1-pipe-bit17-16-setter-functions-unicorn-verified.md) (local-model batch 1), [E9557](evidence/9557-a6700-cp-static-census-local-model-batch-2-pipe-bit17-16-setters-remainder-tightened-verifier.md) (batch 2), [E9558](evidence/9558-a6700-cp-static-census-local-model-batch-3-pipe-bit31-setter-functions-unicorn-verified.md) (batch 3), [E9559](evidence/9559-a6700-cp-static-census-local-model-batch-4-pipe-single-field-setter-functions-unicorn-verified.md) (batch 4), [E9560](evidence/9560-a6700-cp-static-census-local-model-batch-5-stor-accessor-part-1-unicorn-verified.md) (batch 5), [E9561](evidence/9561-a6700-cp-static-census-local-model-batch-6-stor-accessor-part-2-unicorn-verified.md) (batch 6), [E9562](evidence/9562-a6700-cp-static-census-local-model-batch-7-vph-accessor-unicorn-verified.md) (batch 7), [E9563](evidence/9563-a6700-cp-static-census-local-model-batch-8-aif-and-scu-accessor-unicorn-verified.md) (batch 8), [E9564](evidence/9564-a6700-cp-static-census-local-model-batch-9-struct-field-and-mixed-accessor-unicorn-verified.md) (batch 9), [E9565](evidence/9565-a6700-cp-static-census-local-model-batch-10-read-only-field-accessor-unicorn-verified.md) (batch 10) |
| Generated data | `artifacts/analysis/cpmap/` (`cpmap.sqlite`, `ghidra_functions.jsonl`, `access-sites.jsonl`, `cpmap_index_report.json`; git-ignored, regenerated) |
| Tracked shards | [`docs/a6700-cp/cp-map/`](a6700-cp/cp-map/README.md) (13 domain shards, `denominators.json`, `cpmap_progress.{json,md}`) |


### Resume here (round 5 was closed early; state 2026-12-03)

Denominators 3,151 registers (incl. 80 declared via `declared-items.json`) / 4,099 functions; 40.90 %; `cpmap_dashboard --check`, cpmap tests (138) and `knowledge_map build/check` green. P0 declared items: 19 (6 CP-side Icdt items added). Round-5 workers and verifiers: E9526.

1. **Escalation list (page level, one Sonnet child at a time, P1 first):** pages `0xf3830000`, `0xf3850000` (a Sonnet child was cancelled unstarted; brief reusable from E9526 section 1 and `artifacts/analysis/cpmap/briefs/r5_common.md`), then `0xf3822000`, `0xf3832000`, `0xf3922000`, `0xf3932000` (P3), register `0xf3411304`. Known: `0xf3932204` gate is overwritten by `mov.w r0,#0x10000` at `0x25E1B2` (verifier FAIL of the old note).
2. **Census gaps:** page `0xf3a50000` (9 registers, `workers/r5/declare-unknown-pages.json`) needs a page declaration; `F300C434..F300C46C` slots, `F4331420..143C`, `F41010fc..F46010fc`, `f1280404` not in denominators.
3. **Round-5 leftovers for Haiku:** the 41 LOCATED trampoline tasks (`task:0x4b..0x73`) plus the 43 re-demoted `0x7d..0xaa` need the writers of the RAM objects behind `0xB27816`/`0xBFE4C2` (separate trace) or the probe; `0x0069A880` second exinf dispatcher; ISP bases `0x0051cb1c`, `0x0051c308`, `0x0051c7c8`, `0x00519bf4`, `0x00519cc8`, `0x0050aa10`; RES `0xf1246000`, f1248000 loop registers, `0x0038ea70`, `0x0038efac`; `0xf5410814/004/af0/aa8`; the 107 LOCATED `f4808000` registers; AIF blocks after `0x25D3D2` and `F3820600+`; 8 callers of `0x00afe89a`; `0x002708c0` and `0x00ba7a42` bodies; VPH `f54c1200/1280` (E9480/E9481) not covered.
4. **FAIL items back at LOCATED (retry):** `0x007942a8`, `0xf5410214`, `0x005897fc`, `0x00afe89a`, `0xf300c304`, `0xf811e700`, `0xf67800c4`, `0xf678000c`, `0xf3932204`; r5 DECODED items beyond the verifier samples are still `unverified` (rerun verifiers on the remainder).
5. **Needs-runtime probes:** one bundled, un-run gate list `artifacts/a6700-boot/gates/cpmap_r5_probe_gates.txt` (task struct `0x016EF8A4`/table `0x01A73B20`, ADF chain, `0x38E6CE`, `0x58737E`, `0xBB749E`, `0xA46F64` f4808000 spin, ISP reads, VPH state word, dumper gates, Icdt bells, mailbox tasks); `regs=` placeholders must be refined before the run.
6. **Local-model batches (E9556):** PIPE LOCATED functions with resolved bases, 15-50 per branch, worker gated against static truth, verifier = Unicorn trace; batch 1 done (15 setters `0xF5410100..198` bits[17:16]); batch 2 done (22 more bits[17:16] setters, E9557); `0xb7c8e8` and `0xb7e186` stay LOCATED. Batch 3 done (33 bit-31 setters, E9558). Batch 4 done (48 single-field setters, E9559). Batch 5 done (35 STOR accessor part 1, E9560). Batch 6 done (35 STOR accessor part 2, E9561). Batch 7 done (35 VPH accessor, E9562). Batch 8 done (11 AIF and SCU accessor, E9563). Batch 9 done (30 struct-field and mixed accessors, E9564). Batch 10 done (55 read-only field accessors, E9565). Next: PIPE full-register writers (about 470); predicates and variable-shift readers stay LOCATED.
7. **Later rounds:** the 22 contracts (4 UNMAPPED), RESIDUE decisions (`0xF0000000`, INTID `0x1B2`), computed-base pages (about 33), 258 audit misses, then final report at 100 % or a documented residual.

## Reproduce and check

The same pattern as the other mass-research maps ([AVCAM](AVCAM_RESEARCH_MAP.md), [DFEOUT](DFEOUT_RESEARCH_MAP.md),
`libmpr`/`libObj`/`viewUnified2`): the tracked shards are the editable truth, the generated database is rebuilt
from the pinned image, and every check is read-only. Full command list, worker file format and recall audit:
[cp-map/README.md](a6700-cp/cp-map/README.md).

```powershell
# rebuild index + shards from the pinned image (about 5 minutes; keeps states, evidence and verifier marks by key)
.\venv\Scripts\python.exe -m tools.research.cpmap_indexer build artifacts\a6700-boot\cp-fw\cpapp-b.bin `
    --out artifacts\analysis\cpmap --map-out docs\a6700-cp\cp-map

# read-only shard validation (fails closed on drift) and SVG check
.\venv\Scripts\python.exe -m tools.research.cpmap_dashboard --check --out docs/a6700-cp/cp-map
.\venv\Scripts\python.exe -m tools.research.render_cpmap_status --check
.\venv\Scripts\python.exe -m tools.research.render_cpmap_status --write      # after a shard change
.\venv\Scripts\python.exe -m unittest tests.test_cpmap_status_svg -q
```

## Maturity ladder, promotion and retraction rules

Same weighted ladder as the other maps (`UNMAPPED` 0, `LOCATED` 0.25, 0.60, 1.0), with CP-specific names:

| This map | Ladder of the other maps | Difference |
| --- | --- | --- |
| `UNMAPPED` | `UNMAPPED` | none |
| `LOCATED` (tool-found lead) | `LOCATED` | none |
| `DECODED` (code read, E-id or `disasm:`/`ghidra:` beyond the tool) | `DECOMPILED` | same weight 0.60 |
| `CONTRACT` (register-level behaviour written; 0.80 with `needs-runtime`) | `SPEC_READY` | **static only**: no original-code replay exists for the CP image, so `CONTRACT` is an inference [I] until a runtime probe or co-sim observation confirms it. It is never labelled `SPEC_READY` or `verified` |
| `RESIDUE` (not a research target, with reason and evidence) | none (the other maps keep unclassified items in a `9R`/`O9R` residue shard instead) | weight 1.00; needs a valid `reason` (`not-device-access`, `misdecode`, `dead-code`) and evidence |

- **Who may promote:** workers promote through `cpmap_indexer merge` / `promote` only, with evidence; the dashboard
  fails closed on an item above `UNMAPPED` without evidence, `DECODED`/`CONTRACT` with only `tool:` evidence, count
  drift against `denominators.json`, duplicate or missing keys, changed weights or another image identity.
  The verifier mark (`PASS`/`FAIL`/`unverified`) is set only by `merge --verifier` (an independent re-read, sampled);
  rely on `PASS`, never on `DECODED` + `unverified`.
- **Never promote** an item from a QEMU model, a co-sim stop or a gdb-perturbed run alone; a claim that execution
  stops at a point needs one observer-free run (`tools.research.a6700_run`, E9211).
- **Retraction:** a `FAIL` item returns to `LOCATED` (demotions need `--allow-demote`) and its note says what is wrong;
  the refuted claim stays in its evidence record, marked superseded by the newer record, and the knowledge map
  (`docs/map/sources/qemu-a6700.toml`) carries it as refuted or open. Never act on a claim the map marks retracted.
- **Percentage:** `overall = 0.20 Q + 0.15 PAGE + 0.30 REG + 0.15 FUNC + 0.10 INTID + 0.10 TASK`, each metric the
  state-weighted share of its fixed denominator (`docs/a6700-cp/cp-map/denominators.json`, version 4). A denominator
  grows only through a recorded audit round (`audit.rounds[]`), never silently.
- **No proprietary data:** shards hold addresses, counts, states, evidence ids and short keywords only; no firmware
  bytes, no string text and no disassembly listings. English only.

## Status image

`docs/images/cpmap-status.svg` is rendered by `render_cpmap_status` from the shards and checked with `--check`
(`tests/test_cpmap_status_svg.py` fails when it is stale). The other maps publish theirs through
`.github/workflows/update-*-discord-status.yml` to the `status-assets` branch; this map has no such workflow
yet, so the SVG is committed here. Regenerate it with `--write` in the same change as any shard edit.

## 1. Denominators

| Area | Leads | Worker-confirmed | Movw/movt-supported, not failed | Model (confirmed pages) |
| --- | ---: | ---: | ---: | --- |
| MMIO pages `0xF0000000..0xFFFFFFFF` | 3,270 | 921 | **128** | unmapped 863, opt-in 37, mapped 21 (of the 128: unmapped 88, opt-in 25, mapped 15) |
| INTIDs (table `0x00E8B658`, 195 slots, stride `0x1C`) | 195 | 194 (193 with handler) | verified 19/19 sample | raised by an opt-in model: 34; none: 160 |
| RTOS tasks (table `0x00E9049C`, stride `0x28`; superseded: the record base is `0x00E8E0D4`, see E9520) | 280 | 280 | verified 25/25 sample | boot list 1: 7, boot list 2: 71, none: 53, unknown: 149 |

The raw MMIO lead scan decodes data and misaligned code as Thumb, so 78 pages are failed by
the verifier or its flags and most single-reference pages are noise (M6 `F6..F8` 0 of 25
sampled, M7 `F9..FF` 0 of 8, M1 `F0..F1` 3 of 22, M2 `F2..F3` 3 of 23; M3 `F4` low 7 of 8,
M4 `F4` high 6 of 8, M5 `F5` 4 of 8). A page counts as strong only if its constant is built
by a movw/movt pair in the image and the verifier did not fail it. Pages reached through tables
or arguments (GPE `0xF5500000` via `0x01A6A398`, JPEG `0xF55A0000` via `0x00522234`) are real
but not constant-visible; they come from the evidence records.

## 2. Per-window summary (strong pages, CP model status)

| Window | Strong pages | What is there | Model |
| --- | ---: | --- | --- |
| `F0..F1` (`M1`) | 22 | SCU `0xF1388000` (polls bit 24 of `+0x100/+0x104/+0x10C`, wait-set [O sampled]), ADC `0xF1040000/1000` (35 functions on ADC1), timers `0xF1042000`, GIC, DMA330, OSPI; unmapped `0xF1246000..0xF1248000`, `0xF138A000`, `0xF13A8000` | mapped: GIC, timers, SCU, DMA330, GPIO; the rest `cp.unmapped` |
| `F2..F3` (`M2`) | 41 | AIF/AIC ports, CamTdl, IIF/SGC (E9228-E9277); unmapped `0xF35A1000` (wait-clear bit 31 at `+0x284`, fn `0x0079A0C8` [O]), `0xF3591000` (26 functions, APB RAM, E9308), `0xF3000000/10000/35A0000` | AIF/TDL/CamTdl/JPEG opt-in; `F2xxxxxx` has no model |
| `F4` low (`M3`) | 34 | **VPH `0xF42A0000` (227 functions, 740 lead refs)** and sub-pages `0xF42A6000` (207), `0xF42AE000` (151), `0xF42A7000` (103); per-ISP indexed block `0xF4009000` (33, stride `0x100000` [I]); `0xF4331000` | unmapped (only `0xF40A0000` opt-in via `cp-camtdl-ports`) |
| `F4` high (`M4`) | 11 | HS block `0xF4800000..0xF480FFFF` (storage), unidentified `0xF48A0000..0xF48AC000` block (init `0xB46A82` touches `F48A3000/4000/A000/B000`) | `cp-hs` storage mapped; `F48A....` unmapped |
| `F5` (`M5`) | 15 | GPE `0xF5500000/10000` (E9495/E9502/E9503), VFXMIX `0xF5540000+n*0x10000`, JPEG `0xF55A0000+n*0x10000` (E9470), cp-pipe `0xF5410000/11000` (polls pass), unmapped `0xF5412000` (64 functions) | GPE/JPEG/ZPD opt-in; clock/reset and cp-pipe mapped; VFXMIX unmapped |
| `F6..F8` (`M6`) | 2 | PCIe DMAC `0xF6780000` (config pointer `0x011A742C`, ISR `0x560D10`, E9239), loader PCIe0 `0xF6400000` | `cp-dmac-model` opt-in |
| `F9..FF` (`M7`) | 3 | `FE000000..FE8FFFFF` loader/mailbox RAM windows, `FFFF0000/8000/F000` (mask-like) | `cp.loader0/1` opt-in |

## 3. Pages the co-sim CP is most likely to stop on next (ranked)

Ranking rule: **model status unmapped** (fail-closed at first touch) or a mapped-storage poll
that cannot complete; then verified access in real code; then polling loop; then function
fan-out; then evidence of an early or required path. **Reachability from the early init or boot
lists was not computed by any worker** (`reach` is `unknown` everywhere), so this is a prior,
not a measured order. Unverified entries stay [I].

| # | Page / event | Why (evidence) | Label |
| ---: | --- | --- | --- |
| 1 | **VPH `0xF42A0000`** (first touch; frame IRQ core `+0xA0/+0xA4/+0xA8`, INTIDs `0xA0`, `0xC5`, `0xC6`) | 227 functions; ISRs `0x00BC7524` (0xA0) and `0x00BC72AA`/`0x00BC7370` (0xC6/0xC5) touch it; the VPH task `0xB1` (`0x0054F828`) waits on flag `0x48` set by that IRQ; all three INTIDs have no modelled source. The `+0x38` status/clear used by the NTSCV/PALV ISRs is **not** in E9481 [B shard, verified table fields] | O/I |
| 2 | `0xF35A1000` `+0x284` wait-clear bit 31 | fn `0x0079A0C8`, `ldr; cmp #0; blt` after `orr` bit 30 [O, verifier PASS]; page fully unmapped, stops at first touch | O |
| 3 | `0xF5412000` (cp-pipe upper page) | 64 functions on the unmapped page next to mapped `0xF5410000/11000`, whose count-polls at `+0x400/+0x404/+0x408` pass verification [I] | I |
| 4 | VPH sub-pages `0xF42A6000`, `0xF42AE000`, `0xF42A7000`, `0xF42A5000`, `0xF42A1000` | 207/151/103 accessor functions; same unit as #1, hit right after the first touch [I] | I |
| 5 | `0xF4808000` `+0x1E0` poll (mapped storage page) | fn `0x00A46BD0`: writes 1 then spins while the bit reads 1; the model keeps the written value so the loop never ends (`cp-hs` plain storage) [I; poll not in the verifier sample] | I |
| 6 | `0xF48A2000/3000/4000/A000/B000` (unidentified block) | init routine `0x00B46A82` writes four unmapped pages; the poll loops listed there failed verification (plain loads), the pages exist | O/I |
| 7 | `0xF4009000` per-ISP indexed block (`+idx*0x100000`) | 33 functions, `cmp #7` index check in fn `0xB5BDCC` [M3] | I |
| 8 | `0xF3591000` (APB RAM) | 26 functions, E9308 records it as written by `idt_face` setup | I |
| 9 | `0xF1248000`, `0xF1246000`, `0xF1247000`, `0xF138A000` | unmapped, verified access through pointer table `0x00DC7900[0]` for `F1248000`; its listed poll loop failed verification | O/I |
| 10 | ADC `0xF1040000/F1041000` IRQs (INTIDs 452/453) and SCU wait-set bit 24 at `0xF1388100/104/10C` | ADC handlers `0x00BD8EA0`/`0x00BD8ED2` have no modelled source; SCU poll sites `0x00B58944`, `0x00B58A40`, `0x00B58B88` need the bit set by the model (range `0xF1388100..0xF138811F` is special-cased in the CP model, check the semantics) [I] | I |

Already handled (do not expect a stop): GPE FIFO/sync (E9502/E9503), JPEG (E9470, opt-in),
PCIe DMAC (opt-in), AIF/TDL port pages (opt-in).

## 4. Research contracts per area (next work)

1. **VPH (`F42A....`, INTIDs `0xA0/0xC5/0xC6`):** decode `+0x38` in ISRs `0x00BC72AA`/`0x00BC7370` and the first-touch order from the VDF init; add the E9481 section-9 IRQ/frame-tick core as an opt-in fail-closed model; confirm the VPH task wake path (flag `0x48`).
2. **cp-pipe `F541....`:** classify the count polls at `+0x400/+0x404/+0x408`; decide whether `0xF5412000` needs a page.
3. **`F35A....`/`F359....`:** identify the owner of `0xF35A1000` and `0xF3591000`; decode the bit-31 wait.
4. **`F48A....`:** identify the block from the init `0x00B46A82` and the table-driven code `0x00B47782`; re-verify the poll candidates (all sampled ones failed).
5. **SCU and ADC:** read the SCU `+0x100..+0x10C` semantics in `sony-a6700-cp.c` against the wait-set at `0x00B58944`; decide ADC status/IRQ.
6. **Reachability:** compute call-graph reach from boot lists 1/2 (`0x0066D87E`, `0x0066DF42`, phase task `0x00670172`), task entries (shard C) and ISR handlers (shard B) to each strong page so the ranking becomes measured.
7. **Re-scan with the movw/movt rule:** the lead scan needs an alignment/prologue filter before M1, M2, M6, M7 can be trusted.
8. **Task table:** the creation path of the table `0x00E9049C` is unknown (no create loop found); 149 tasks have no resolved boot list; find the owner of TCB `0x01A6CD2C` (candidates `0xD1` entry `0x00BD756C`, `0xD2` entry `0x00BD7576`); the chain to `0x00BF04EE` in E9465 needs rechecking (`0x0066DDF2` is not reachable from `0x00670172` in the static graph, C-shard note).

## 5. INTNO and task highlights

- One contiguous INTNO table at `0x00E8B658` (195 slots, stride `0x1C`, names at `0x00E8CB98[intid]`); the bases cited in E9224/E9227/E9236 (`0x00E8C1F0`), JPEG (`0x00E8BD04`) and GPE (`0x00E8C298`) are slots inside it. Only 34 INTIDs have a modelled source and all are opt-in: GPE `0x7B..0x7E`, JPEG `0x8E..0x92`, DMA330 18, DMAC 403, link 289/290, timers 413..416. Unmodelled include VPH, VFXMIX `0x76..0x78/0xEF..0xF1`, ADC 452/453, SIO, UART, I2C, TIMER9..15.
- Task table ids 1..280 (id 0 null). `tsk_final` `0x0015373C` is not in it; task `0xE5` (entry `0x005814F4`, prio 155) is activated at `0x0066E384` in boot list 2; VPH task `0xB1` (entry `0x0054F828`, prio 12) waits flag `0x48`; GPE candidates `0xD1`/`0xD2`.

## What this map does not claim

- Nothing here was run: no QEMU, no camera, no USB. Every site, page and register is a **static candidate** [I];
  it proves the code can access the address, not that it does, in what order or with which value.
- `DECODED` is a reading of code, not a verified model; `CONTRACT` is a written register-level contract that no
  original-code replay has confirmed. Only `PASS` verifier marks and later runtime or co-sim evidence upgrade a claim.
- Reach and the simulator priority classes are weak priors: 99 % of indirect calls (C++ virtual calls) are
  unresolved, so "not reached statically" is not "unreachable".
- Denominators miss computed-base pages (about 33) and code outside Ghidra functions that the sweep and audit have
  not found; 40.90 % is a coverage figure of the census, not a measure of how much of the CP is understood.
