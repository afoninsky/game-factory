#!/usr/bin/env bash
set -euo pipefail

test_root="$(mktemp -d /tmp/gf-deliver-test.XXXXXXXX)"
trap 'rm -rf -- "$test_root"' EXIT
repo="$test_root/repo"
mkdir -p "$repo/tool" "$repo/games/test-game/docs/releases/1.2.3"
cp "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gf-deliver" \
  "$repo/tool/gf-deliver"
chmod 0755 "$repo/tool/gf-deliver"

cat >"$repo/.gitignore" <<'EOF'
.gf/
advance-called
mode
EOF
cat >"$repo/games/test-game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
EOF
cat >"$repo/games/test-game/docs/releases/1.2.3/release-state.json" <<'EOF'
{
  "schemaVersion": 2,
  "game": "test-game",
  "versionName": "1.2.3",
  "versionCode": 7,
  "state": "MVP_FROZEN",
  "automationContract": {
    "testerGroup": "testers@example.invalid"
  },
  "external": {
    "consoleReadiness": {
      "status": "complete"
    }
  }
}
EOF
cat >"$repo/tool/gf-release" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state="$repo_root/games/test-game/docs/releases/1.2.3/release-state.json"
case "${1:-}" in
  status)
    cat "$state"
    ;;
  advance)
    printf '%s\n' "$*" >"$repo_root/advance-called"
    case "$(<"$repo_root/mode")" in
      success)
        temporary="$(mktemp)"
        jq '.state = "CLOSED_TEST_STARTED" |
          .external.closedTrack = {
            name: "alpha",
            status: "completed",
            testerGroup: .automationContract.testerGroup,
            versionCode: .versionCode
          }' "$state" >"$temporary"
        mv "$temporary" "$state"
        echo '{"changed":true,"state":"CLOSED_TEST_STARTED"}'
        ;;
      pause)
        temporary="$(mktemp)"
        jq '.state = "CLOSED_TEST_PREPARED"' "$state" >"$temporary"
        mv "$temporary" "$state"
        echo '{"classification":"AUTO_PENDING","state":"CLOSED_TEST_PREPARED"}'
        exit 1
        ;;
      fail)
        echo 'error: simulated delivery failure' >&2
        exit 1
        ;;
      readiness)
        echo '{"nextStageReady":false,"decisionRequired":false,"assistanceRequired":false,"automationPending":true,"checks":[{"name":"play-app-bootstrap","status":"AUTO_PENDING","detail":"create the contract-bound Play app"}]}'
        exit 1
        ;;
    esac
    ;;
  *) exit 2 ;;
esac
EOF
chmod 0755 "$repo/tool/gf-release"

git -C "$repo" init -q
git -C "$repo" config user.name 'Games Factory Test'
git -C "$repo" config user.email 'games-factory-test@example.invalid'
git -C "$repo" add .
git -C "$repo" commit -qm 'test fixture'

printf '%s\n' success >"$repo/mode"
success_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json)"
jq -e '
    .outcome == "delivered" and
    .classification == "AUTO_WITHIN_CONTRACT" and
    .version == "1.2.3" and
    .versionCode == 7 and
    .state == "CLOSED_TEST_STARTED"
  ' <<<"$success_json" >/dev/null
grep -Fxq 'advance test-game --until closed-testing' "$repo/advance-called"
[[ -z "$(git -C "$repo" status --porcelain=v1 --untracked-files=all)" ]] || {
  git -C "$repo" status --short >&2
  echo 'successful delivery did not commit only its release evidence' >&2
  exit 1
}
[[ "$(git -C "$repo" log -1 --pretty=%s)" == \
  'chore(test-game): retain 1.2.3 Play delivery' ]]
[[ "$(stat -c %a "$repo/.gf/locks")" == 700 ]]
[[ "$(stat -c %a "$repo/.gf/releases/test-game/7")" == 700 ]]

before="$(git -C "$repo" rev-parse HEAD)"
set +e
mismatch_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.4 --json)"
mismatch_status=$?
set -e
[[ "$mismatch_status" == 1 ]]
jq -e '.classification == "PREPARATION_REQUIRED" and .outcome == "action-required"' \
  <<<"$mismatch_json" >/dev/null
[[ "$(git -C "$repo" rev-parse HEAD)" == "$before" ]]

temporary="$(mktemp)"
jq '.state = "DESIGN_APPROVED" | del(.external.closedTrack)' \
  "$repo/games/test-game/docs/releases/1.2.3/release-state.json" >"$temporary"
mv "$temporary" "$repo/games/test-game/docs/releases/1.2.3/release-state.json"
git -C "$repo" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$repo" commit -qm 'reset fixture to design approved'
rm -f "$repo/advance-called"
set +e
not_ready_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json)"
not_ready_status=$?
set -e
[[ "$not_ready_status" == 1 ]]
jq -e '.classification == "HUMAN_DECISION" and .state == "DESIGN_APPROVED"' \
  <<<"$not_ready_json" >/dev/null
[[ ! -e "$repo/advance-called" ]]

temporary="$(mktemp)"
jq '.state = "PROTOTYPE_ACCEPTED" | del(.external.consoleReadiness)' \
  "$repo/games/test-game/docs/releases/1.2.3/release-state.json" >"$temporary"
mv "$temporary" "$repo/games/test-game/docs/releases/1.2.3/release-state.json"
git -C "$repo" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$repo" commit -qm 'reset fixture to accepted prototype'
set +e
accepted_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json)"
accepted_status=$?
set -e
[[ "$accepted_status" == 1 ]]
jq -e '
    .classification == "AUTO_PENDING" and
    .state == "PROTOTYPE_ACCEPTED" and
    (.message | contains("agent-owned candidate preparation"))
  ' <<<"$accepted_json" >/dev/null
[[ ! -e "$repo/advance-called" ]]

temporary="$(mktemp)"
jq '.state = "MVP_FROZEN" | del(.external.consoleReadiness)' \
  "$repo/games/test-game/docs/releases/1.2.3/release-state.json" >"$temporary"
mv "$temporary" "$repo/games/test-game/docs/releases/1.2.3/release-state.json"
git -C "$repo" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$repo" commit -qm 'freeze fixture without console readiness'
printf '%s\n' readiness >"$repo/mode"
set +e
readiness_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json)"
readiness_status=$?
set -e
[[ "$readiness_status" == 1 ]]
jq -e '
    .classification == "AUTO_PENDING" and
    .state == "MVP_FROZEN" and
    (.message | contains("play-app-bootstrap: create the contract-bound Play app"))
  ' <<<"$readiness_json" >/dev/null

printf '%s\n' pause >"$repo/mode"
set +e
pause_json="$(cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json)"
pause_status=$?
set -e
[[ "$pause_status" == 1 ]]
jq -e '
    .classification == "AUTO_PENDING" and
    .state == "CLOSED_TEST_PREPARED" and
    (.action | contains("Console controls"))
  ' <<<"$pause_json" >/dev/null
[[ -z "$(git -C "$repo" status --porcelain=v1 --untracked-files=all)" ]]

echo 'gf deliver tests: PASS'
