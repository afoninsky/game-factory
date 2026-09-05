#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-browser-test.XXXXXXXX)"
trap 'rm -rf -- "$test_root"' EXIT
chmod 0700 "$test_root"
sentinel="$test_root/.gf-browser-test-sentinel"
printf '%s\n' 'games-factory-browser-test:v1' > "$sentinel"
chmod 0600 "$sentinel"
state_root="$test_root/state"
fake_bin="$test_root/bin"
active_file="$test_root/active"
launch_log="$test_root/launch.log"
mkdir -p "$state_root" "$fake_bin"
chmod 0700 "$state_root" "$fake_bin"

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

cat > "$fake_bin/systemd-run" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$BROWSER_TEST_LAUNCH_LOG"
touch "$BROWSER_TEST_ACTIVE_FILE"
SH
cat > "$fake_bin/systemctl" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ "${1:-}" == --user ]] && shift
case "${1:-}" in
  is-active) [[ -f "$BROWSER_TEST_ACTIVE_FILE" ]] ;;
  show) [[ -f "$BROWSER_TEST_ACTIVE_FILE" ]] && printf '4242\n' ;;
  restart) [[ -f "$BROWSER_TEST_ACTIVE_FILE" ]] ;;
  stop) rm -f -- "$BROWSER_TEST_ACTIVE_FILE" ;;
  *) exit 2 ;;
esac
SH
cat > "$fake_bin/curl" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ -f "$BROWSER_TEST_ACTIVE_FILE" ]] || exit 7
url="${*: -1}"
case "$url" in
  */json/version)
    printf '{"webSocketDebuggerUrl":"ws://127.0.0.1:19224/devtools/browser/test"}\n'
    ;;
  */json/list)
    printf '[{"id":"existing","type":"page","url":"about:blank"}]\n'
    ;;
  */json/new\?about:blank)
    printf '{"id":"probe","type":"page","url":"about:blank"}\n'
    ;;
  */json/close/probe) printf '{}\n' ;;
  */vnc.html*) printf '<html>noVNC fixture</html>\n' ;;
  *) exit 8 ;;
esac
SH
cat > "$fake_bin/noop" <<'SH'
#!/usr/bin/env bash
exit 0
SH
cat > "$fake_bin/controller" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n%s\n' "$GF_BROWSER_CDP_URL" "$GF_BROWSER_VIEWER_URL" > "$BROWSER_TEST_CONTROLLER_LOG"
SH
chmod 0700 "$fake_bin"/*

browser_env=(
  env
  GF_BROWSER_TEST_SENTINEL="$sentinel"
  GF_BROWSER_STATE_ROOT="$state_root"
  GF_BROWSER_SYSTEMCTL="$fake_bin/systemctl"
  GF_BROWSER_SYSTEMD_RUN="$fake_bin/systemd-run"
  GF_BROWSER_CURL="$fake_bin/curl"
  GF_BROWSER_CHROMIUM="$fake_bin/noop"
  GF_BROWSER_XVFB="$fake_bin/noop"
  GF_BROWSER_X11VNC="$fake_bin/noop"
  GF_BROWSER_NOVNC="$fake_bin/noop"
  GF_BROWSER_CDP_PORT=19224
  GF_BROWSER_VNC_PORT=15904
  GF_BROWSER_VIEWER_PORT=16084
  BROWSER_TEST_ACTIVE_FILE="$active_file"
  BROWSER_TEST_LAUNCH_LOG="$launch_log"
)

assert_fails 'test-only browser overrides require GF_BROWSER_TEST_SENTINEL' \
  env -u GF_BROWSER_TEST_SENTINEL GF_BROWSER_STATE_ROOT="$state_root" \
  "$repo_root/tool/gf-browser" status

start_json="$("${browser_env[@]}" "$repo_root/tool/gf-browser" start)"
jq -e --arg profile "$state_root/profile" '
  .healthy == true and .supervisor == "systemd-user" and .pid == 4242 and
  .profile == $profile and .loopbackOnly == true and
  .controlUrl == "http://127.0.0.1:19224" and
  (.viewerUrl | startswith("http://127.0.0.1:16084/"))
' <<<"$start_json" >/dev/null || fail 'start did not return healthy bounded endpoints'
[[ "$(wc -l < "$launch_log")" == 1 ]] || fail 'browser was not started exactly once'

"${browser_env[@]}" "$repo_root/tool/gf-browser" start >/dev/null
[[ "$(wc -l < "$launch_log")" == 1 ]] || fail 'healthy browser start was not idempotent'
"${browser_env[@]}" "$repo_root/tool/gf" browser status --json | \
  jq -e '.healthy == true' >/dev/null || fail 'gf did not route browser status'
"${browser_env[@]}" "$repo_root/tool/gf-browser" probe | grep -Fq 'PASS'

access_json="$("${browser_env[@]}" "$repo_root/tool/gf-browser" access --json)"
jq -e '.healthy == true and (.accessMethod | contains("Codex browser panel"))' \
  <<<"$access_json" >/dev/null || fail 'access did not return the tested local viewer route'

printf 'retained authenticated profile fixture\n' > "$state_root/profile/session-marker"
"${browser_env[@]}" "$repo_root/tool/gf-browser" restart >/dev/null
grep -Fxq 'retained authenticated profile fixture' "$state_root/profile/session-marker" ||
  fail 'browser restart discarded the durable profile'

controller_log="$test_root/controller.log"
BROWSER_TEST_CONTROLLER_LOG="$controller_log" \
  "${browser_env[@]}" "$repo_root/tool/gf-browser" with-session -- \
  "$fake_bin/controller"
mapfile -t controller_endpoints < "$controller_log"
[[ "${controller_endpoints[0]}" == 'http://127.0.0.1:19224' &&
  "${controller_endpoints[1]}" == 'http://127.0.0.1:16084/vnc.html?autoconnect=true&resize=scale' ]] ||
  fail 'session command did not receive bounded browser endpoints'

"${browser_env[@]}" "$repo_root/tool/gf-browser" stop >/dev/null
[[ -f "$state_root/profile/session-marker" ]] || fail 'browser stop removed the durable profile'
assert_fails 'browser adapter is not healthy' \
  "${browser_env[@]}" "$repo_root/tool/gf-browser" status --json

grep -Fq -- '--unit=games-factory-play-browser.service' "$launch_log" ||
  fail 'browser did not use the stable supervised service identity'
grep -Fq -- '--property=Restart=on-failure' "$launch_log" ||
  fail 'browser service is not configured to recover from process failure'

printf 'gf browser supervision, health, access, and profile-retention tests passed\n'
