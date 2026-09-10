#!/usr/bin/env bash
set -euo pipefail
source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-signer-scratch-test.XXXXXXXX)"
trap 'rm -rf -- "$fixture"' EXIT
fail() { echo "error: $*" >&2; exit 1; }
source <(sed -n '/^ensure_signer_scratch_root() {$/,/^}$/p' "$source_root/tool/gf-signer")
source <(sed -n '/^shared_coordination_root() {$/,/^}$/p' "$source_root/tool/gf-signer")
unset GF_SIGNER_REPO_ROOT

git init -q "$fixture/main"
git -C "$fixture/main" -c user.name=Fixture -c user.email=fixture@example.invalid \
  commit --allow-empty -qm fixture
git -C "$fixture/main" worktree add -q -b linked "$fixture/linked"
repo_root="$fixture/linked"
root="$(shared_coordination_root)"
[[ "$root" == "$fixture/main/.git/games-factory/signer" ]]
result="$(mktemp "$repo_root/.gf/locks/.signing-result.XXXXXXXX")"
printf 'retained\n' >"$result"
[[ "$(shared_coordination_root)" == "$root" && "$(<"$result")" == retained ]]
[[ "$(stat -c %a "$repo_root/.gf/locks")" == 700 ]]

for component in .gf .gf/locks; do
  for kind in symlink dangling file; do
    repo_root="$fixture/${component//\//-}-$kind"
    mkdir -p "$(dirname "$repo_root/$component")"
    outside="$repo_root-outside"
    case "$kind" in
      symlink) mkdir "$outside"; ln -s "$outside" "$repo_root/$component" ;;
      dangling) ln -s "$outside" "$repo_root/$component" ;;
      file) printf 'retained\n' >"$repo_root/$component" ;;
    esac
    if (ensure_signer_scratch_root) >"$fixture/error" 2>&1; then
      fail "accepted $kind at $component"
    fi
    grep -Fq 'unsafe signer scratch directory' "$fixture/error"
    [[ ! -d "$outside" || -z "$(ls -A "$outside")" ]]
  done
done
echo 'PASS: shared signer locks initialize safe per-worktree scratch and preserve retries'
