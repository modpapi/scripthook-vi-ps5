# ScriptHook VI for PS5

This repository contains PS5-specific code and build configuration for ScriptHook VI.

## Structure

- `vendor/scripthook-vi/` - Main ScriptHook VI repository (submodule)
- `platforms/ps5/` - PS5 payload and runtime
- `docs/ps5/` - PS5 documentation and analysis notes
- `tests/ps5/` - PS5-specific tests
- `tools/ps5_natives/` - PS5 native table generation
- `sdk/cmake/toolchains/ps5.cmake` - PS5 CMake toolchain

## Building

```bash
cmake -S . -B build/ps5 -DCMAKE_TOOLCHAIN_FILE=sdk/cmake/toolchains/ps5.cmake
cmake --build build/ps5
```

## Keeping in Sync

### NativeDB
The nativedb is shared between repositories. It's located in `vendor/scripthook-vi/nativedb/`.
To keep it in sync:
- Pull latest changes from the main repo
- NativeDB updates should be committed to the main repo first
- PS5 repo pulls them via submodule updates

### Code Changes
1. If a change affects both repositories:
   - Make the change in the main repo first
   - Update the PS5 submodule reference: `git submodule update --remote`
   - Any PS5-specific changes go in this repo

2. For engine improvements affecting PS5:
   - Submit PR to main repo
   - Merge and tag
   - Update submodule in PS5 repo

## Getting Started

```bash
git clone https://github.com/modpapi/scripthook-vi-ps5.git
cd scripthook-vi-ps5
git submodule update --init --recursive
```

