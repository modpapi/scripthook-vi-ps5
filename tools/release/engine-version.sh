#!/usr/bin/env bash
# Prints the engine release this tree is built on, and refuses when vendor/scripthook-vi is not exactly at
# that release's tag.
#
# The submodule must point at an engine release tag (vX.Y.Z), never at a commit between releases: there the
# engine's version.txt still names the previous release, so the packages would name an engine SDK that lacks
# what they need. The tag is checked against the engine remote, so it works in the shallow submodule clone
# that actions/checkout makes.
#
#   tools/release/engine-version.sh              -> 0.3.1
#   SHVI_ALLOW_UNRELEASED_ENGINE=1 ...           local builds against an engine branch: warns instead of failing
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SUB="$ROOT/vendor/scripthook-vi"
[ -f "$SUB/version.txt" ] || { echo "vendor/scripthook-vi is empty: run git submodule update --init" >&2; exit 1; }
version="$(tr -d '[:space:]' < "$SUB/version.txt")"
head="$(git -C "$SUB" rev-parse HEAD)"
# A lightweight tag lists its commit; an annotated tag lists the tag object and then the commit as v<x>^{}.
tagged="$(git -C "$SUB" ls-remote --tags origin "refs/tags/v$version" "refs/tags/v$version^{}" | tail -n 1 | cut -f1)"
if [ "$head" != "$tagged" ]; then
  msg="vendor/scripthook-vi is at ${head:0:7}, which is not the engine release tag v$version (${tagged:0:7}). Pin a release tag: git -C vendor/scripthook-vi checkout v<x.y.z>"
  if [ "${SHVI_ALLOW_UNRELEASED_ENGINE:-}" = 1 ]; then echo "warning: $msg" >&2
  else echo "error: $msg" >&2; exit 1; fi
fi
echo "$version"
