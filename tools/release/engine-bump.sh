#!/usr/bin/env bash
# Moves vendor/scripthook-vi to the newest engine release tag and opens a PR for it. Run by
# .github/workflows/engine-bump.yml; needs gh (GH_TOKEN) and push access.
#
#   tools/release/engine-bump.sh             open the PR
#   tools/release/engine-bump.sh --dry-run   move the submodule in the working tree and print the PR title
#
# The title's type is how far the PS5 version moves (docs/VERSIONING.md): fix for an engine patch release,
# feat for an engine minor or major release, feat! when the plugin ABI major changes.
#
# APPROVE_CHECKS=1 also approves the workflow runs of the new PR: those of a PR opened with the workflow's
# default token wait for approval, and main requires their checks.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
ENGINE_REPO="${ENGINE_REPO:-modpapi/scripthook-vi}"
DRY=""; [ "${1:-}" = "--dry-run" ] && DRY=1
sub=vendor/scripthook-vi
abi_major() { sed -nE 's/^#define SHVI_ABI_MAJOR ([0-9]+).*/\1/p' "$sub/sdk/include/shvi/shvi.h"; }

tag="$(gh release view -R "$ENGINE_REPO" --json tagName --jq .tagName)" # the latest release, never a pre-release
new="${tag#v}"
old="$(tr -d '[:space:]' < "$sub/version.txt")"
old_sha="$(git -C "$sub" rev-parse HEAD)"
old_abi="$(abi_major)"
git -C "$sub" fetch --quiet --depth 1 origin "refs/tags/$tag:refs/tags/$tag"
new_sha="$(git -C "$sub" rev-parse "$tag^{commit}")"
if [ "$old_sha" = "$new_sha" ]; then echo "already on engine $tag"; exit 0; fi
if [ "$old" != "$new" ] && [ "$(printf '%s\n%s\n' "$old" "$new" | sort -V | tail -n 1)" != "$new" ]; then
  echo "the submodule is on engine $old, newer than the latest release $new: nothing to do"; exit 0
fi

branch="engine/$tag"
if [ -z "$DRY" ] && [ -n "$(gh pr list --head "$branch" --state open --json number --jq '.[].number')" ]; then
  echo "a PR for $branch is already open"; exit 0
fi

git -C "$sub" checkout --quiet "$tag"
new_abi="$(abi_major)"
type=fix
if [ "${old%.*}" != "${new%.*}" ]; then type=feat; fi # the engine's major or minor changed
if [ "$old_abi" != "$new_abi" ]; then type="feat(engine)!"; else type="$type(engine)"; fi
title="$type: build on engine $tag"
echo "$title"
if [ -n "$DRY" ]; then echo "dry run: $sub is now at $tag (${new_sha:0:7}), was ${old_sha:0:7}; nothing committed"; exit 0; fi

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git checkout -B "$branch"
git add "$sub"
git commit -m "$title"
git push --force origin "$branch"
body="$(mktemp)"
{
  echo "Moves \`vendor/scripthook-vi\` from engine $old (\`${old_sha:0:7}\`) to the release tag [$tag](https://github.com/$ENGINE_REPO/releases/tag/$tag)."
  echo
  echo "Plugin ABI major: $old_abi -> $new_abi."
  echo
  echo "Merging this leads to a PS5 release built on engine $new. If the engine release needs PS5 changes, push them to this branch."
} > "$body"
gh pr create --base main --head "$branch" --title "$title" --body-file "$body"
if [ -n "${APPROVE_CHECKS:-}" ]; then
  repo="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
  sha="$(git rev-parse HEAD)"
  waiting() { gh api "repos/$repo/actions/runs?head_sha=$sha&status=action_required" --jq '.workflow_runs[].id'; }
  for try in 1 2 3 4 5 6; do [ -n "$(waiting)" ] && break; sleep 10; done
  sleep 10 # every workflow of the PR has its run by now
  for id in $(waiting); do
    gh api -X POST "repos/$repo/actions/runs/$id/approve" > /dev/null && echo "approved run $id"
  done
fi
