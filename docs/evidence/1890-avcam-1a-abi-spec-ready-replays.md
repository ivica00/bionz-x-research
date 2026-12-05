# E1890: `av-cam.bin` Shard 1A ABI Unicorn Replays (`vector-0/1/4`, `irq-delivery`, `boot-handshake`, `dma-coherency`, `task-abi`)

- **ID:** E1890
- **Claim:** Bounded `unicorn 2.1.4` (`UC_ARCH_ARM`) replays of original `ILCE-6400` Ver. 2.00 `av-cam.bin` (`90d515cf...`) and paired `liro.ko` (`72cb5700...`) bytes verify the complete register, table, and call contracts for all 7 remaining `DECOMPILED` Shard 1A ABI items (`vector-0`, `vector-1`, `vector-4`, `irq-delivery`, `boot-handshake`, `dma-coherency`, `task-abi`), promoting Shard 1A ABI maturity from `83.53 %` (`10/17` `SPEC_READY`) to `100.00 %` (`17/17` `SPEC_READY`).
- **Status:** verified
- **Firmware hash / camera configuration:** `ILCE-6400` Ver. 2.00 `av-cam.bin` (`16,674,456` bytes, SHA-256 `90d515cfec8b936f1ba9a69dcac462816b880297752a652474d67c4bba39125e`, ORIL base `0x635c6000`); `liro.ko` (`65,276` bytes, SHA-256 `72cb5700d34ecac6f8a9475f05268e55c94bf972183884bdb0e6d95edc40d9f7`).
- **Source:** `artifacts/analysis/avcam-map/replay_1a_abi.py`, `replay_liro_abi.py`, `analyze_7_abi.py`.
- **Method:** Bounded `unicorn 2.1.4` execution (`UC_MODE_ARM`/`UC_MODE_THUMB`) with declared MMIO, service-table, and indirect-callback hooks and strict Python assertions. Offline emulation only; no physical camera access.

## Observation

1. **`vector-0` (`0x635c6044` -> Thumb `0x635dc810`) & `dma-coherency`:**
   - Executing ARM `0x635c6044` through Thumb `0x635dc810` returns `r0 = 0x635c6058` (`entry(main)`), logs phase markers `(1, 0x94)`, `(0xf1, 0xae)`, `(0x11, 0xb6)`, translates BSS/RW VAs via `0x63c01d7c(va, 0x12)` (`0x6403a000 -> 0x0403a000`, `0x644d3380 -> 0x044d3380`, `0x645acf00 -> 0x045acf00`), programs the `0xF3400060/0xF3400260` (`0x15`) + `0xF30A1280..0xF30A12C4` (`0x20`, `0x21`, poll `0xF30A1284` bit 31) fill engine, and executes `52` PL080 Ch 6 transfers (`51 × 0x1000` + `0xb99` = `0x33b99` words = `0xcee64` bytes, `Control = 0x1c491000 | n`, `Config = 1`, poll `0xF010201C` bit 6, disable `0xF0102030 = 0`).
   - Paired `liro.ko` `cache_inv_range` (`.text+0x9a4`) and `cache_flush_range` (`.text+0xa00`) replayed in Unicorn: `liro_check_addr(0x64000000)` -> `dma_ops+0x1c(res, 0x1000, dir=2/1)` -> `outer_cache.inv_range`/`flush_range(0x64000000, 0x64001000)`.
2. **`vector-1` (`0x635c6058` -> Thumb `0x635dc9f4`) & `irq-delivery`:**
   - Executing ARM `0x635c6058` through Thumb `0x635dc9f4` logs `(2, 0xc6)`, calls `0x635c60a8`, runs `0` callbacks from `init_array_1` (`0x63dca700..0x63dca700`) and `632` callbacks from `init_array_2` (`0x63dca700..0x63dcb0e0`), clears `0x635c60a4` (`0xdeadbeef -> 0`), calls `0x635dcbbc` (`1` cyclic at `0x64504140` via `0x635dd0d8`, `12` alarms via `0x635dd164`, and `94` IRQ records at `0x64504188` via `0x635dd2d0` -> service `+0x17c`, including IRQ `35` `0x6375b08d`, IRQ `36` `0x63cc3851`, IRQ `201` `0x63d7a50f`), calls `0x63c01dd8` (`act_tsk(1)` via `0x635dcd1c`), and logs `(0x12, 0xe5)`.
3. **`vector-4` (`0x635c6078` -> Thumb `0x63c01d54`):**
   - Executing ARM `0x635c6078` through Thumb `0x63c01d54` logs `(4, 0x106)`, invokes `0x635dc9f4`, and tail-calls `(0x14, 0x11a)`.
4. **`task-abi` (`0x635dcafc` setup & `0x635dcc18` suspend teardown):**
   - Replaying `0x635dcafc` registers `137` tasks (`0x635dcce4` -> service `+0x24`), `50` semaphores (`0x635dce6c` -> `+0x70`), `36` event flags (`0x635dcef8` -> `+0x8c`), `76` mailboxes (`0x635dcfdc` -> `+0xc8`), and `2` message buffers (`0x635dd068` -> `+0x100`).
   - Replaying `0x635dcc18` tears down `137` tasks (`ter_tsk` `0x635dcd8c` `+0x48` + `del_tsk` `0x635dcd00` `+0x30`), `50` semaphores (`0x635dce88` `+0x7c`), `36` event flags (`0x635dcf14` `+0x98`), `76` mailboxes (`0x635dcff8` `+0xd4`), and `2` message buffers (`0x635dd084` `+0x10c`).
5. **`boot-handshake`:**
   - Replaying raw entry `0x635c6000` writes `0xff` to `0xfff07d21` and branches to ARM `0xffff0000`; paired `liro.ko` `.init.text+0x434..0x440` and `.text+0xb44..0xb50` invoke header `+0x0c` (`0x635c6044`) and `+0x10` (`0x635c6058`) in ARM with `r0=0` after copying the `0x344`-byte service table at descriptor `+0x14` (`0x635c60b4`).

## Confidence and limitations

- High confidence; bounded Unicorn replays verified every instruction path, register write, and table count under declared MMIO/service-table hooks.

## Next experiment

- `S1A` ABI is `17/17` (`100.00 %`) `SPEC_READY`; remaining `av-cam.bin` work shifts to `S1B` `LOCATED` commands and `S9R` residue.
