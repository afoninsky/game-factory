#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
output="$(mktemp /tmp/gf-routing-test.XXXXXXXX)"
trap 'rm -f -- "$output"' EXIT

if GF_EXECUTION=local "$repo_root/tool/gf" analyze endless-blocks \
  >"$output" 2>&1; then
  echo 'heavy command accepted the disabled local-execution override' >&2
  exit 1
fi
grep -Fq 'heavy commands must use the Kubernetes runner' "$output" || {
  echo 'local-execution override did not fail at the routing boundary' >&2
  cat "$output" >&2
  exit 1
}

echo 'gf Kubernetes routing tests passed'
