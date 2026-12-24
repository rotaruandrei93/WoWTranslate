#!/bin/sh
# Syntax check of every Lua file, then each tests/*_test.lua in its own process.
# Exit code is non-zero on any failure. Usage: sh tests/run.sh
set -u
cd "$(dirname "$0")/.."
LUA=${LUA:-lua5.1}
LUAC=${LUAC:-luac5.1}
status=0

echo "Syntax check"
for f in Core/*.lua Data/*.lua UI/*.lua; do
  $LUAC -p "$f" || status=1
  iconv -f UTF-8 -t UTF-8 "$f" >/dev/null 2>&1 || { echo "  FAIL $f is not valid UTF-8"; status=1; }
  # the game's Lua (5.0) allows a function 32 upvalues, Lua 5.1 allows 60
  over=$($LUAC -o /dev/null -l -l "$f" 2>/dev/null | awk '
    /^(main|function) </ { h = $2 }
    / upvalues?, / { n = split($0, a, ","); for (i = 1; i <= n; i++) if (a[i] ~ /upvalue/) { gsub(/[^0-9]/, "", a[i]); if (a[i] + 0 > 32) print h " has " a[i] } }')
  [ -z "$over" ] || { echo "  FAIL $f: more than 32 upvalues (the game's limit): $over"; status=1; }
done
# every file the game is told to load exists
for f in $(tr -d '\r' < WoWTranslate.toc | tr '\\' / | grep -v '^#'); do
  [ -f "$f" ] || { echo "  FAIL WoWTranslate.toc lists $f, which is missing"; status=1; }
done
# and the game is told about every file
for f in Core/*.lua Data/*.lua UI/*.lua; do
  tr -d '\r' < WoWTranslate.toc | tr '\\' / | grep -qxF "$f" || { echo "  FAIL $f is not in WoWTranslate.toc"; status=1; }
done
[ $status -eq 0 ] && echo "  ok   all files"

for t in tests/*_test.lua; do
  [ -f "$t" ] || continue
  echo "$t"
  $LUA "$t" || status=1
done
exit $status
