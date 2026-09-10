#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-worktree-sync-test.XXXXXXXX)"
trap 'rm -r -- "$fixture"' EXIT
primary="$fixture/primary"
linked="$fixture/game-worktree"
mkdir -p "$primary/tool" "$primary/games/test-game" "$primary/framework" "$primary/config"
cp "$repo_root/tool/gf-worktree-sync" "$primary/tool/"
printf '.gf/\n' >"$primary/.gitignore"
printf 'version: 0.1.0+1\n' >"$primary/games/test-game/pubspec.yaml"
printf 'original tool\n' >"$primary/tool/example"
printf 'preserved runtime\n' >"$primary/framework/runtime"
printf 'preserved config\n' >"$primary/config/runner"
git -C "$primary" init -q -b main
git -C "$primary" config user.email fixture@example.test
git -C "$primary" config user.name Fixture
git -C "$primary" add .
git -C "$primary" commit -qm initial
git -C "$primary" worktree add -qb game "$linked"
# The current integration task branch can contain fixes not yet merged to main.
git -C "$primary" checkout -qb tooling-fixes
mkdir -p "$linked/.gf"
printf 'test-game\n' >"$linked/.gf/worktree-game"
printf 'retained evidence\n' >"$linked/.gf/evidence"
printf 'next tool\n' >"$primary/tool/example"
printf 'new tool\n' >"$primary/tool/new"
printf 'changed runtime\n' >"$primary/framework/runtime"
printf 'changed config\n' >"$primary/config/runner"
git -C "$primary" add .
git -C "$primary" commit -qm 'change shared tool and runtime'
source_sha="$(git -C "$primary" rev-parse HEAD)"
printf 'uncommitted source must not be copied\n' >"$primary/tool/example"

# Unrelated staged and unstaged game changes survive a scoped conventional commit.
printf 'version: 0.1.1+2\n' >"$linked/games/test-game/pubspec.yaml"
git -C "$linked" add games/test-game/pubspec.yaml
printf 'owner game change\n' >"$linked/games/test-game/local-note"
"$primary/tool/gf-worktree-sync" test-game --json >"$fixture/first.json"
jq -e --arg source "$source_sha" '.ok and .changed and .changedPaths==2 and .sourceCommit==$source' "$fixture/first.json" >/dev/null
[[ "$(<"$linked/tool/example")" == 'next tool' ]]
[[ "$(<"$linked/framework/runtime")" == 'preserved runtime' ]]
[[ "$(<"$linked/config/runner")" == 'preserved config' ]]
[[ "$(<"$linked/.gf/evidence")" == 'retained evidence' ]]
[[ "$(git -C "$linked" diff --cached --name-only)" == games/test-game/pubspec.yaml ]]
[[ "$(git -C "$linked" show HEAD:games/test-game/pubspec.yaml)" == 'version: 0.1.0+1' ]]
first_commit="$(git -C "$linked" rev-parse HEAD)"
"$primary/tool/gf-worktree-sync" test-game --json >"$fixture/retry.json"
jq -e --arg commit "$first_commit" '.ok and (.changed|not) and .commit==$commit' "$fixture/retry.json" >/dev/null

# A later source revision uses the recorded sync baseline and handles deletion.
printf 'third tool\n' >"$primary/tool/example"
git -C "$primary" rm -q tool/new
git -C "$primary" add tool/example
git -C "$primary" commit -qm 'follow-up tooling'
"$primary/tool/gf-worktree-sync" test-game --json >"$fixture/second.json"
[[ "$(<"$linked/tool/example")" == 'third tool' && ! -e "$linked/tool/new" ]]
if "$primary/tool/gf-worktree-sync" test-game --source-ref "$source_sha" >"$fixture/error" 2>&1; then
  echo 'expected downgrade rejection' >&2; exit 1
fi
grep -q 'downgrade or diverge' "$fixture/error"

# Dirty overlap and branch-local committed tooling changes both fail before writing.
printf 'fourth tool\n' >"$primary/tool/example"
git -C "$primary" add tool/example
git -C "$primary" commit -qm 'another tooling update'
printf 'local tool change\n' >"$linked/tool/example"
before="$(git -C "$linked" rev-parse HEAD)"
if "$primary/tool/gf-worktree-sync" test-game >"$fixture/error" 2>&1; then
  echo 'expected dirty overlap rejection' >&2; exit 1
fi
grep -q 'uncommitted changes overlap' "$fixture/error"
[[ "$(<"$linked/tool/example")" == 'local tool change' && "$(git -C "$linked" rev-parse HEAD)" == "$before" ]]
git -C "$linked" add tool/example
git -C "$linked" commit -qm 'game tooling change' --only tool/example
if "$primary/tool/gf-worktree-sync" test-game >"$fixture/error" 2>&1; then
  echo 'expected committed divergence rejection' >&2; exit 1
fi
grep -q 'committed worktree tooling diverges at tool/example' "$fixture/error"

# Ambiguity is explicit; selecting another game or the integration worktree fails.
other="$fixture/other-game-worktree"
git -C "$primary" worktree add -qb other "$other"
mkdir -p "$other/.gf"
printf 'test-game\n' >"$other/.gf/worktree-game"
if "$primary/tool/gf-worktree-sync" test-game >"$fixture/error" 2>&1; then
  echo 'expected ambiguity rejection' >&2; exit 1
fi
grep -q 'multiple worktrees' "$fixture/error"
"$primary/tool/gf-worktree-sync" test-game --worktree "$other" --json | jq -e '.ok and (.changed|not)' >/dev/null
if "$primary/tool/gf-worktree-sync" test-game --worktree "$primary" >"$fixture/error" 2>&1; then
  echo 'expected primary rejection' >&2; exit 1
fi
grep -q 'registered linked worktree' "$fixture/error"
if "$primary/tool/gf-worktree-sync" missing-game --worktree "$other" >"$fixture/error" 2>&1; then
  echo 'expected binding rejection' >&2; exit 1
fi

# An untracked file at a newly introduced path must not be overwritten.
printf 'shared new file\n' >"$primary/tool/new-again"
git -C "$primary" add tool/new-again
git -C "$primary" commit -qm 'new tooling path'
printf 'owner untracked file\n' >"$other/tool/new-again"
if "$primary/tool/gf-worktree-sync" test-game --worktree "$other" >"$fixture/error" 2>&1; then
  echo 'expected untracked collision rejection' >&2; exit 1
fi
grep -q 'untracked destination collision' "$fixture/error"
[[ "$(<"$other/tool/new-again")" == 'owner untracked file' ]]
printf 'tool/new-again\n' >>"$primary/.git/info/exclude"
if "$primary/tool/gf-worktree-sync" test-game --worktree "$other" >"$fixture/error" 2>&1; then
  echo 'expected ignored collision rejection' >&2; exit 1
fi
grep -q 'untracked destination collision' "$fixture/error"
printf 'gf-worktree-sync tests passed\n'
