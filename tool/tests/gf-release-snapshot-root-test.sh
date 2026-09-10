#!/usr/bin/env bash
set -euo pipefail
source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-snapshot-root-test.XXXXXXXX)"
trap 'rm -rf -- "$fixture"' EXIT
fail() { echo "error: $*" >&2; exit 1; }
source <(sed -n '/^ensure_release_snapshot_root() {/,/^}/p' "$source_root/tool/gf-release")

repo_root="$fixture/fresh"
release_root="$repo_root/.gf/releases"
mkdir "$repo_root"
ensure_release_snapshot_root test-game 3
[[ -d "$release_root/test-game/3" ]]
printf 'retained\n' > "$release_root/test-game/3/evidence"
ensure_release_snapshot_root test-game 3
[[ "$(<"$release_root/test-game/3/evidence")" == retained ]]

for component in .gf .gf/releases .gf/releases/test-game .gf/releases/test-game/3; do
  for kind in symlink dangling file; do
    repo_root="$fixture/case-${component//\//-}-$kind"
    release_root="$repo_root/.gf/releases"
    mkdir -p "$(dirname "$repo_root/$component")"
    outside="$fixture/outside-${component//\//-}-$kind"
    case "$kind" in
      symlink) mkdir "$outside"; ln -s "$outside" "$repo_root/$component" ;;
      dangling) ln -s "$outside" "$repo_root/$component" ;;
      file) printf 'retained\n' > "$repo_root/$component" ;;
    esac
    if (ensure_release_snapshot_root test-game 3) >"$fixture/error" 2>&1; then
      fail "snapshot root accepted $kind at $component"
    fi
    grep -Fq 'unsafe or noncanonical' "$fixture/error"
    [[ ! -d "$outside" || -z "$(ls -A "$outside")" ]]
  done
done
echo 'gf snapshot root creation and ancestor safety tests passed'
