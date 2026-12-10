#!/bin/sh
# Assembles every source at its load address and runs the R3000 load-delay check.
# Needs GNU binutils for mipsel (mipsel-linux-gnu-as/ld/objcopy/objdump) and python3.
# Output: build/*.bin (raw code). The cheat file in cheats/ already contains these words;
# this script is for checking or changing the code.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
asm() { f=$1; a=$2; shift 2
  mipsel-linux-gnu-as -mips1 "$@" -o build/$f.o src/$f.s
  mipsel-linux-gnu-ld -Ttext=$a -o build/$f.elf build/$f.o 2>/dev/null
  mipsel-linux-gnu-objcopy -O binary -j .text build/$f.elf build/$f.bin
  python3 tools/ldcheck.py build/$f.elf >/dev/null
  printf '%-7s %s  %5d bytes\n' $f $a $(wc -c < build/$f.bin); }
asm interp 0x8000DC00
asm tail   0x8000D8C0
asm drift  0x8000D900
asm chase  0x8000DA60
asm ai     0x8000DB20
asm gate   0x8000DF50 --defsym FIRST=0x3C18800B   # first word of lane.s
asm pass   0x801F0400
PRM=$(mipsel-linux-gnu-nm build/pass.elf | awk '/ prm$/{print "0x"$1}')
ARC=$(mipsel-linux-gnu-nm build/pass.elf | awk '/ arc$/{print "0x"$1}')
asm lane   0x801F0000 --defsym PRM=$PRM --defsym ARC=$ARC
asm hcam   0x801F1100
echo "all load-delay checks passed"
