# E9562 - ILCE-6700 CP static census, local-model batch 7: 35 VPH accessor functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-1`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. One verifier fix since E9559: "no readback"
is read as a negative and a constant written "to 0x..." is not read as a bit mapping (both were false rejections;
earlier batches unchanged).

## 1. Batch [O]

35 functions (VPH), verifier 35/35 PASS. Registers: 0xf42a0028 .. 0xf42a0dd8 (31 distinct).
Per function, the traced store ("kept" = bits preserved by read-modify-write; `argN[a:b]` = argument bits;
hex = constant), whether the same register is read back afterwards, and the calls in the function:

| Function | Domain | Traced stores | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x00b9b220` | VPH | 0xf42a0270 [31:24]=arg0[7:0], [23:0] kept | no | - |
| `0x00b9b25a` | VPH | 0xf42a0270 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00b9b2c6` | VPH | 0xf42a027c [31:25] kept, [24]=arg0[0], [23:0] kept | no | - |
| `0x00b9bdac` | VPH | 0xf42a0450 [31:29] kept, [28:16]=arg0[12:0], [15:0] kept | no | - |
| `0x00b9c09a` | VPH | 0xf42a04c8 [31:13] kept, [12:0]=arg0[12:0] | no | - |
| `0x00b9ecf0` | VPH | 0xf42a0c00 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00b9f20a` | VPH | 0xf42a0c84 [31:13] kept, [12:0]=arg0[12:0] | no | - |
| `0x00b9f264` | VPH | 0xf42a0c8c [31:7] kept, [6:0]=arg0[6:0] | no | - |
| `0x00b9f2ac` | VPH | 0xf42a0c94 [31:9] kept, [8:0]=arg0[8:0] | no | - |
| `0x00b9f2f4` | VPH | 0xf42a0c9c [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00b9f384` | VPH | 0xf42a0ca0 [31:1] kept, [0]=arg0[0] | no | - |
| `0x00b9f45c` | VPH | 0xf42a0cb4 [31:8] kept, [7:0]=arg0[7:0] | no | - |
| `0x00b9f4c8` | VPH | 0xf42a0cc8 [31:4] kept, [3:0]=arg0[3:0] | no | - |
| `0x00b9f534` | VPH | 0xf42a0cd8 [31:4] kept, [3:0]=arg0[3:0] | no | - |
| `0x00b9f558` | VPH | 0xf42a0d00 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00b9faa8` | VPH | 0xf42a0dc8 [31:4] kept, [3:0]=arg0[3:0] | no | - |
| `0x00b9fb14` | VPH | 0xf42a0dd8 [31:4] kept, [3:0]=arg0[3:0] | no | - |
| `0x00b9fd7e` | VPH | 0xf42a0028 [31:29] kept, [28]=arg0[0], [27:0] kept | no | - |
| `0x00b9fd9e` | VPH | 0xf42a0028 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00b9fdfe` | VPH | 0xf42a0038 [31:16] kept, [15:0]=arg0[15:0] | no | - |
| `0x00b9fe94` | VPH | 0xf42a0070 [31:3] kept, [2:0]=arg0[2:0] | no | - |
| `0x00b9ff90` | VPH | 0xf42a0080 [31:0]=arg0[31:0] | no | - |
| `0x00b9ffea` | VPH | 0xf42a00a4 [31:0]=arg0[31:0] | no | - |
| `0x00ba37d8` | VPH | 0xf42a034c [31:23] kept, [22:16]=arg0[6:0], [15:0] kept | no | - |
| `0x00ba3a34` | VPH | 0xf42a03cc [31:23] kept, [22:16]=arg0[6:0], [15:0] kept | no | - |
| `0x00ba3f8c` | VPH | 0xf42a0110 [31:1] kept, [0]=arg0[0] | no | - |
| `0x00ba4178` | VPH | 0xf42a0134 [31:1] kept, [0]=arg0[0] | no | - |
| `0x00ba4558` | VPH | 0xf42a0184 [31:26] kept, [25:24]=arg0[1:0], [23:0] kept | no | - |
| `0x00ba45a0` | VPH | 0xf42a0184 [31:15] kept, [14]=arg0[0], [13:0] kept | no | - |
| `0x00ba460c` | VPH | 0xf42a0184 [31:1] kept, [0]=arg0[0] | no | - |
| `0x00ba4678` | VPH | 0xf42a0190 [31:13] kept, [12:0]=arg0[12:0] | no | - |
| `0x00ba47bc` | VPH | 0xf42a019c [31:1] kept, [0]=arg0[0] | no | - |
| `0x00ba47f2` | VPH | 0xf42a01a4 [31:30]=arg0[1:0], [29:0] kept | no | - |
| `0x00ba483e` | VPH | 0xf42a01a8 [31:29] kept, [28:16]=arg0[12:0], [15:0] kept | no | - |
| `0x00ba4b64` | VPH | 0xf42a01d8 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |

Census: accessor functions DECODED -> 3,197 (52.39 %), overall 41.19 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
