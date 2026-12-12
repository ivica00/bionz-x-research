#!/bin/bash
# Build the a5000 Mods-menu handlers as a flat binary linked for one boot.
#   build.sh OUTDIR CAVE STATE VU2_BASE      (hex)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
OUT=$1 CAVE=$2 STATE=$3 VU=$4
LLVM_BIN=${LLVM_BIN:-}
if [ -n "${CLANG:-}" ]; then read -r -a CC <<<"$CLANG"; else CC=(clang); fi
LLD=${LD_LLD:-ld.lld}
t(){ echo "${LLVM_BIN:+$LLVM_BIN/}$1"; }
for x in llvm-nm llvm-objcopy llvm-objdump; do
  command -v "$(t $x)" >/dev/null || { echo "missing $x (set LLVM_BIN)" >&2; exit 1; }
done
mkdir -p "$OUT"
h(){ printf '0x%x' $(( VU + $1 )); }   # viewUnified2 base + offset (Thumb bit included)
cflags=(--target=armv7a-none-eabi -mthumb -mcpu=cortex-a5 -mfloat-abi=soft
        -Os -ffreestanding -fno-builtin -nostdlib -fno-pic -fno-stack-protector
        -fomit-frame-pointer -fno-unwind-tables -fno-asynchronous-unwind-tables
        -mno-unaligned-access -Wall -Wextra -Werror)
"${CC[@]}" "${cflags[@]}" -I"$here" -c "$here/mods_menu.c" -o "$OUT/mods_menu.o"
"$LLD" --build-id=none -T "$here/payload.ld" \
  --defsym=mm_cave="$CAVE" --defsym=mm_state_addr="$STATE" \
  --defsym=mm_orig_get="$(h 0x1944ef)" --defsym=mm_orig_gray="$(h 0x19442b)" \
  --defsym=mm_orig_vgray="$(h 0x194413)" --defsym=mm_orig_inval="$(h 0x1943d3)" \
  --defsym=mm_orig_set="$(h 0x1943a3)" \
  "$OUT/mods_menu.o" -o "$OUT/payload.elf"
if "$(t llvm-nm)" "$OUT/payload.elf" | grep -E ' [Uu] |memcpy|memset|__aeabi'; then
  echo "unexpected undefined symbol or runtime helper" >&2; exit 1
fi
"$(t llvm-objcopy)" -O binary --only-section=.text "$OUT/payload.elf" "$OUT/payload.bin"
"$(t llvm-nm)" -n "$OUT/payload.elf" > "$OUT/payload.sym"
"$(t llvm-objdump)" -d --triple=thumbv7 "$OUT/payload.elf" > "$OUT/payload.dis"
echo "payload $(wc -c < "$OUT/payload.bin" | tr -d ' ') bytes at $CAVE"
