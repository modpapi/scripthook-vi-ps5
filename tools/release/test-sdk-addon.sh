#!/usr/bin/env bash
# The mod author's path, end to end: the engine SDK from vendor/scripthook-vi (as shvi-sdk-<engine> is
# published), the PS5 add-on archive unpacked over it, and a project exactly as `shvi new` writes it,
# built for ps5 (mod image + loader) and for the simulator.
#
#   tools/release/test-sdk-addon.sh <shvi-sdk-ps5-<v>.tar.gz>
# Needs bun, cmake, a host clang (CC/CXX) and PS5_PAYLOAD_SDK.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ADDON="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT

ENGINE="$(tr -d '[:space:]' < "$ROOT/vendor/scripthook-vi/version.txt")"
bun "$ROOT/vendor/scripthook-vi/tools/release/package-sdk.ts" --out "$W/dist" >/dev/null
SDK="$W/sdk"
mkdir -p "$SDK"
tar -xzf "$W/dist/shvi-sdk-$ENGINE.tar.gz" --strip-components=1 -C "$SDK"
tar -xzf "$ADDON" --strip-components=1 -C "$SDK"
echo "SDK: engine $ENGINE + PS5 add-on $(cat "$SDK/PS5_VERSION")"

mkdir -p "$W/mod/src"
cp "$SDK/samples/menu_demo/menu_demo.cpp" "$W/mod/src/main.cpp"
cat > "$W/mod/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.24)
project(my_mod VERSION 0.1.0 LANGUAGES C CXX)
set(SHVI_SDK_DIR "$ENV{SHVI_SDK}" CACHE PATH "ScriptHook VI SDK root (contains sdk/cmake/ShviMod.cmake)")
include("${SHVI_SDK_DIR}/sdk/cmake/ShviMod.cmake")
enable_testing()
shvi_add_mod(my_mod SOURCES src/main.cpp)
shvi_add_ps5_loader()
EOF

echo "== ps5"
cmake -S "$W/mod" -B "$W/b-ps5" -DCMAKE_TOOLCHAIN_FILE="$SDK/sdk/cmake/toolchains/ps5.cmake" \
      -DSHVI_SDK_DIR="$SDK" -DCMAKE_BUILD_TYPE=Release
cmake --build "$W/b-ps5" --parallel
for f in my_mod ScriptHookVI shvi_loader; do
  file "$W/b-ps5/$f.elf" | tee /dev/stderr | grep -q "ELF 64-bit LSB pie executable, x86-64"
done

echo "== sim"
cmake -S "$W/mod" -B "$W/b-sim" -DSHVI_SDK_DIR="$SDK" -DCMAKE_BUILD_TYPE=Release
cmake --build "$W/b-sim" --parallel
ctest --test-dir "$W/b-sim" --output-on-failure
echo "PS5 SDK add-on: ok"
