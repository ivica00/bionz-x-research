# E9565 - ILCE-6700 CP static census, local-model batch 10: 55 read-only field accessor functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-1+2`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. Source: the read-only functions held back from the
runs of E9560-E9564 (workers `local-mixed-1`, `local-mixed-2`).

New in the verifier: return-value and output tracing. For a function that writes no device register, the trace
records r0 at return and every store through an argument pointer (`argN+off`, from trials with large arguments), and
attributes each bit to a device read (`read <register>[bit]`), an argument, a RAM load or a constant. The note must
name the destination (return, or the argument / its register `rN`, with the offset), give the field position (shift,
mask or range) and claim only traced bits. Outputs with bits the trace cannot attribute (comparisons, variable
shifts) fail and stay LOCATED. All earlier batches re-verify unchanged.

## 1. Batch [O]

55 functions (PIPE, SCU, VPH), verifier 55/55 PASS. Registers: 0xf1388f58 .. 0xf5412044 (25 distinct).
Per function, the traced outputs (`read <register>[a:b]` = bits of that register read; hex = constant), and the calls:

| Function | Domain | Traced outputs | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x00b7c0a2` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf5410128[17:16] | no | - |
| `0x00b7c3d8` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf5410140[17:16] | no | - |
| `0x00b7ca44` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf5410170[17:16] | no | - |
| `0x00b7cb56` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf5410178[17:16] | no | - |
| `0x00b7ce8c` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf5410190[17:16] | no | - |
| `0x00b7d0b0` | PIPE | arg0+0x0 [31:2]=0x0, [1:0]=read 0xf54101a0[17:16] | no | - |
| `0x00b82f20` | PIPE | arg0+0x0 [31:1]=0x0, [0]=read 0xf5410a70[31] | no | - |
| `0x00b830a4` | PIPE | arg0+0x0 [31:1]=0x0, [0]=read 0xf5410a80[31] | no | - |
| `0x00b831a8` | PIPE | arg0+0x0 [31:1]=0x0, [0]=read 0xf5410a88[31] | no | - |
| `0x00b8332c` | PIPE | arg0+0x0 [31:1]=0x0, [0]=read 0xf5410a98[31] | no | - |
| `0x00b83424` | PIPE | arg0+0x0 [31:1]=0x0, [0]=read 0xf5410aa0[31] | no | - |
| `0x00b834ce` | PIPE | arg0+0x0 [31:0]=read 0xf5412000[31:0] | no | - |
| `0x00b837e6` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[28] | no | - |
| `0x00b837fa` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[17] | no | - |
| `0x00b8380e` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[16] | no | - |
| `0x00b83822` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[13] | no | - |
| `0x00b83836` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[12] | no | - |
| `0x00b8384a` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[1] | no | - |
| `0x00b8385e` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412014[0] | no | - |
| `0x00b83ad8` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[16] | no | - |
| `0x00b83aec` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[14] | no | - |
| `0x00b83b00` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[13] | no | - |
| `0x00b83b14` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[12] | no | - |
| `0x00b83b28` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[8] | no | - |
| `0x00b83b3c` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[5] | no | - |
| `0x00b83b50` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[3] | no | - |
| `0x00b83b64` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[2] | no | - |
| `0x00b83b78` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[1] | no | - |
| `0x00b83b8c` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf5412018[0] | no | - |
| `0x00b83fee` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[29] | no | - |
| `0x00b84002` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[28] | no | - |
| `0x00b84016` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[27] | no | - |
| `0x00b8402a` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[25] | no | - |
| `0x00b84066` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[19] | no | - |
| `0x00b840ca` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[11] | no | - |
| `0x00b840de` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[10] | no | - |
| `0x00b840f2` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[9] | no | - |
| `0x00b84106` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[8] | no | - |
| `0x00b8411a` | PIPE | arg0+0x0 [7:1]=0x0, [0]=read 0xf541201c[7] | no | - |
| `0x00b841ea` | PIPE | arg0+0x0 [31:0]=read 0xf5412028[31:0] | no | - |
| `0x00b84230` | PIPE | arg0+0x0 [31:0]=read 0xf5412030[31:0] | no | - |
| `0x00b8437c` | PIPE | arg0+0x0 [7:0]=read 0xf541203c[23:16] | no | - |
| `0x00b8438e` | PIPE | arg0+0x0 [7:0]=read 0xf541203c[15:8] | no | - |
| `0x00b843a0` | PIPE | arg0+0x0 [7:0]=read 0xf541203c[7:0] | no | - |
| `0x00b844a4` | PIPE | arg0+0x0 [7:0]=read 0xf5412040[23:16] | no | - |
| `0x00b844b6` | PIPE | arg0+0x0 [7:4]=0x0, [3:0]=read 0xf5412040[15:12] | no | - |
| `0x00b844ca` | PIPE | arg0+0x0 [7:0]=read 0xf5412040[7:0] | no | - |
| `0x00b845ce` | PIPE | arg0+0x0 [7:0]=read 0xf5412044[23:16] | no | - |
| `0x00b845e0` | PIPE | arg0+0x0 [7:4]=0x0, [3:0]=read 0xf5412044[15:12] | no | - |
| `0x00b845f4` | PIPE | arg0+0x0 [7:0]=read 0xf5412044[7:0] | no | - |
| `0x00b9ab74` | VPH | return [31:8]=0x0, [7:0]=read 0xf42a0200[31:24] | no | - |
| `0x00b9b30e` | VPH | return [31:8]=0x0, [7:0]=read 0xf42a0280[15:8] | no | - |
| `0x00b9bbc6` | VPH | return [31:11]=0x0, [10:0]=read 0xf42a0420[26:16] | no | - |
| `0x00b9ffe0` | VPH | return [31:0]=read 0xf42a00a0[31:0] | no | - |
| `0x00bef6dc` | SCU | return [31:0]=read 0xf1388f58[31:0] | no | - |

Census: accessor functions DECODED -> 3,293 (53.21 %), overall 41.31 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
