# Versioning and releases

The PS5 port has its own version, separate from the engine's. Versions are made automatically, the same way
as in [modpapi/scripthook-vi](https://github.com/modpapi/scripthook-vi/blob/main/docs/VERSIONING.md): you write
[Conventional Commits](https://www.conventionalcommits.org/) PR titles, release-please works out the next version
and the changelog, and a maintainer releases by merging the release PR. Nobody edits a version number or
`CHANGELOG.md` by hand.

## What has a version

| Version | Where | Who changes it |
|---|---|---|
| **PS5 release** `X.Y.Z` | `version.txt`, `project(VERSION)` in `CMakeLists.txt` | The release PR only. `release.yml` refuses to publish when they disagree. |
| **Engine** | the `vendor/scripthook-vi` submodule, always at an engine release tag `vX.Y.Z` | The `build on engine vX.Y.Z` PRs that `engine-bump.yml` opens, or you |
| **Plugin ABI** | `SHVI_ABI_MAJOR` / `SHVI_ABI_MINOR` in the engine's `sdk/include/shvi/shvi.h` | The engine repository |
| **Game build** | `games/gta6/builds.json` | Not a version of ours. A supported game build is a feature (see [Game builds](#game-builds)). |

Every release says which engine it was built on: in its notes, and in `PS5_ENGINE_VERSION` inside
`shvi-sdk-ps5-<v>`. Mod authors unpack that add-on over the matching `shvi-sdk-<engine>`.

## Which number goes up

Semantic Versioning; until 1.0.0 a breaking change raises the minor number.

| Change | PR title | Before 1.0 | From 1.0 |
|---|---|---|---|
| Players or mod authors must change something (install layout, file names, a PS5 SDK function) | `feat(scope)!: ...` | 0.**Y**.0 | **X**.0.0 |
| New feature, newly supported game build, new hook or draw path | `feat(scope): ...` | 0.**Y**.0 | X.**Y**.0 |
| Bug fix, crash fix, a newer engine patch release | `fix(scope): ...` | 0.Y.**Z** | X.Y.**Z** |
| Faster with no behaviour change | `perf(scope): ...` | 0.Y.**Z** | X.Y.**Z** |
| Docs, tests, refactoring, CI, build scripts | `docs:` `test:` `refactor:` `ci:` `build:` `chore:` | no release | no release |

## The engine pin

The submodule points at an engine release tag and nothing else. Between two engine releases, the engine's
`version.txt` still names the older one, so a PS5 release built on such a commit would tell mod authors to use
an engine SDK that lacks what it needs. `tools/release/engine-version.sh` checks the pin against the engine's
tags; CI and the packaging scripts run it. For a local build against an engine branch, set
`SHVI_ALLOW_UNRELEASED_ENGINE=1`.

`engine-bump.yml` looks for a newer engine release every six hours (or run it by hand) and opens the PR. Its
title follows the engine's version change:

| Engine release | PR title | PS5 release |
|---|---|---|
| Patch (`0.3.1` to `0.3.2`) | `fix(engine): build on engine v0.3.2` | patch |
| Minor or major (`0.3.2` to `0.4.0`) | `feat(engine): build on engine v0.4.0` | minor |
| New plugin ABI major | `feat(engine)!: build on engine v1.0.0` | breaking |

To move the pin by hand: `git -C vendor/scripthook-vi fetch --tags && git -C vendor/scripthook-vi checkout vX.Y.Z`,
then commit `vendor/scripthook-vi`.

Scopes: `loader` (platforms/ps5/payload), `runtime` (platforms/ps5/runtime), `sdk` (sdk/cmake), `natives`,
`engine` (the submodule), `tools`, `release`, `deps`. `pr-title.yml` checks the title.

## Game builds

`games/gta6/builds.json` lists every game build the PS5 port knows, the same way as the engine's registry. A
build's `id` is `ps5-<title version>`, for example `ps5-01.002.001`; the title version is the one the console
shows for the game. Use the id in issues, PR descriptions and release notes.

| `status` | Meaning |
|---|---|
| `supported` | Mods run on this build. We test releases on it on a console. |
| `experimental` | It starts, but not everything is checked. Say so in the release notes. |
| `dropped` | No longer supported. Keep the entry so that old reports stay readable. |

- One release supports several builds; there are no branches per game version.
- Adding a build is `feat(runtime): ...`. Fixing an offset or a signature is `fix(...)`. Setting a build to
  `dropped` is breaking: `feat(runtime)!: ...`.
- A PR that changes an offset or a signature says which builds it was run on. CI has no console and no game
  files, so it cannot check this for you.

Every release carries `shvi-release.json`: the PS5 version, the engine release it is built on, the plugin ABI, the
builds that are not `dropped`, and the name, size and SHA-256 of each package. CI runs
`bun tools/release/release-manifest.ts --check` on the registry and writes a manifest from the packages it builds.

## How a release happens

1. PRs are squash-merged into `main` with their title as the commit message.
2. `release.yml` keeps a `chore: release vX.Y.Z` PR up to date: it bumps `version.txt` and `CMakeLists.txt` and
   adds the `## [X.Y.Z]` section to `CHANGELOG.md`.
3. Merging it runs `release.yml` on the merge commit: CI (host tests on Linux and Windows, the console build, the
   packages, a `shvi new` project built against the packaged SDK add-on), then it tags `vX.Y.Z` and publishes:

   | Asset | For |
   |---|---|
   | `scripthook-vi-<v>-ps5.zip` | players: `ScriptHookVI.elf`, `mods/*.elf`, `INSTALL.txt` (what `shvi install --layer ps5` downloads) |
   | `shvi-sdk-ps5-<v>.tar.gz`, `.zip` | mod authors: the PS5 add-on for `shvi-sdk-<engine>` |
   | `ScriptHookVI.elf`, `shvi_loader.elf` | the loader payloads on their own |
   | `SHA256SUMS.txt` | checksums the CLI verifies |
   | `shvi-release.json` | tools: the engine release, plugin ABI, game builds and the SHA-256 of each package |

Pushing a `v*` tag by hand, or running `release` from the Actions tab, publishes (or re-publishes) the version
in the tree.

Repository settings: Actions must be allowed to create pull requests. A PR opened by a workflow with the default
token starts no workflows, so the `release` and `engine-bump` workflows start `ci` and `pr-title` on the PR's
branch themselves; the required checks then appear on the PR. With a `RELEASE_PLEASE_TOKEN` secret (fine-grained
PAT, contents + pull requests write) the PRs are opened with it and the checks start the usual way.
