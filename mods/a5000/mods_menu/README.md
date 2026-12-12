# Mods menu rows on the Application tab — ILCE-5000 FW 1.10

| | |
| :--- | :--- |
| **Status** | **Emulator only** (`sony-a5000` QEMU machine): rows appear, option popups open, values change, 7 pages hold 40 rows, revert is stock ([receipt](../../../docs/evidence/external-a5000-mods/README.md)). Never run on a camera |
| **Target** | `ILCE-5000` 1.10 (`CXD90014`), library hashes in the receipt |
| **Tested on** | `sony-a5000` QEMU ([Oein/a5000-cfw](https://github.com/Oein/a5000-cfw) `packages/emulator`), UI language Korean |
| **Not tested yet** | Any real ILCE-5000; UI languages other than Korean; a real mod behind a row |
| **How to revert** | `mm_install.py revert`, or any power cycle (nothing is written to flash) |

Adds rows to Sony's own MENU, on the **Application tab** (tab 4), below "Application List" and
"Introduction", without changing any file. It is the menu part of
[`../../a6000/mods_menu`](../../a6000/mods_menu/README.md) ported to the ILCE-5000. The a6000 Look,
PhotonBin and PerfFix actions are not ported: a row here only keeps its own value.

| Row | Options | What it does |
| :--- | :--- | :--- |
| **Prism Test** | On / Off | Demo row with the stock On/Off options. Keeps its own value |
| **Prism Mode** | Off / Alpha / Beta | Demo row with its own option list. Keeps its own value |
| **Mod 1 … Mod N** (`--mods N`) | On / Off | Paging test rows. The stock page takes rows up to 6; the rest go to new pages of 6 |

## How it works

- **Values:** the live MENU calls viewUnified2's `CmnViewProcessDataMgr` through its vtable (address
  point `viewUnified2+0x414f70`). The installer points five slots (`+0xC` getValue, `+0x20`
  isGrayedOut, `+0x24` isValueGrayedOut, `+0x30` isCurrentValueInvalid, `+0x38` setValue) at handlers
  for the private ProcIds `0xF0 + row`. Every other ProcId goes to the original method. The slot
  layout is the a6000 one.
- **Rows:** `CmnViewSettingNode` objects (0x28 bytes; vptr `CautionConfig+0x17af98`) appended to the
  page node of the Application tab (`viewUnified2+0x4823ec`). On/Off children use CautionConfig's
  `cmnViewSettingPropertiesSetupDemoModeOn` / `Off` props objects (`+0x1a5740` / `+0x1afac8`).
- **Pages:** each new page is a `CmnViewSettingNode` with the stock page's props object, appended to
  the tab node (`viewUnified2+0x480fc0`). The page counter under the tab bar follows the count.
- **Property ids are one lower than on the a6000:** row `0x0` label, `0xA` = 2, `0xB` = 0, `0xD`
  ProcId; option `0x0` label, `0xA` = 0, `0xB` = 2, `0xE` value set, `0xF` value matched (read from
  the stock `SetupDemoMode` lists).
- **Labels:** the installer scans the unpacked `/usr` for every `0x0204xxxx` word, takes string
  resids that no library, binary or layout file holds, and writes the new text over those strings
  in im.elf's private mapping of the mapped `string_<language>.uxc`. "Off" is the stock string.
- **Space** (resolved from `/proc/<pid>/maps` at every boot):
  - code and property lists: libptp.so's zero r-x tail at `+0x1e300` (3328 B);
  - state, nodes and child arrays: libmprdummy.so's rw page tail from `+0x9680` (2432 B), then
    viewUnified2.so's `.bss` tail from `+0x488180` (3712 B). 40 On/Off rows use 5792 B of the two.

A mod reads its row from the state block (`struct mm_state` in `mods_menu.c`): `val[row]` is the
option value the menu last set (stock On/Off: 0 = On, 1 = Off).

## Install (emulator)

Needs the unpacked official 1.10 updater (`A5K_USR` = the `nflasha15` tree), the a5000 emulator
checkout (`A5K_EMU`), clang, `ld.lld` and LLVM binutils (`LLVM_BIN`, `LD_LLD`, `CLANG` if not on
`PATH`). The installer builds the handlers for each boot's addresses.

```sh
# sony-a5000 booted with A5K_SHELL=46310, MENU closed
export A5K_EMU=/path/to/a5000-cfw/packages/emulator A5K_USR=/path/to/nflasha15_unpacked_unpacked
python3 -I mods/a5000/mods_menu/mm_install.py probe        # read-only
python3 -I mods/a5000/mods_menu/mm_install.py install      # the two demo rows
python3 -I mods/a5000/mods_menu/mm_install.py install --mods 38   # 40 rows on 7 pages
python3 -I mods/a5000/mods_menu/mm_install.py status
python3 -I mods/a5000/mods_menu/mm_install.py revert
```

Each region is checked against its expected original bytes, written and read back; a failure rolls
back what was written. `install` saves the region list in `.mm_state/`; `status` and `revert` use
it and refuse another boot (a reboot is already stock).

## Limits

- An unreferenced string is one whose resid is not stored as a 32-bit word in `/usr`. A resid that
  code computes would not be seen. The relabelled strings are listed by `install` and in the receipt.
- The mapped language file decides which strings are free and how long a label may be.
- No tab icon change and no cold-boot loader: both are open.

## Host test

```sh
python3 -m unittest tests.test_a5000_mods_menu -v
```

It checks the data the installer builds (node and property-list layout, page split, the rw
allocator, the install and revert scripts) without firmware or an emulator.

Credits: the method, the installer structure and the handlers come from the a6000 Mods menu
([`../../a6000/mods_menu`](../../a6000/mods_menu/README.md)). The a5000 menu tree, node classes and
emulator are from [Oein/a5000-cfw](https://github.com/Oein/a5000-cfw) (`docs/RE/menu`).
