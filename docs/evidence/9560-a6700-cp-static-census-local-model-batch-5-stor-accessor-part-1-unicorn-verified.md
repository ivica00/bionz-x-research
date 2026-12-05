# E9560 - ILCE-6700 CP static census, local-model batch 5: 35 STOR accessor part 1 functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-1`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. One verifier fix since E9559: "no readback"
is read as a negative and a constant written "to 0x..." is not read as a bit mapping (both were false rejections;
earlier batches unchanged).

## 1. Batch [O]

35 functions (STOR), verifier 35/35 PASS. Registers: 0xf4804200 .. 0xf49300ec (16 distinct).
Per function, the traced store ("kept" = bits preserved by read-modify-write; `argN[a:b]` = argument bits;
hex = constant), whether the same register is read back afterwards, and the calls in the function:

| Function | Domain | Traced stores | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x007955b2` | STOR | 0xf49300e4 [31:0]=arg0[31:0] | no | - |
| `0x007955bc` | STOR | 0xf49300e8 [31:0]=arg0[31:0] | no | - |
| `0x007955c6` | STOR | 0xf49300ec [31:0]=0x1 | no | - |
| `0x007955d2` | STOR | 0xf49300ec [31:0]=0x0 | no | - |
| `0x00795a82` | STOR | 0xf4804300 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795aa6` | STOR | 0xf4804300 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |
| `0x00795aca` | STOR | 0xf4804304 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795adc` | STOR | 0xf4804304 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795aee` | STOR | 0xf4804304 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00795b00` | STOR | 0xf4804308 [31:16]=arg0[15:0], [15:0] kept | no | - |
| `0x00795b12` | STOR | 0xf4804308 [31:16] kept, [15:0]=arg0[15:0] | no | - |
| `0x00795b24` | STOR | 0xf480430c [31:1] kept, [0]=arg0[0] | no | - |
| `0x00795b36` | STOR | 0xf4804400 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795b48` | STOR | 0xf4804400 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795b5a` | STOR | 0xf4804400 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |
| `0x00795b7e` | STOR | 0xf4804404 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795b90` | STOR | 0xf4804404 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795ba2` | STOR | 0xf4804404 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00795bb4` | STOR | 0xf4804408 [31:16]=arg0[15:0], [15:0] kept | no | - |
| `0x00795bc6` | STOR | 0xf4804408 [31:16] kept, [15:0]=arg0[15:0] | no | - |
| `0x00795bd8` | STOR | 0xf480440c [31:1] kept, [0]=arg0[0] | no | - |
| `0x00795bea` | STOR | 0xf4804500 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795bfc` | STOR | 0xf4804500 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795c0e` | STOR | 0xf4804500 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |
| `0x00795c32` | STOR | 0xf4804504 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795c44` | STOR | 0xf4804504 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795c56` | STOR | 0xf4804504 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00795c68` | STOR | 0xf4804508 [31:16]=arg0[15:0], [15:0] kept | no | - |
| `0x00795c7a` | STOR | 0xf4804508 [31:16] kept, [15:0]=arg0[15:0] | no | - |
| `0x00795c8c` | STOR | 0xf480450c [31:1] kept, [0]=arg0[0] | no | - |
| `0x00795c9e` | STOR | 0xf4804200 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795cb0` | STOR | 0xf4804200 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795cc2` | STOR | 0xf4804200 [31:7] kept, [6]=arg0[0], [5:0] kept | no | - |
| `0x00795cd4` | STOR | 0xf4804200 [31:6] kept, [5]=arg0[0], [4:0] kept | no | - |
| `0x00795ce6` | STOR | 0xf4804200 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |

Census: accessor functions DECODED -> 3,127 (51.79 %), overall 41.10 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
