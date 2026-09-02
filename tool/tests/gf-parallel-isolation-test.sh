#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/games-factory-parallel-test.XXXXXXXX)"
trap 'rm -rf -- "$test_root"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_fails() {
  local expected="$1"
  shift
  local output status
  set +e
  output="$("$@" 2>&1)"
  status=$?
  set -e
  ((status != 0)) || fail "command unexpectedly succeeded: $*"
  grep -Fq "$expected" <<<"$output" ||
    fail "failure did not contain '$expected': $output"
}

rendered="$test_root/runner.yaml"
kubectl kustomize "$repo_root/tools/k8s" > "$rendered"
[[ "$(grep -Ec '^kind: StatefulSet$' "$rendered")" == 1 ]] ||
  fail "runner pool StatefulSet is missing"
grep -Fq 'replicas: 3' "$rendered" || fail "runner pool is not three-way"
grep -Fq 'requiredDuringSchedulingIgnoredDuringExecution:' "$rendered" ||
  fail "runner pool does not require node isolation"
grep -Fq 'app.kubernetes.io/component: isolated-runner-pool' "$rendered" ||
  fail "runner pool isolation label is missing"
grep -Fq 'accessModes:' "$repo_root/tools/k8s/runner-pool.yaml" &&
  grep -Fq 'ReadWriteOnce' "$repo_root/tools/k8s/runner-pool.yaml" ||
  fail "each runner does not own an RWO cache"

! grep -Fq '/cache/locks/games-factory.lock' "$repo_root/tool/gf-k8s" ||
  fail "global runner serialization returned"
grep -Fq 'lease_runner_pod pod' "$repo_root/tool/gf-k8s" ||
  fail "remote execution does not lease an isolated runner"
! grep -Fq 'local output_name="$1" timeout deadline root pod ' \
  "$repo_root/tool/gf-k8s" ||
  fail "runner leasing shadows the caller's output variable"

grep -Fq -- '- ReadWriteMany' \
  "$repo_root/tools/k8s/runtime-16k/infrastructure.yaml" ||
  fail "runtime cache is not RWX"
grep -Fq 'new_runtime_job_name smoke' "$repo_root/tool/gf-runtime-16k" ||
  fail "runtime smoke Job is not run-bound"
grep -Fq 'configure_signer_job production' "$repo_root/tool/gf-signer" ||
  fail "signer Job is not request-bound"
if grep -Eq '^rm -- "\$(ui_evidence|screenshot_evidence)"$' \
  "$repo_root/tool/test/gf-device-runtime-test.sh"; then
  fail "immutable-evidence tests can block on an interactive rm prompt"
fi
! grep -Fq 'rm "$capture_link"' "$repo_root/tool/test/gf-content-rating-test.sh" ||
  fail "content-rating evidence tests can block on an interactive rm prompt"

[[ "$(grep -c 'name: debug-keystore' "$repo_root/tools/k8s/runner-pool.yaml")" == 2 ]] ||
  fail "debug keystore must be mounted only by the bootstrap init container"
grep -Fq 'secretName: games-factory-runner-debug-keystore' \
  "$repo_root/tools/k8s/runner-pool.yaml" ||
  fail "runner pool does not reference the pinned debug-keystore Secret"
grep -Fq 'runner $pod debug signer does not match config/test-devices.yaml' \
  "$repo_root/tool/gf-k8s" ||
  fail "runner status does not enforce the pinned debug signer"

fixture="$test_root/repository"
linked="$test_root/alpha-worktree"
mkdir -p "$fixture/tool" "$fixture/games/alpha" "$fixture/games/beta"
cp -- "$repo_root/tool/gf" "$fixture/tool/gf"
chmod 0755 "$fixture/tool/gf"
printf 'name: alpha\n' > "$fixture/games/alpha/pubspec.yaml"
printf 'name: beta\n' > "$fixture/games/beta/pubspec.yaml"
git -C "$fixture" init -q
git -C "$fixture" config user.email parallel-test@example.com
git -C "$fixture" config user.name 'Parallel Test'
git -C "$fixture" add tool games
git -C "$fixture" commit -qm 'test: parallel worktree fixture'
git -C "$fixture" worktree add -q -b alpha-worktree "$linked"

"$linked/tool/gf" worktree bind alpha >/dev/null
[[ "$(<"$linked/.gf/worktree-game")" == alpha ]] ||
  fail "worktree binding was not retained"
assert_fails 'already has a different' "$linked/tool/gf" worktree bind beta
assert_fails 'bound to alpha, not beta' \
  env -u GF_TOOLING_TEST_SENTINEL "$linked/tool/gf" capability-inventory beta
assert_fails 'check requires a game' \
  env -u GF_TOOLING_TEST_SENTINEL "$linked/tool/gf" check

grep -Fq 'shared_git_coordination_root)/devices/' "$repo_root/tool/gf" ||
  fail "physical-device coordination is not shared across worktrees"
grep -Fq 'shared_coordination_root)/releases/' "$repo_root/tool/gf-release" ||
  fail "release coordination is not shared across worktrees"

echo 'gf parallel worktree and cluster-isolation tests passed'
