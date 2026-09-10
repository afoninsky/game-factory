#!/usr/bin/env bash
set -euo pipefail
source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-runtime-failure-log-test.XXXXXXXX)"
trap 'rm -rf -- "$fixture"' EXIT
source <(sed -n '/^fail() {$/,/^}$/p' "$source_root/tools/k8s/runtime-16k/smoke.sh")
adb="$fixture/adb"
cat >"$adb" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == 'logcat -d -b crash -t 200' ]] || exit 2
echo 'FATAL EXCEPTION: retained crash diagnosis'
exit 1
EOF
chmod +x "$adb"
set +e
(fail 'semantic marker missing') >"$fixture/log" 2>&1
status=$?
set -e
[[ "$status" == 1 ]]
grep -Fq 'runtime smoke error: semantic marker missing' "$fixture/log"
grep -Fq 'FATAL EXCEPTION: retained crash diagnosis' "$fixture/log"
adb=""
if (fail 'early failure') >"$fixture/early" 2>&1; then exit 1; fi
grep -Fq 'runtime smoke error: early failure' "$fixture/early"
source <(sed -n '/^assert_app_running() {$/,/^}$/p' "$source_root/tools/k8s/runtime-16k/smoke.sh")
adb="$fixture/adb"
package=com.example.game
cat >"$adb" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == 'shell pidof com.example.game' ]] || exit 2
printf '%s\r\n' "${GF_FIXTURE_PID:-}"
EOF
GF_FIXTURE_PID=1234 assert_app_running 'game ready'
if (assert_app_running 'game ready') >"$fixture/exited" 2>&1; then exit 1; fi
grep -Fq 'com.example.game exited while waiting for semantic: game ready' "$fixture/exited"
echo 'PASS: runtime retains crash diagnostics and stops semantic waits when the app exits'
