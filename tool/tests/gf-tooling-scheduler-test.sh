#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-tooling-scheduler-test.XXXXXXXX)"
trap 'rm -r -- "$fixture"' EXIT
mkdir -p "$fixture/tool/test" "$fixture/tool/tests"
awk '/^run_tooling_tests\(\)/ {capture=1} capture {print} capture && /^\)$/ {exit}' \
  "$repo_root/tool/gf" >"$fixture/scheduler"
cat >"$fixture/worker" <<'WORKER'
#!/usr/bin/env bash
set -euo pipefail
root="${GF_SCHEDULER_FIXTURE:?}"
name="$(basename "$0" .sh)"
[[ -f "$GF_TOOLING_TEST_SENTINEL" ]]
printf '%s\n' "$GF_TOOLING_TEST_SENTINEL" >"$root/sentinel-path"
exec 9>"$root/count-lock"
flock 9
count="$(<"$root/count")"
printf '%s\n' "$((count+1))" >"$root/count"
printf 'start %s %s\n' "$name" "$((count+1))" >>"$root/events"
flock -u 9
case "$name" in
  00-slow) sleep 0.8 ;;
  01-fast|02-queued) sleep 0.05 ;;
esac
flock 9
count="$(<"$root/count")"
printf '%s\n' "$((count-1))" >"$root/count"
printf 'end %s\n' "$name" >>"$root/events"
flock -u 9
printf 'output-%s\n' "$name"
[[ "$name" != 03-failure ]] || exit 7
WORKER
for name in 00-slow 01-fast 02-queued 03-failure; do
  cp "$fixture/worker" "$fixture/tool/tests/$name.sh"
done
printf '0\n' >"$fixture/count"
export GF_SCHEDULER_FIXTURE="$fixture"
result=0
GF_TOOLING_TEST_JOBS=2 bash -c 'set -euo pipefail; repo_root="$1"; source "$1/scheduler"; run_tooling_tests' \
  bash "$fixture" >"$fixture/output" 2>&1 || result=$?
[[ "$result" == 7 ]]
[[ "$(<"$fixture/count")" == 0 ]]
awk '$1=="start" && ($3>2 || $3<1) {exit 1}' "$fixture/events"
awk '$1=="end" && $2=="00-slow" {slow_done=1}
  $1=="start" && $2=="02-queued" {queued_seen=1; if(slow_done) exit 1}
  END {if(!queued_seen) exit 1}' "$fixture/events"
for name in 00-slow 01-fast 02-queued 03-failure; do
  grep -Fxq "output-$name" "$fixture/output"
done
grep -Fq 'tooling test failed:' "$fixture/output"
[[ ! -e "$(<"$fixture/sentinel-path")" ]]

# Immediate children can all finish before the parent consumes completion records.
for test_file in "$fixture"/tool/tests/*.sh; do
  printf 'printf "instant-result\\n"\n' >"$test_file"
done
GF_TOOLING_TEST_JOBS=4 bash -c 'set -euo pipefail; repo_root="$1"; source "$1/scheduler"; run_tooling_tests' \
  bash "$fixture" >"$fixture/instant-output"
[[ "$(grep -c '^instant-result$' "$fixture/instant-output")" == 4 ]]
printf 'gf tooling scheduler tests passed\n'
