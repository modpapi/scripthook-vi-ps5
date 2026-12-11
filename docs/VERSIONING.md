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
| **Engine** | the `vendor/scripthook-vi` submodule commit (its `version.txt` is the engine release) | Dependabot's `fix(engine): bump vendor/scripthook-vi ...` PRs, or you |
| **Plugin ABI** | `SHVI_ABI_MAJOR` / `SHVI_ABI_MINOR` in the engine's `sdk/include/shvi/shvi.h` | The engine repository |

Every release says which engine it was built on: in its notes, and in `PS5_ENGINE_VERSION` inside
`shvi-sdk-ps5-<v>`. Mod authors unpack that add-on over the matching `shvi-sdk-<engine>`.

## Which number goes up

Semantic Versioning; until 1.0.0 a breaking change raises the minor number.

| Change | PR title | Before 1.0 | From 1.0 |
|---|---|---|---|
| Players or mod authors must change something (install layout, file names, a PS5 SDK function) | `feat(scope)!: ...` | 0.**Y**.0 | **X**.0.0 |
| New feature, newly supported game build, new hook or draw path | `feat(scope): ...` | 0.**Y**.0 | X.**Y**.0 |
| Bug fix, crash fix, a newer engine (submodule bump) | `fix(scope): ...` | 0.Y.**Z** | X.Y.**Z** |
| Faster with no behaviour change | `perf(scope): ...` | 0.Y.**Z** | X.Y.**Z** |
| Docs, tests, refactoring, CI, build scripts | `docs:` `test:` `refactor:` `ci:` `build:` `chore:` | no release | no release |

An engine bump that brings a breaking engine change (a new ABI major) is retitled `feat(engine)!: ...`.

Scopes: `loader` (platforms/ps5/payload), `runtime` (platforms/ps5/runtime), `sdk` (sdk/cmake), `natives`,
`engine` (the submodule), `tools`, `release`, `deps`. `pr-title.yml` checks the title.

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

Pushing a `v*` tag by hand, or running `release` from the Actions tab, publishes (or re-publishes) the version
in the tree.

Repository settings: Actions must be allowed to create pull requests. An optional `RELEASE_PLEASE_TOKEN` secret
(fine-grained PAT, contents + pull requests write) makes the release PR run the CI checks too.
