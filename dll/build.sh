#!/bin/sh
# Builds WoWTranslate.dll. Needs MinGW-w64 (Debian/Ubuntu: g++-mingw-w64-i686).
set -e
cd "$(dirname "$0")"
T=i686-w64-mingw32
OUT=${1:-WoWTranslate.dll}
FLAGS="-Os -march=i686 -mstackrealign -Wall -Wextra -DWINVER=0x0601 -D_WIN32_WINNT=0x0601 -ffunction-sections -fdata-sections"
O=$(mktemp -d)
for f in buffer hook trampoline hde/hde32; do
    $T-gcc $FLAGS -w -c minhook/$f.c -o "$O/$(basename $f).o"
done
$T-g++ $FLAGS -std=c++17 -c WoWTranslate.cpp -o "$O/main.o"
$T-g++ -shared -static -s -o "$OUT" "$O"/*.o -lwinhttp \
    -Wl,--gc-sections,--exclude-all-symbols,--dynamicbase,--nxcompat,--no-insert-timestamp
rm -r "$O"
