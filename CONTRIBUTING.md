# Contribute to ScriptHook VI for PS5

This repository follows the rules of the engine repository. Read
[its CONTRIBUTING.md](https://github.com/modpapi/scripthook-vi/blob/main/CONTRIBUTING.md) first: the license of
your contribution, the project rules (research and education, story mode and offline only, no game files, no
Sony SDK material) and how to send a pull request are the same here.

## Which repository

| Your change is in | Send it to |
|---|---|
| The PS5 loader payload, the PS5 runtime, the PS5 toolchain, PS5 signatures and native table | this repository |
| The plugin ABI (`shvi.h`), the SDK headers, the portable engine, NativeDB, the simulator | [modpapi/scripthook-vi](https://github.com/modpapi/scripthook-vi) |
| The `shvi` command line, its templates, the website | [modpapi/shvi](https://github.com/modpapi/shvi) |

Do not change files under `vendor/scripthook-vi` in a pull request here. That folder is the engine repository.

## A change that needs both the engine and the PS5 port

The engine comes first:

1. Send the engine part to modpapi/scripthook-vi. Wait until it is merged and released.
2. `engine-bump.yml` opens a `build on engine vX.Y.Z` PR here. Add the PS5 part to that PR, or send it after
   that PR is merged.

A PR here cannot depend on engine code that has no release: CI refuses a submodule that is not at an engine
release tag (see [docs/VERSIONING.md](docs/VERSIONING.md#the-engine-pin)). You may open a draft PR against an
engine branch to show a design; it stays red until the engine release exists.

## Pull request title

PRs are squash-merged and the title becomes the commit. `pr-title.yml` checks it:

```
<type>(<scope>): <what changes, lowercase, no full stop>

fix(loader): retry the game lookup while the title starts
feat(runtime): draw images in the GPU overlay
```

Scopes: `loader`, `runtime`, `sdk`, `natives`, `engine`, `tools`, `release`, `deps`. The title decides the next
version. Do not change `version.txt`, `CMakeLists.txt`'s version or `CHANGELOG.md`.

## Tests

- Run the host tests: `cmake -S . -B build/host && cmake --build build/host && ctest --test-dir build/host`.
- In the PR, say what you ran on a console: the firmware, the game version (for example 01.002.001) and what
  you saw. Say so when you could not test on hardware.
- A change to a signature or to the native table must keep `tests/ps5/resolve_tests.cpp` passing for every
  supported game build.
