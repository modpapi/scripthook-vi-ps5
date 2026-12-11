#!/usr/bin/env bash
# Packages a PS5 release from the console build's ELFs:
#
#   scripthook-vi-<v>-ps5.zip     for players: ScriptHookVI.elf, mods/<sample>.elf, INSTALL.txt, LICENSE.txt
#                                 (the layout `shvi install --layer ps5` reads)
#   shvi-sdk-ps5-<v>.tar.gz/.zip  for mod authors: the PS5 add-on, unpacked over shvi-sdk-<engine version>
#                                 (sdk/cmake/ShviModPs5.cmake, sdk/cmake/toolchains/ps5.cmake,
#                                 platforms/ps5/{runtime,payload}, runtime/ps5/*.elf)
#
#   tools/release/package.sh --version 0.1.0 --elfs build/ps5 --out dist
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="" ELFS="" OUT="$ROOT/dist"
while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --elfs) ELFS="$(cd "$2" && pwd)"; shift 2 ;;
    --out) mkdir -p "$2"; OUT="$(cd "$2" && pwd)"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[ -n "$VERSION" ] || { echo "--version is required" >&2; exit 2; }
[ -n "$ELFS" ] || { echo "--elfs <dir with ScriptHookVI.elf> is required" >&2; exit 2; }
for f in ScriptHookVI.elf shvi_loader.elf; do
  [ -f "$ELFS/$f" ] || { echo "$ELFS/$f missing (build with the ps5 toolchain first)" >&2; exit 1; }
done
ENGINE="$(tr -d '[:space:]' < "$ROOT/vendor/scripthook-vi/version.txt")"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

# zipdir <zip> <dir>: the contents of <dir> at the zip root.
zipdir() {
  rm -f "$1"
  if command -v zip >/dev/null; then (cd "$2" && zip -qr -X "$1" .)
  else (cd "$2" && python3 -m zipfile -c "$1" $(ls -A)); fi
}

# ---- player zip
p="$STAGE/player"
mkdir -p "$p/mods"
cp "$ELFS/ScriptHookVI.elf" "$p/"
n=0
for f in "$ELFS"/*.elf; do
  case "$(basename "$f")" in shvi_*|ScriptHookVI.elf) ;; *) cp "$f" "$p/mods/"; n=$((n + 1)) ;; esac
done
[ "$n" -gt 0 ] || { echo "no mod images (<mod>.elf) in $ELFS" >&2; exit 1; }
sed -e "s/@VERSION@/$VERSION/g" -e "s/@ENGINE@/$ENGINE/g" "$ROOT/tools/release/INSTALL.txt" > "$p/INSTALL.txt"
cp "$ROOT/LICENSE" "$p/LICENSE.txt"
zipdir "$OUT/scripthook-vi-$VERSION-ps5.zip" "$p"
echo "scripthook-vi-$VERSION-ps5.zip: $(find "$p" -type f | wc -l) files ($n mod images)"

# ---- SDK add-on
name="shvi-sdk-ps5-$VERSION"
s="$STAGE/$name"
mkdir -p "$s/sdk/cmake/toolchains" "$s/platforms/ps5" "$s/runtime/ps5"
cp "$ROOT/sdk/cmake/ShviModPs5.cmake" "$s/sdk/cmake/"
cp "$ROOT/sdk/cmake/toolchains/ps5.cmake" "$s/sdk/cmake/toolchains/"
cp -r "$ROOT/platforms/ps5/runtime" "$ROOT/platforms/ps5/payload" "$ROOT/platforms/ps5/README.md" "$s/platforms/ps5/"
cp "$ELFS/ScriptHookVI.elf" "$ELFS/shvi_loader.elf" "$s/runtime/ps5/"
echo "$VERSION" > "$s/PS5_VERSION"
echo "$ENGINE" > "$s/PS5_ENGINE_VERSION"
cat > "$s/README-PS5.txt" <<EOF
ScriptHook VI PS5 SDK add-on $VERSION (engine $ENGINE)

Unpack this over shvi-sdk-$ENGINE (https://github.com/modpapi/scripthook-vi/releases/tag/v$ENGINE) so both
share one folder, then build a mod with the PS5 toolchain:

  cmake -S . -B build/ps5 -DCMAKE_TOOLCHAIN_FILE=<sdk>/sdk/cmake/toolchains/ps5.cmake -DSHVI_SDK_DIR=<sdk>
  cmake --build build/ps5

Needs the open-source ps5-payload-sdk (PS5_PAYLOAD_SDK; shvi doctor --install-ps5-sdk), Linux or WSL.
runtime/ps5/ScriptHookVI.elf is the prebuilt loader to send to the console (port 9021).
EOF
(cd "$STAGE" && tar -czf "$OUT/$name.tar.gz" "$name")
rm -f "$OUT/$name.zip"
if command -v zip >/dev/null; then (cd "$STAGE" && zip -qr -X "$OUT/$name.zip" "$name")
else (cd "$STAGE" && python3 -m zipfile -c "$OUT/$name.zip" "$name"); fi
echo "$name: $(find "$s" -type f | wc -l) files"
