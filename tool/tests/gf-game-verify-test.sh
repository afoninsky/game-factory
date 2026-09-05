#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture_root="$(mktemp -d /tmp/gf-game-verify-test.XXXXXXXX)"
trap 'rm -rf -- "$fixture_root"' EXIT
chmod 0700 "$fixture_root"
test_sentinel="$fixture_root/.gf-game-verify-test-sentinel"
install -m 0600 /dev/null "$test_sentinel"
printf '%s\n' 'games-factory-game-verify-test:v1' > "$test_sentinel"
export GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel"

make_game_fixture() {
  local fixture="$1"
  mkdir -p "$fixture/games" "$fixture/tool" "$fixture/config"
  cp -R "$repo_root/templates" "$fixture/templates"
  cp "$repo_root/config/release-automation.json" \
    "$fixture/config/release-automation.json"
  cat > "$fixture/pubspec.yaml" <<'EOF'
name: fixture_workspace
publish_to: none

environment:
  sdk: ^3.13.2

workspace:
  - games/route-puzzle
  - framework/core
  - games/stone-path
EOF
}

fixture_one="$fixture_root/one"
fixture_two="$fixture_root/two"
make_game_fixture "$fixture_one"
make_game_fixture "$fixture_two"
pubspec_mode_before="$(stat -c %a "$fixture_one/pubspec.yaml")"

if env -u GF_GAME_VERIFY_TEST_SENTINEL GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf-game" create unsafe-root >/dev/null 2>&1; then
  echo 'game scaffold accepted a test root without its isolated sentinel' >&2
  exit 1
fi
[[ ! -e "$fixture_one/games/unsafe-root" ]]

if env -u GF_GAME_VERIFY_TEST_SENTINEL GF_VERIFY_GF_COMMAND="$fixture_root/not-a-tool" \
  "$repo_root/tool/gf-verify" moon-path --profile prototype >/dev/null 2>&1; then
  echo 'verify accepted a test command without its isolated sentinel' >&2
  exit 1
fi

GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf" game create moon-path --title 'Moon Path' >/dev/null
GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_two" \
  "$repo_root/tool/gf-game" create moon-path --title 'Moon Path' >/dev/null

diff -r "$fixture_one/games/moon-path" "$fixture_two/games/moon-path" >/dev/null
cmp "$fixture_one/pubspec.yaml" "$fixture_two/pubspec.yaml" >/dev/null
[[ "$(stat -c %a "$fixture_one/pubspec.yaml")" == "$pubspec_mode_before" ]]
[[ "$(stat -c %a "$fixture_one/games/moon-path")" == 755 ]]
[[ -z "$(find "$fixture_one" -maxdepth 1 -name '.pubspec.*' -print -quit)" ]]
grep -Fxq 'android_application_id: com.polarthread.moon_path' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fxq 'play_app_name: Moon Path' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fxq 'play_support_email: play@afoninsky.xyz' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fxq 'capability_profile: local_only_no_sdk' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fxq 'publishing_eligible: false' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fxq 'release_signing_configured: false' \
  "$fixture_one/games/moon-path/game.yaml"
grep -Fq 'applicationId = "com.polarthread.moon_path"' \
  "$fixture_one/games/moon-path/android/app/build.gradle.kts"
grep -Fq 'package com.polarthread.moon_path' \
  "$fixture_one/games/moon-path/android/app/src/main/kotlin/com/polarthread/moon_path/MainActivity.kt"
[[ ! -e "$fixture_one/games/moon-path/android/gradlew" ]]
[[ ! -e "$fixture_one/games/moon-path/android/gradle/wrapper/gradle-wrapper.jar" ]]
[[ ! -e "$fixture_one/games/moon-path/android/local.properties" ]]
[[ ! -d "$fixture_one/games/moon-path/docs/releases" ]]
grep -Fq 'revision: "d3b14c876900e553bc736ca19295fc09e3853e8e"' \
  "$fixture_one/games/moon-path/.metadata"
command -v dart >/dev/null 2>&1 || {
  echo 'dart is required to validate generated source formatting' >&2
  exit 1
}
format_fixture="$fixture_root/format"
mkdir -p "$format_fixture"
cp -R "$fixture_one/games/moon-path/lib" "$format_fixture/lib"
cp -R "$fixture_one/games/moon-path/test" "$format_fixture/test"
dart format --output=none --set-exit-if-changed \
  "$format_fixture/lib" "$format_fixture/test" >/dev/null
if grep -R -E \
  'play_console_app_id|production_signing_authorized|@@[A-Z_]+@@' \
  "$fixture_one/games/moon-path" >/dev/null; then
  echo 'scaffold contains production identity or an unresolved token' >&2
  exit 1
fi
mapfile -t workspace_members < <(
  sed -n 's/^  - \(.*\)$/\1/p' "$fixture_one/pubspec.yaml"
)
[[ "${workspace_members[*]}" == \
  'framework/core games/moon-path games/route-puzzle games/stone-path' ]]

pubspec_before="$(sha256sum "$fixture_one/pubspec.yaml" | awk '{print $1}')"
if GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf-game" create moon-path >/dev/null 2>&1; then
  echo 'duplicate game creation unexpectedly succeeded' >&2
  exit 1
fi
[[ "$(sha256sum "$fixture_one/pubspec.yaml" | awk '{print $1}')" == \
  "$pubspec_before" ]]
if GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf-game" create Bad-Slug >/dev/null 2>&1; then
  echo 'invalid game slug unexpectedly succeeded' >&2
  exit 1
fi
[[ ! -e "$fixture_one/games/Bad-Slug" ]]
if GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf-game" create bad-title --title $'Good\nInjected' \
  >/dev/null 2>&1; then
  echo 'multiline game title unexpectedly succeeded' >&2
  exit 1
fi
[[ ! -e "$fixture_one/games/bad-title" ]]
if GF_GAME_VERIFY_TEST_SENTINEL="$test_sentinel" GF_GAME_REPO_ROOT="$fixture_one" \
  "$repo_root/tool/gf-game" create long-title \
  --title 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA' \
  >/dev/null 2>&1; then
  echo 'Play-invalid 31-character game title unexpectedly succeeded' >&2
  exit 1
fi
[[ ! -e "$fixture_one/games/long-title" ]]

fake_gf="$fixture_root/fake-gf"
calls="$fixture_root/verify-calls"
cat > "$fake_gf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_VERIFY_CALLS"
if [[ -n "${GF_VERIFY_FAIL_ON:-}" && "$*" == "$GF_VERIFY_FAIL_ON" ]]; then
  echo "synthetic failure: $*" >&2
  exit 9
fi
if [[ "${1:-}" == release && "${2:-}" == review-record &&
  -n "${GF_VERIFY_RECORDED_RECEIPT:-}" ]]; then
  cp -- "$5" "$GF_VERIFY_RECORDED_RECEIPT"
fi
if [[ "${GF_VERIFY_WITH_WARNING:-false}" == true &&
  "$*" == 'release doctor moon-path --profile closed-test' ]]; then
  printf '%s\n' \
    '{"ready":true,"checks":[{"name":"tester-group","status":"WARN","detail":"not assigned yet"}]}'
  exit 0
fi
echo '{"ready":true}'
EOF
chmod +x "$fake_gf"

: > "$calls"
GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  "$repo_root/tool/gf" verify moon-path --profile prototype >/dev/null
[[ "$(<"$calls")" == 'check-game moon-path' ]]

: > "$calls"
GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  "$repo_root/tool/gf-verify" moon-path --profile candidate >/dev/null
mapfile -t candidate_calls < "$calls"
[[ "${candidate_calls[0]}" == 'runtime-smoke-16k scenario moon-path' ]]
[[ "${candidate_calls[1]}" == 'check moon-path' ]]
[[ "${candidate_calls[2]}" == 'release-check moon-path' ]]
[[ "${candidate_calls[3]}" == 'signer doctor' ]]
[[ "${candidate_calls[4]}" == 'signer credential-doctor moon-path' ]]
[[ "${candidate_calls[5]}" == 'runtime-smoke-16k preflight' ]]
[[ "${#candidate_calls[@]}" == 6 ]]

: > "$calls"
GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  "$repo_root/tool/gf-verify" moon-path --profile closed-test >/dev/null
mapfile -t closed_calls < "$calls"
[[ "${closed_calls[0]}" == 'check-game moon-path' ]]
[[ "${closed_calls[1]}" == \
  'release doctor moon-path --profile closed-test' ]]
[[ "${#closed_calls[@]}" == 2 ]]

: > "$calls"
warning_output="$(GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  GF_VERIFY_WITH_WARNING=true \
  "$repo_root/tool/gf-verify" moon-path --profile closed-test)"
grep -Fq 'WARN tester-group: not assigned yet' <<<"$warning_output"

: > "$calls"
if GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  GF_VERIFY_FAIL_ON='release-check moon-path' \
  "$repo_root/tool/gf-verify" moon-path --profile candidate \
  >/dev/null 2>&1; then
  echo 'candidate verification unexpectedly ignored a failed step' >&2
  exit 1
fi
mapfile -t failed_calls < "$calls"
[[ "${failed_calls[0]}" == 'runtime-smoke-16k scenario moon-path' ]]
[[ "${failed_calls[1]}" == 'check moon-path' ]]
[[ "${failed_calls[2]}" == 'release-check moon-path' ]]
[[ "${failed_calls[3]}" == 'signer doctor' ]]
[[ "${failed_calls[4]}" == 'signer credential-doctor moon-path' ]]
[[ "${failed_calls[5]}" == 'runtime-smoke-16k preflight' ]]
[[ "${#failed_calls[@]}" == 6 ]]

: > "$calls"
if GF_VERIFY_GF_COMMAND="$fake_gf" GF_VERIFY_CALLS="$calls" \
  GF_VERIFY_FAIL_ON='runtime-smoke-16k scenario moon-path' \
  "$repo_root/tool/gf-verify" moon-path --profile candidate \
  >/dev/null 2>&1; then
  echo 'candidate verification unexpectedly ignored a missing runtime scenario' >&2
  exit 1
fi
[[ "$(<"$calls")" == 'runtime-smoke-16k scenario moon-path' ]]

review_fixture="$fixture_root/review"
cp -R "$fixture_one" "$review_fixture"
mkdir -p "$review_fixture/games/moon-path/docs/design" \
  "$review_fixture/games/moon-path/docs/releases/0.1.0"
printf 'Approved Moon Path review brief.\n' > \
  "$review_fixture/games/moon-path/docs/design/brief.md"
jq -n '{automationContract:{active:false,package:"dev.gamesfactory.prototype.moon_path"}}' > \
  "$review_fixture/games/moon-path/docs/releases/0.1.0/release-state.json"
git -C "$review_fixture" init -q
git -C "$review_fixture" config user.email gf-verify-test@example.invalid
git -C "$review_fixture" config user.name 'Games Factory verify test'
git -C "$review_fixture" add .
git -C "$review_fixture" commit -qm 'test review fixture'
review_brief='games/moon-path/docs/design/brief.md'
review_brief_sha="$(sha256sum "$review_fixture/$review_brief" | awk '{print $1}')"
assessment="$fixture_root/independent-assessment.json"
jq -n --arg path "$review_brief" --arg sha "$review_brief_sha" '
  ["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] as $dimensions |
  {schemaVersion:2,reviewedOn:"2026-09-01",result:"PASS",
   reviewer:{identity:"verify-test-agent",role:"independent_agent_reviewer",
     independence:"separate fixture review"},
   checks:$dimensions |
     map({id:.,result:"PASS",detail:(. + " passed")}),
   claims:$dimensions | map({id:("claim-" + .),dimension:.,
     promise:(. + " promise is covered"),result:"PASS",
     evidence:[{path:$path,
       method:(if . == "lifecycle" then "cold-launch"
         elif . == "spec" then "generator-trace"
         elif . == "accessibility" then "accessibility-inspection"
         else "source-inspection" end),
       detail:(. + " distinguishing evidence passed") }]}),
   evidence:[{path:$path,sha256:$sha}]}
' > "$assessment"
recorded_receipt="$fixture_root/recorded-review.json"
: > "$calls"
GF_VERIFY_REPO_ROOT="$review_fixture" GF_VERIFY_GF_COMMAND="$fake_gf" \
  GF_VERIFY_CALLS="$calls" GF_VERIFY_RECORDED_RECEIPT="$recorded_receipt" \
  "$repo_root/tool/gf-verify" moon-path --profile prototype \
  --review "$assessment" >/dev/null
mapfile -t review_calls < "$calls"
[[ "${review_calls[0]}" == 'check-game moon-path' ]]
[[ "${review_calls[1]}" == release\ review-record\ moon-path\ --evidence\ * ]]
[[ "${#review_calls[@]}" == 2 ]]
jq -e --arg sha "$review_brief_sha" '
  .kind == "prototype-independent-review" and .provenance == "native" and
  .binding.brief.sha256 == $sha and
  (.binding.source.gitCommit | test("^[0-9a-f]{40}$")) and
  (.binding.source.sourceSha256 | test("^[0-9a-f]{64}$")) and
  .schemaVersion == 2 and (.checks | length == 6) and (.claims | length == 6)
' "$recorded_receipt" >/dev/null

recorded_candidate_receipt="$fixture_root/recorded-candidate-review.json"
: > "$calls"
GF_VERIFY_REPO_ROOT="$review_fixture" GF_VERIFY_GF_COMMAND="$fake_gf" \
  GF_VERIFY_CALLS="$calls" GF_VERIFY_RECORDED_RECEIPT="$recorded_candidate_receipt" \
  "$repo_root/tool/gf-verify" moon-path --profile candidate \
  --review "$assessment" >/dev/null
mapfile -t candidate_review_calls < "$calls"
[[ "${candidate_review_calls[0]}" == 'runtime-smoke-16k scenario moon-path' ]]
[[ "${candidate_review_calls[1]}" == 'check moon-path' ]]
[[ "${candidate_review_calls[2]}" == 'release status moon-path --json' ]]
[[ "${candidate_review_calls[3]}" == release\ review-record\ moon-path\ --evidence\ * ]]
[[ "${#candidate_review_calls[@]}" == 4 ]]
jq -e '
  .kind == "candidate-independent-review" and .provenance == "native" and
  .binding.brief == null and
  (.binding.contractSha256 | test("^[0-9a-f]{64}$")) and
  (.binding.source.gitCommit | test("^[0-9a-f]{40}$")) and
  .schemaVersion == 2 and (.checks | length == 6) and (.claims | length == 6)
' "$recorded_candidate_receipt" >/dev/null

malformed_assessment="$fixture_root/malformed-assessment.json"
jq '.checks[0].id = .checks[1].id' "$assessment" > "$malformed_assessment"
: > "$calls"
if GF_VERIFY_REPO_ROOT="$review_fixture" GF_VERIFY_GF_COMMAND="$fake_gf" \
  GF_VERIFY_CALLS="$calls" GF_VERIFY_RECORDED_RECEIPT="$recorded_receipt" \
  "$repo_root/tool/gf-verify" moon-path --profile prototype \
  --review "$malformed_assessment" >/dev/null 2>&1; then
  echo 'verify unexpectedly accepted a duplicate/missing independent check' >&2
  exit 1
fi
if [[ -s "$calls" ]]; then
  echo 'malformed assessment unexpectedly reached executable verification' >&2
  exit 1
fi

ln -s -- docs/design/brief.md "$review_fixture/games/moon-path/linked-source.md"
git -C "$review_fixture" add games/moon-path/linked-source.md
git -C "$review_fixture" commit -qm 'test: add selected source symlink'
: > "$calls"
symlink_output="$fixture_root/symlink-review-output.txt"
if GF_VERIFY_REPO_ROOT="$review_fixture" GF_VERIFY_GF_COMMAND="$fake_gf" \
  GF_VERIFY_CALLS="$calls" GF_VERIFY_RECORDED_RECEIPT="$recorded_receipt" \
  "$repo_root/tool/gf-verify" moon-path --profile prototype \
  --review "$assessment" >"$symlink_output" 2>&1; then
  echo 'verify unexpectedly omitted a selected source symlink from review identity' >&2
  exit 1
fi
grep -Fq 'independent review source contains a symlink' "$symlink_output"
if grep -q '^release review-record ' "$calls"; then
  echo 'symlinked source unexpectedly reached review-record' >&2
  exit 1
fi

echo 'gf game/verify tests passed'
