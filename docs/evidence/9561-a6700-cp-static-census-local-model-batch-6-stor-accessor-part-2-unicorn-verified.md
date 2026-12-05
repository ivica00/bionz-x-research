# E9561 - ILCE-6700 CP static census, local-model batch 6: 35 STOR accessor part 2 functions DECODED, Unicorn-verified

Date: 2026-12-04. Static only; no emulator run, no camera, no USB, no Ghidra server use. Method of E9556-E9559:
local-model worker (`qwen3.5-35b-a3b`, LM Studio, local endpoint, no tools, strict JSON schema; worker `local-mixed-1`)
gated against a static listing, then an independent Unicorn trace (64 trials, random r0-r3, register reads and RAM,
calls stubbed with random r0; no model) as verifier with the E9558 rules. One verifier fix since E9559: "no readback"
is read as a negative and a constant written "to 0x..." is not read as a bit mapping (both were false rejections;
earlier batches unchanged).

## 1. Batch [O]

35 functions (STOR), verifier 35/35 PASS. Registers: 0xf4800800 .. 0xf4804230 (19 distinct).
Per function, the traced store ("kept" = bits preserved by read-modify-write; `argN[a:b]` = argument bits;
hex = constant), whether the same register is read back afterwards, and the calls in the function:

| Function | Domain | Traced stores | Readback | Calls |
| --- | --- | --- | --- | --- |
| `0x00795d0a` | STOR | 0xf4804204 [31:15] kept, [14]=arg0[0], [13:0] kept | no | - |
| `0x00795d1c` | STOR | 0xf4804204 [31:14] kept, [13]=arg0[0], [12:0] kept | no | - |
| `0x00795d2e` | STOR | 0xf4804204 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795d40` | STOR | 0xf4804204 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795d52` | STOR | 0xf4804204 [31:7] kept, [6]=arg0[0], [5:0] kept | no | - |
| `0x00795d64` | STOR | 0xf4804204 [31:6] kept, [5]=arg0[0], [4:0] kept | no | - |
| `0x00795d76` | STOR | 0xf4804204 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |
| `0x00795d88` | STOR | 0xf4804204 [31:3] kept, [2]=arg0[0], [1:0] kept | no | - |
| `0x00795d9a` | STOR | 0xf4804204 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00795dac` | STOR | 0xf4804208 [31:0]=arg0[31:0] | no | - |
| `0x00795db8` | STOR | 0xf480420c [31:0]=arg0[31:0] | no | - |
| `0x00795dc4` | STOR | 0xf4804210 [31:0]=arg0[31:0] | no | - |
| `0x00795dd0` | STOR | 0xf4804214 [31:0]=arg0[31:0] | no | - |
| `0x00795ddc` | STOR | 0xf4804218 [31:0]=arg0[31:0] | no | - |
| `0x00795de8` | STOR | 0xf480421c [31:0]=arg0[31:0] | no | - |
| `0x00795df4` | STOR | 0xf4804220 [31:19] kept, [18]=arg0[0], [17:0] kept | no | - |
| `0x00795e06` | STOR | 0xf4804220 [31:18] kept, [17]=arg0[0], [16:0] kept | no | - |
| `0x00795e18` | STOR | 0xf4804220 [31:17] kept, [16]=arg0[0], [15:0] kept | no | - |
| `0x00795e2a` | STOR | 0xf4804220 [31:5] kept, [4:0]=arg0[4:0] | no | - |
| `0x00795e3c` | STOR | 0xf4804224 [31:0]=arg0[31:0] | no | - |
| `0x00795e48` | STOR | 0xf4804228 [31:0]=arg0[31:0] | no | - |
| `0x00795e54` | STOR | 0xf480422c [31:0]=arg0[31:0] | no | - |
| `0x00795e60` | STOR | 0xf4804230 [31:1] kept, [0]=arg0[0] | no | - |
| `0x00795e72` | STOR | 0xf4804100 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795e84` | STOR | 0xf4804100 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795e96` | STOR | 0xf4804100 [31:5] kept, [4]=arg0[0], [3:0] kept | no | - |
| `0x00795eba` | STOR | 0xf4804104 [31:13] kept, [12]=arg0[0], [11:0] kept | no | - |
| `0x00795ecc` | STOR | 0xf4804104 [31:9] kept, [8]=arg0[0], [7:0] kept | no | - |
| `0x00795ede` | STOR | 0xf4804104 [31:2] kept, [1:0]=arg0[1:0] | no | - |
| `0x00795ef0` | STOR | 0xf4804108 [31:16]=arg0[15:0], [15:0] kept | no | - |
| `0x00795f02` | STOR | 0xf4804108 [31:16] kept, [15:0]=arg0[15:0] | no | - |
| `0x00795f14` | STOR | 0xf480410c [31:1] kept, [0]=arg0[0] | no | - |
| `0x0097079a` | STOR | 0xf4800800 [31:0]=0x3 | no | - |
| `0x0097081c` | STOR | 0xf4800904 [31:1] kept, [0]=0x1; 0xf4800908 [31:1] kept, [0]=0x1 | no | - |
| `0x00970836` | STOR | 0xf4800904 [31:1] kept, [0]=0x1 | no | - |

Census: accessor functions DECODED -> 3,162 (52.09 %), overall 41.15 %.

## 2. Limits [U]

- Bits, ranges, operations, readback, gating and call arguments in the notes are machine-checked against the trace;
  register purpose is not claimed.
