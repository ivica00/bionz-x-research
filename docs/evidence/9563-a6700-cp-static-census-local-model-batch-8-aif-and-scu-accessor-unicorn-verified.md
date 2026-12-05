# E9563 - ILCE-6700 CP static census, local-model batch 8: 11 AIF and SCU accessor functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-1`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. One verifier fix since E9559: "no readback"
is read as a negative and a constant written "to 0x..." is not read as a bit mapping (both were false rejections;
earlier batches unchanged).

## 1. Batch [O]

11 functions (AIF, SCU), verifier 11/11 PASS. Registers: 0xf1388f4c .. 0xf35a0004 (8 distinct).
Per function, the traced store ("kept" = bits preserved by read-modify-write; `argN[a:b]` = argument bits;
hex = constant), whether the same register is read back afterwards, and the calls in the function:

| Function | Domain | Traced stores | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x00798b14` | AIF | 0xf359000c [31:0]=0x4 | no | - |
| `0x00798c12` | AIF | 0xf359000c [31:0]=0x4 | no | - |
| `0x00798c2a` | AIF | 0xf359000c [31:0]=0x8 | no | - |
| `0x00798c42` | AIF | 0xf359000c [31:0]=0x10 | no | - |
| `0x0079a110` | AIF | 0xf35a0004 [31:4]=0x0, [3:0]=arg1[3:0] | no | - |
| `0x0079a560` | AIF | 0xf3591024 [31:0]=arg0[31:0] | no | - |
| `0x0079a56c` | AIF | 0xf3591020 [31:0]=arg0[31:0] | no | - |
| `0x0079a8b2` | AIF | 0xf359108c [31:0]=arg0[31:0] | no | - |
| `0x0079a8be` | AIF | 0xf3591088 [31:0]=arg0[31:0] | no | - |
| `0x0079af34` | AIF | 0xf3591038 [31:0]=arg0[31:0] | no | - |
| `0x00bef6bc` | SCU | 0xf1388f4c [31:0]=0x101 | no | - |

Census: accessor functions DECODED -> 3,208 (52.48 %), overall 41.20 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
