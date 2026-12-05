# E9564 - ILCE-6700 CP static census, local-model batch 9: 30 struct-field and mixed accessor functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-2`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. Source run: worker `local-mixed-2`, 202 functions without loops
whose only unresolved memory operations go through pointers (RAM), all census device pages resolved.

Tracer changes for this run (earlier batches re-verified with them; outcomes unchanged):
- a stored bit may come from a RAM load (`load@<instruction>[bit]`, typically a field of a settings structure
  passed by pointer);
- random arguments stay below `0xF0000000`, so loads and stores through pointer arguments are RAM; a store site that is
  not a device store in the static listing and whose address varies is treated as a RAM store and ignored;
- half of the 64 trials use small arguments (0-7), so comparisons against small constants take both paths
  (one function whose stored constant depends on arg0 now fails instead of passing with a single traced constant);
- a store site that runs more than once in one call fails the trace (functions with loops are not attempted);
- "X <- Y[n]" in a note is checked like "Y into X" (rejected one note).

Run result: 151 of 202 passed the worker gate (call targets compared as a set), 30 pass the verifier. Not passing:
52 functions that only read device registers (return values not traced yet), notes without field positions, and a few
functions Unicorn cannot execute.

## 1. Batch [O]

30 functions (AIF, PIPE, SCU), verifier 30/30 PASS. Registers: 0xf1388f4c .. 0xf5410a84 (59 distinct).
Per function, the traced store ("kept" = bits preserved by read-modify-write; `argN[a:b]` = argument bits;
hex = constant), whether the same register is read back afterwards, and the calls in the function:

| Function | Domain | Traced stores | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x00285f28` | AIF | 0xf3591054 [31:0]=0x0 | no | `0x0079622c`, `0x00271a98` |
| `0x00589b04` | SCU | 0xf1388f4c [31:0]=0x101 | no | `0x00612934`, `0x0061b660`, `0x00559190`, `0x0061b660`, `0x00bcfbbc`, `0x0055928c`, `0x00bf134a`, `0x00bccc92`, `0x00bf1120` |
| `0x00797cee` | AIF | 0xf3591068 [31:0]=0x0 | no | `0x00798a70`, `0x0079622c`, `0x00796276` |
| `0x00797eae` | AIF | 0xf359106c [31:0]=0x0 | no | `0x00798a7c`, `0x0079622c`, `0x00796276` |
| `0x00b7be92` | PIPE | 0xf5410118 [31:4] kept, [3:0]=load@0x00b7be98[3:0]; 0xf541011c [31:28] kept, [27:0]=load@0x00b7bed0[27:0]; 0xf541011c [31]=load@0x00b7beda[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7c2da` | PIPE | 0xf5410138 [31:4] kept, [3:0]=load@0x00b7c2e0[3:0]; 0xf541013c [31:26] kept, [25:0]=load@0x00b7c318[25:0]; 0xf541013c [31]=load@0x00b7c322[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7c834` | PIPE | 0xf5410160 [31:4] kept, [3:0]=load@0x00b7c83a[3:0]; 0xf5410164 [31:26] kept, [25:0]=load@0x00b7c872[25:0]; 0xf5410164 [31]=load@0x00b7c87c[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7c946` | PIPE | 0xf5410168 [31:4] kept, [3:0]=load@0x00b7c94c[3:0]; 0xf541016c [31:26] kept, [25:0]=load@0x00b7c984[25:0]; 0xf541016c [31]=load@0x00b7c98e[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7ca58` | PIPE | 0xf5410170 [31:4] kept, [3:0]=load@0x00b7ca5e[3:0]; 0xf5410174 [31:26] kept, [25:0]=load@0x00b7ca96[25:0]; 0xf5410174 [31]=load@0x00b7caa0[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7cb6a` | PIPE | 0xf5410178 [31:4] kept, [3:0]=load@0x00b7cb70[3:0]; 0xf541017c [31:26] kept, [25:0]=load@0x00b7cba8[25:0]; 0xf541017c [31]=load@0x00b7cbb2[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7cc7c` | PIPE | 0xf5410180 [31:4] kept, [3:0]=load@0x00b7cc82[3:0]; 0xf5410184 [31:26] kept, [25:0]=load@0x00b7ccba[25:0]; 0xf5410184 [31]=load@0x00b7ccc4[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7cea0` | PIPE | 0xf5410190 [31:4] kept, [3:0]=load@0x00b7cea6[3:0]; 0xf5410194 [31:26] kept, [25:0]=load@0x00b7cede[25:0]; 0xf5410194 [31]=load@0x00b7cee8[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7d2e8` | PIPE | 0xf54101b0 [31:4] kept, [3:0]=load@0x00b7d2ee[3:0]; 0xf54101b4 [31:26] kept, [25:0]=load@0x00b7d326[25:0]; 0xf54101b4 [31]=load@0x00b7d330[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7d50c` | PIPE | 0xf54101c0 [31:4] kept, [3:0]=load@0x00b7d512[3:0]; 0xf54101c4 [31:22] kept, [21:0]=load@0x00b7d54a[21:0]; 0xf54101c4 [31]=load@0x00b7d554[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7dc8a` | PIPE | 0xf54101f8 [31:4] kept, [3:0]=load@0x00b7dc90[3:0]; 0xf54101fc [31:23] kept, [22:0]=load@0x00b7dcc8[22:0]; 0xf54101fc [31]=load@0x00b7dcd2[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e2f6` | PIPE | 0xf5410228 [31:4] kept, [3:0]=load@0x00b7e2fc[3:0]; 0xf541022c [31:22] kept, [21:0]=load@0x00b7e334[21:0]; 0xf541022c [31]=load@0x00b7e33e[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e408` | PIPE | 0xf5410230 [31:4] kept, [3:0]=load@0x00b7e40e[3:0]; 0xf5410234 [31:22] kept, [21:0]=load@0x00b7e446[21:0]; 0xf5410234 [31]=load@0x00b7e450[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e51a` | PIPE | 0xf5410238 [31:4] kept, [3:0]=load@0x00b7e520[3:0]; 0xf541023c [31:26] kept, [25:0]=load@0x00b7e558[25:0]; 0xf541023c [31]=load@0x00b7e562[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e73e` | PIPE | 0xf5410248 [31:4] kept, [3:0]=load@0x00b7e744[3:0]; 0xf541024c [31:26] kept, [25:0]=load@0x00b7e77c[25:0]; 0xf541024c [31]=load@0x00b7e786[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e850` | PIPE | 0xf5410250 [31:4] kept, [3:0]=load@0x00b7e856[3:0]; 0xf5410254 [31:26] kept, [25:0]=load@0x00b7e88e[25:0]; 0xf5410254 [31]=load@0x00b7e898[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7e962` | PIPE | 0xf5410258 [31:4] kept, [3:0]=load@0x00b7e968[3:0]; 0xf541025c [31:26] kept, [25:0]=load@0x00b7e9a0[25:0]; 0xf541025c [31]=load@0x00b7e9aa[0], [30:0] kept | yes | `0x00b7ed80`, `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b7f09e` | PIPE | 0xf5410014 [31:25] kept, [24]=load@0x00b7f0aa[0], [23:0] kept; 0xf5410014 [31:29] kept, [28]=load@0x00b7f0ca[0], [27:0] kept | yes | `0x00b7ed80` |
| `0x00b80498` | PIPE | 0xf54108d0 [31:6] kept, [5:0]=load@0x00b804a2[5:0]; 0xf54108d4 [31:26] kept, [25:0]=load@0x00b804b0[25:0]; 0xf54108d0 [31:22] kept, [21:16]=load@0x00b804ba[5:0], [15:0] kept | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b80714` | PIPE | 0xf5410808 [31:14] kept, [13]=load@0x00b8071e[0], [12:0] kept; 0xf54108e8 [31:26] kept, [25:0]=load@0x00b8072c[25:0]; 0xf5410810 [31:14] kept, [13]=load@0x00b8073a[0], [12:0] kept; 0xf54108ec [31:26] kept, [25:0]=load@0x00b80744[25:0] | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b81408` | PIPE | 0xf5410978 [31:6] kept, [5:0]=load@0x00b81412[5:0]; 0xf541097c [31:26] kept, [25:0]=load@0x00b81420[25:0]; 0xf5410978 [31:22] kept, [21:16]=load@0x00b8142a[5:0], [15:0] kept | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b8208e` | PIPE | 0xf54109f0 [31:6] kept, [5:0]=load@0x00b82098[5:0]; 0xf54109f4 [31:23] kept, [22:0]=load@0x00b820a6[22:0]; 0xf54109f0 [31:22] kept, [21:16]=load@0x00b820b0[5:0], [15:0] kept; 0xf54109f8 [31:23] kept, [22:0]=load@0x00b820ba[22:0] | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b82242` | PIPE | 0xf5410a08 [31:6] kept, [5:0]=load@0x00b8224c[5:0]; 0xf5410a0c [31:23] kept, [22:0]=load@0x00b8225a[22:0]; 0xf5410a08 [31:22] kept, [21:16]=load@0x00b82264[5:0], [15:0] kept; 0xf5410a10 [31:23] kept, [22:0]=load@0x00b8226e[22:0] | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b8294e` | PIPE | 0xf5410a38 [31:6] kept, [5:0]=load@0x00b82958[5:0]; 0xf5410a3c [31:22] kept, [21:0]=load@0x00b82966[21:0]; 0xf5410a38 [31:22] kept, [21:16]=load@0x00b82970[5:0], [15:0] kept | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b82fca` | PIPE | 0xf5410a78 [31:6] kept, [5:0]=load@0x00b82fd4[5:0]; 0xf5410a7c [31:26] kept, [25:0]=load@0x00b82fe2[25:0]; 0xf5410a78 [31:22] kept, [21:16]=load@0x00b82fec[5:0], [15:0] kept | yes | `0x00b7ee4a`, `0x00b7ed80` |
| `0x00b830b6` | PIPE | 0xf5410808 [31:29] kept, [28]=load@0x00b830c0[0], [27:0] kept; 0xf5410a80 [31:26] kept, [25:0]=load@0x00b830ce[25:0]; 0xf5410810 [31:29] kept, [28]=load@0x00b830dc[0], [27:0] kept; 0xf5410a84 [31:26] kept, [25:0]=load@0x00b830e6[25:0] | yes | `0x00b7ee4a`, `0x00b7ed80` |

Census: accessor functions DECODED -> 3,238 (52.74 %), overall 41.24 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
