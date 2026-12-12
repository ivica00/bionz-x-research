#!/bin/bash
# Build the a5000 SD mod loader preload .so, and (optionally) the hook-free test mod.
#   build.sh OUTDIR            -> OUTDIR/mods_loader.so
#   build.sh OUTDIR testmod    -> also OUTDIR/testmod.elf (pack with tools.research.pack_mod_v2)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
mlv2="$repo/tools/native_camera/mlv2"
OUT=$1; WHAT=${2:-so}
if [ -n "${CLANG:-}" ]; then read -r -a CC <<<"$CLANG"; else CC=(clang); fi
LLD=${LD_LLD:-ld.lld}
mkdir -p "$OUT"

# The loader is a glibc-ARM preload .so (loaded by im.elf's own loader), but it imports no libc:
# freestanding, raw syscalls. Target a Linux ARM .so so the ELF is a valid DT_NEEDED-free DSO.
soflags=(--target=arm-linux-gnueabi -march=armv7-a -mfloat-abi=soft -mthumb -Os
         -fPIC -shared -nostdlib -fuse-ld=lld -ffreestanding -fno-stack-protector
         -fomit-frame-pointer -fno-unwind-tables -fno-asynchronous-unwind-tables
         -Wall -Wextra -Werror -I"$mlv2")
"${CC[@]}" "${soflags[@]}" -o "$OUT/mods_loader.so" "$here/loader.c"
echo "mods_loader.so $(wc -c < "$OUT/mods_loader.so" | tr -d ' ') bytes"

if [ "$WHAT" = testmod ]; then
  # Position-independent mod linked at 0, packed later into SMOD v2 with pack_mod_v2. -fpie makes
  # data access PC-relative so the mod runs from the loader's mmap base (not its link address 0);
  # -fno-pic would emit absolute movw/movt and fault at runtime.
  modflags=(--target=armv7a-none-eabi -mthumb -mcpu=cortex-a5 -mfloat-abi=soft -Os
            -ffreestanding -fno-builtin -nostdlib -fpie -fvisibility=hidden -fno-stack-protector
            -fomit-frame-pointer -fno-unwind-tables -fno-asynchronous-unwind-tables
            -Wall -Wextra -Werror)
  "${CC[@]}" "${modflags[@]}" -c "$here/testmod.c" -o "$OUT/testmod.o"
  "$LLD" --build-id=none -T "$mlv2/mod_v2.ld" "$OUT/testmod.o" -o "$OUT/testmod.elf"
  echo "testmod.elf built; pack: python -m tools.research.pack_mod_v2 --elf $OUT/testmod.elf \\"
  echo "  --name 'A5K Test' --on tm_on --off tm_off --bss 4 --auto-on --out A5KTest.mod"
fi
