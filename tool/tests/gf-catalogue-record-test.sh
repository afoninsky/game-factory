#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
output="$(mktemp /tmp/gf-catalogue-record-deprecation.XXXXXXXX)"
trap 'rm -f -- "$output"' EXIT

if "$repo_root/tool/gf-catalogue-record" bind test-game >"$output" 2>&1; then
  echo "deprecated gf-catalogue-record unexpectedly succeeded" >&2
  exit 1
fi
grep -Fq 'gf-catalogue-record is deprecated' "$output"
grep -Fq 'game-catalogue publish .gf/artifacts/<game>/<source-sha256>' "$output"

echo "gf catalogue record deprecation test passed"
