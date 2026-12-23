#!/bin/sh
# Builds the release zip from the last commit (uncommitted changes are left out).
#   sh scripts/package.sh [folder]     folder/WoWTranslate-v<version>.zip (default: out)
#   sh scripts/package.sh --version    the version in WoWTranslate.toc
#   sh scripts/package.sh --notes      that version's section of CHANGELOG.md
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: *\([0-9][0-9.]*\).*/\1/p' WoWTranslate.toc)
[ -n "$version" ] || { echo "No version in WoWTranslate.toc" >&2; exit 1; }

notes() {
  awk -v v="$version" '/^## / { on = ($2 == v); next } on' CHANGELOG.md
}

case "${1:-}" in
  --version) echo "$version"; exit ;;
  --notes) notes; exit ;;
esac

[ -n "$(notes | tr -d '[:space:]')" ] || { echo "CHANGELOG.md has no section \"## $version\"" >&2; exit 1; }
[ -f dll/WoWTranslate.dll ] || { echo "dll/WoWTranslate.dll is missing" >&2; exit 1; }
# the DLL of version 2 had an Azure key inside: never ship that one again
if LC_ALL=C grep -qai 'microsofttranslator' dll/WoWTranslate.dll; then
  echo "dll/WoWTranslate.dll is the old one with Azure in it" >&2; exit 1
fi

out=${1:-out}
mkdir -p "$out"
out=$(cd "$out" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
git archive --format=tar --prefix=Interface/AddOns/WoWTranslate/ HEAD | tar -x -C "$stage"
cp dll/WoWTranslate.dll "$stage/WoWTranslate.dll"
cp dll/minhook/LICENSE.txt "$stage/Interface/AddOns/WoWTranslate/LICENSE-MinHook.txt"
rm -f "$out/WoWTranslate-v$version.zip"
(cd "$stage" && zip -qr "$out/WoWTranslate-v$version.zip" WoWTranslate.dll Interface)
echo "$out/WoWTranslate-v$version.zip"
