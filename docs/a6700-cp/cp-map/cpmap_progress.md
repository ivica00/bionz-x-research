# CP static census progress

- image `cpapp-b.bin` (`17,892,024` B)
- sha256 `61b7fe5c0ce227ea865d799b81fe77ae359b7c5dcd39d13c9c2241d9cad23559`

**Overall maturity: 41.20 %**

| Metric | Weight | Maturity | Denominator | States |
| --- | ---: | ---: | ---: | --- |
| Research contracts | 20% | 28.86 % | 22 | CONTRACT 2, DECODED 1, LOCATED 15, UNMAPPED 4 |
| Target device pages | 15% | 43.29 % | 175 | CONTRACT 3, CONTRACT (needs-runtime) 7, DECODED 74, LOCATED 91 |
| Register addresses | 30% | 46.83 % | 3,151 | DECODED 1,935, LOCATED 1,202, RESIDUE 14 |
| Accessor functions | 15% | 52.48 % | 4,099 | DECODED 3,208, LOCATED 886, RESIDUE 5 |
| INTIDs | 10% | 42.68 % | 194 | DECODED 98, LOCATED 96 |
| RTOS tasks | 10% | 27.50 % | 280 | DECODED 20, LOCATED 260 |

## Origin of the items (ghidra = in a Ghidra function; sweep = off-function prologue sweep; table-indirect = declared table/formula page; table = INTNO/task tables and curated contracts)

| Metric | ghidra | sweep | table-indirect | table | audit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Research contracts | 0 | 0 | 0 | 22 | 0 |
| Target device pages | 94 | 26 | 43 | 0 | 12 |
| Register addresses | 1,663 | 1,102 | 0 | 0 | 386 |
| Accessor functions | 1,864 | 1,882 | 0 | 0 | 353 |
| INTIDs | 0 | 0 | 0 | 194 | 0 |
| RTOS tasks | 0 | 0 | 0 | 280 | 0 |

## Verifier marks

| Metric | PASS | FAIL | unverified |
| --- | ---: | ---: | ---: |
| Research contracts | 0 | 0 | 22 |
| Target device pages | 55 | 8 | 112 |
| Register addresses | 549 | 11 | 2,591 |
| Accessor functions | 473 | 5 | 3,621 |
| INTIDs | 152 | 2 | 40 |
| RTOS tasks | 243 | 0 | 37 |

## Domains

| Domain | Phase | Contracts | Pages | Registers | Functions | INTIDs | Tasks | Maturity |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| VPH VPH / VFXMIX / DPL display | 1 | 1 | 31 | 897 | 2,310 | 14 | 0 | 59.32 % |
| JPG JPEG codec | 2 | 1 | 16 | 36 | 1 | 5 | 0 | 60.68 % |
| GPE GPE (cpgpe / CGL) | 2 | 1 | 2 | 12 | 6 | 4 | 0 | 65.00 % |
| PIPE cp-pipe pipeline block | 1 | 1 | 3 | 485 | 1,122 | 1 | 1 | 36.60 % |
| ISP ISP / imaging pipeline | 2 | 2 | 24 | 168 | 55 | 30 | 0 | 34.44 % |
| SCU SCU, clock/reset & GIC | 1 | 6 | 6 | 59 | 52 | 0 | 0 | 51.71 % |
| TMR Timers & watchdog | 2 | 1 | 2 | 7 | 16 | 11 | 0 | 43.92 % |
| LINK Link, PCIe & DMAC | 2 | 1 | 4 | 14 | 3 | 18 | 0 | 43.37 % |
| AIF AIF/AIC, TDL & DMA | 1 | 2 | 52 | 944 | 159 | 29 | 0 | 43.53 % |
| STOR Storage: HS block, OSPI & Adam | 1 | 1 | 15 | 339 | 245 | 0 | 0 | 50.32 % |
| PERI ADC, GPIO, SIO, UART, I2C, SSI | 2 | 1 | 5 | 48 | 75 | 23 | 0 | 52.86 % |
| LDR Loader / mailbox RAM | 2 | 2 | 1 | 17 | 6 | 0 | 0 | 75.00 % |
| RES Residue: unattributed device pages | 2 | 2 | 14 | 125 | 49 | 59 | 279 | 35.11 % |
