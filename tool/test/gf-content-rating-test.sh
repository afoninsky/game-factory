#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-content-rating-test.XXXXXXXX)"

cleanup() {
  rm -rf -- "$test_root"
}
trap cleanup EXIT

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

mkdir -p \
  "$test_root/tool" \
  "$test_root/games/test-game/docs/releases/1.2.3" \
  "$test_root/games/test-game/lib" \
  "$test_root/games/test-game/publishing/play/content-rating/questionnaires" \
  "$test_root/games/test-game/publishing/play/content-rating/results" \
  "$test_root/.gf/releases/test-game/7/evidence/play-console/captures"
cp "$repo_root/tool/gf-content-rating" "$test_root/tool/gf-content-rating"

cat >"$test_root/games/test-game/game.yaml" <<'EOF'
id: test-game
android_application_id: com.polarthread.testgame
play_console_app_id: "1234567890"
play_support_email: play@example.com
EOF
cat >"$test_root/games/test-game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
EOF
printf '%s\n' 'void main() {}' >"$test_root/games/test-game/lib/main.dart"
source_sha="$(sha256sum "$test_root/games/test-game/lib/main.dart" | awk '{print $1}')"

jq -n '
  {
    schemaVersion:2,game:"test-game",versionName:"1.2.3",versionCode:7,
    automationContract:{
      active:true,package:"com.polarthread.testgame",
      allowedActions:["submit_evidence_derived_test_declarations"]
    },
    external:{playAppId:"1234567890"}
  }
' >"$test_root/games/test-game/docs/releases/1.2.3/release-state.json"
state="$test_root/games/test-game/docs/releases/1.2.3/release-state.json"
contract_sha="$(jq -cS .automationContract "$state" | sha256sum | awk '{print $1}')"
store="$test_root/games/test-game/publishing/play/store.json"
jq -n '
  {contentRatingQuestionnaire:null,contentRatingResult:null}
' >"$store"
git -C "$test_root" init -q
git -C "$test_root" config user.name "Games Factory Test"
git -C "$test_root" config user.email "games-factory-test@example.invalid"
git -C "$test_root" add games/test-game/game.yaml games/test-game/pubspec.yaml \
  games/test-game/lib/main.dart games/test-game/docs/releases/1.2.3/release-state.json \
  games/test-game/publishing/play/store.json
git -C "$test_root" commit -qm "test: initialize content-rating fixture"

questionnaire_draft="$test_root/questionnaire.json"
jq -n --arg contractSha "$contract_sha" --arg sourceSha "$source_sha" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-questionnaire.schema.json",
    schemaVersion:1,kind:"google-play-iarc-questionnaire-declaration",
    game:"test-game",package:"com.polarthread.testgame",
    versionName:"1.2.3",versionCode:7,contractSha256:$contractSha,
    preparedAt:"2026-01-01T10:00:00Z",
    questionnaire:{authority:"IARC",surface:"Google Play Console",locale:"en-US",
      revisionReference:"Questionnaire displayed by Play Console on 2026-01-01"},
    supportEmail:"play@example.com",
    answers:[
      {questionId:"CONTENT.VIOLENCE",consoleQuestionId:null,
       prompt:"Does this app contain violence?",
       answer:{kind:"boolean",value:false,displayedValue:"No"},
       basis:{repositoryEvidence:[{path:"games/test-game/lib/main.dart",sha256:$sourceSha}],
         factualBasis:"The only test fixture source contains no game content."}},
      {questionId:"CONTENT.ONLINE_INTERACTION",consoleQuestionId:"iarc.online_interaction",
       prompt:"Can users interact or exchange content?",
       answer:{kind:"single_choice",selected:{optionId:"NO",label:"No"}},
       basis:{repositoryEvidence:[],
         factualBasis:"The fixture has no accounts, network client, or user-generated content."}}
    ]
  }
' >"$questionnaire_draft"
questionnaire_sha="$(sha256sum "$questionnaire_draft" | awk '{print $1}')"
questionnaire_relative="publishing/play/content-rating/questionnaires/$questionnaire_sha.json"
questionnaire="$test_root/games/test-game/$questionnaire_relative"
mv -f -- "$questionnaire_draft" "$questionnaire"
chmod 0444 "$questionnaire"
jq --arg path "$questionnaire_relative" '.contentRatingQuestionnaire=$path' \
  "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json \
  "games/test-game/$questionnaire_relative"
git -C "$test_root" commit -qm "test: add content-rating questionnaire"

prepared="$("$test_root/tool/gf-content-rating" validate test-game)"
jq -e --arg sha "$questionnaire_sha" '
  .status == "questionnaire_prepared" and .complete == false and
  .questionnaire.sha256 == $sha and
  (.questionnaire.canonicalAnswersSha256 | test("^[0-9a-f]{64}$")) and
  .result == null
' <<<"$prepared" >/dev/null || fail "valid questionnaire was not retained as prepared"
assert_fails "observed result is missing" \
  "$test_root/tool/gf-content-rating" validate test-game --require result

capture="$test_root/.gf/releases/test-game/7/evidence/play-console/captures/content-rating.txt"
printf '%s\n' 'redacted content-rating result capture' >"$capture"
chmod 0444 "$capture"
capture_sha="$(sha256sum "$capture" | awk '{print $1}')"
canonical_answers_sha="$(jq -cS .answers "$questionnaire" | sha256sum | awk '{print $1}')"
result_draft="$test_root/result.json"
jq -n --arg contractSha "$contract_sha" --arg questionnairePath "$questionnaire_relative" \
  --arg questionnaireSha "$questionnaire_sha" --arg answersSha "$canonical_answers_sha" \
  --arg captureSha "$capture_sha" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-result.schema.json",
    schemaVersion:1,kind:"google-play-iarc-content-rating-observation",
    game:"test-game",package:"com.polarthread.testgame",
    versionName:"1.2.3",versionCode:7,contractSha256:$contractSha,
    playAppId:"1234567890",
    questionnaire:{path:$questionnairePath,sha256:$questionnaireSha,
      canonicalAnswersSha256:$answersSha},
    submittedAt:"2026-01-01T10:05:00Z",observedAt:"2026-01-01T10:06:00Z",
    source:"agent_operated_console",reference:"IARC result shown by Play Console",
    submissionAttestation:{exactQuestionnaireSubmitted:true,answersChangedInConsole:false},
    captures:{
      questionnaireSubmission:{kind:"redacted_screenshot",
        path:".gf/releases/test-game/7/evidence/play-console/captures/content-rating.txt",
        sha256:$captureSha,redacted:true},
      ratingResult:{kind:"redacted_screenshot",
        path:".gf/releases/test-game/7/evidence/play-console/captures/content-rating.txt",
        sha256:$captureSha,redacted:true}},
    certificateReference:"IARC certificate test-reference-123",
    regionalRatings:[
      {ratingAuthorityId:"TEST",ratingAuthorityName:"Fixture Rating Authority",
       territories:["ZZ"],rating:"TEST 3+",descriptors:[],interactiveElements:[]}
    ]
  }
' >"$result_draft"
result_sha="$(sha256sum "$result_draft" | awk '{print $1}')"
result_relative="publishing/play/content-rating/results/$result_sha.json"
result="$test_root/games/test-game/$result_relative"
mv -f -- "$result_draft" "$result"
chmod 0444 "$result"
jq --arg path "$result_relative" '.contentRatingResult=$path' \
  "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json \
  "games/test-game/$result_relative"
git -C "$test_root" commit -qm "test: add observed content-rating result"

complete="$("$test_root/tool/gf-content-rating" validate test-game --require result)"
jq -e --arg questionnaireSha "$questionnaire_sha" --arg resultSha "$result_sha" '
  .status == "complete" and .complete == true and .missing == [] and
  .questionnaire.sha256 == $questionnaireSha and .result.sha256 == $resultSha and
  .result.regionalRatings == [{
    ratingAuthorityId:"TEST",ratingAuthorityName:"Fixture Rating Authority",
    territories:["ZZ"],rating:"TEST 3+",descriptors:[],interactiveElements:[]}]
' <<<"$complete" >/dev/null || fail "valid observed result did not complete content rating"

chmod 0644 "$questionnaire" "$result"
"$test_root/tool/gf-content-rating" validate test-game --require result >/dev/null ||
  fail "fresh-checkout mode 0644 was rejected for tracked content-rating JSON"
chmod 0444 "$questionnaire" "$result"

cp "$questionnaire" "$questionnaire.saved"
chmod 0644 "$questionnaire"
printf '\n' >>"$questionnaire"
chmod 0444 "$questionnaire"
assert_fails "questionnaire has uncommitted changes" \
  "$test_root/tool/gf-content-rating" validate test-game
git -C "$test_root" add "games/test-game/$questionnaire_relative"
git -C "$test_root" commit -qm "test: commit mismatched content hash"
assert_fails "filename must equal the raw file SHA-256" \
  "$test_root/tool/gf-content-rating" validate test-game
chmod 0644 "$questionnaire"
mv -f -- "$questionnaire.saved" "$questionnaire"
chmod 0444 "$questionnaire"
git -C "$test_root" add "games/test-game/$questionnaire_relative"
git -C "$test_root" commit -qm "test: restore exact questionnaire bytes"

cp "$capture" "$capture.saved"
chmod 0644 "$capture"
printf '%s\n' 'drift' >>"$capture"
chmod 0444 "$capture"
assert_fails "capture SHA-256 mismatch" \
  "$test_root/tool/gf-content-rating" validate test-game
chmod 0644 "$capture"
mv -f -- "$capture.saved" "$capture"
chmod 0444 "$capture"

capture_link="$capture.hardlink"
ln "$capture" "$capture_link"
assert_fails "owner-held, single-link, nonempty" \
  "$test_root/tool/gf-content-rating" validate test-game
rm -f -- "$capture_link"

cp "$capture" "$capture.saved"
chmod 0644 "$capture"
: >"$capture"
chmod 0444 "$capture"
assert_fails "nonempty, and at most 10485760 bytes" \
  "$test_root/tool/gf-content-rating" validate test-game
chmod 0644 "$capture"
mv -f -- "$capture.saved" "$capture"
chmod 0444 "$capture"

chmod 0664 "$result"
assert_fails "mode must be one of 0400, 0444, 0600, or 0644" \
  "$test_root/tool/gf-content-rating" validate test-game
chmod 0444 "$result"

cp "$test_root/games/test-game/lib/main.dart" "$test_root/main.saved"
printf '%s\n' '// uncommitted drift' >>"$test_root/games/test-game/lib/main.dart"
assert_fails "answer evidence games/test-game/lib/main.dart has uncommitted changes" \
  "$test_root/tool/gf-content-rating" validate test-game
mv -f -- "$test_root/main.saved" "$test_root/games/test-game/lib/main.dart"

# A delivered version retains exact source evidence across a committed successor
# edit. Pre-delivery checks and uncommitted inputs must remain byte-exact.
baseline_commit="$(git -C "$test_root" rev-parse HEAD)"
cp "$state" "$test_root/state.saved"
printf '%s\n' '// committed successor change' >>"$test_root/games/test-game/lib/main.dart"
git -C "$test_root" add games/test-game/lib/main.dart
git -C "$test_root" commit -qm "test: successor changes previously reviewed source"
assert_fails "answer evidence SHA-256 mismatch" \
  "$test_root/tool/gf-content-rating" validate test-game
jq --arg baseline "$baseline_commit" '
  .state="CLOSED_TEST_STARTED" |
  .candidate={reproducible:true,gitCommit:$baseline} |
  .external.closedTrack={status:"completed",versionCode:7}
' "$state" >"$state.tmp"
mv -f -- "$state.tmp" "$state"
git -C "$test_root" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$test_root" commit -qm "test: retain exact delivered source"
"$test_root/tool/gf-content-rating" validate test-game --require result >/dev/null
printf '%s\n' '// dirty successor change' >>"$test_root/games/test-game/lib/main.dart"
assert_fails "has uncommitted changes" \
  "$test_root/tool/gf-content-rating" validate test-game
git -C "$test_root" restore games/test-game/lib/main.dart
cp "$state" "$test_root/delivered-state.saved"
jq '.candidate.gitCommit="ffffffffffffffffffffffffffffffffffffffff"' "$state" >"$state.tmp"
mv -f -- "$state.tmp" "$state"
git -C "$test_root" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$test_root" commit -qm "test: reject unavailable baseline"
assert_fails "candidate must be an available ancestor" \
  "$test_root/tool/gf-content-rating" validate test-game
cp "$test_root/delivered-state.saved" "$state"
jq '.state="MVP_FROZEN"' "$state" >"$state.tmp"
mv -f -- "$state.tmp" "$state"
git -C "$test_root" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$test_root" commit -qm "test: current candidate cannot reuse old answer basis"
assert_fails "answer evidence SHA-256 mismatch" \
  "$test_root/tool/gf-content-rating" validate test-game
cp "$test_root/state.saved" "$state"
git -C "$test_root" show "$baseline_commit:games/test-game/lib/main.dart" >"$test_root/games/test-game/lib/main.dart"
git -C "$test_root" add games/test-game
git -C "$test_root" commit -qm "test: restore exact source and state"

untracked_questionnaire="$test_root/untracked-questionnaire.json"
jq '.questionnaire.revisionReference="Untracked questionnaire fixture"' \
  "$questionnaire" >"$untracked_questionnaire"
untracked_questionnaire_sha="$(sha256sum "$untracked_questionnaire" | awk '{print $1}')"
untracked_questionnaire_relative="publishing/play/content-rating/questionnaires/$untracked_questionnaire_sha.json"
mv -f -- "$untracked_questionnaire" "$test_root/games/test-game/$untracked_questionnaire_relative"
chmod 0444 "$test_root/games/test-game/$untracked_questionnaire_relative"
jq --arg q "$untracked_questionnaire_relative" '
  .contentRatingQuestionnaire=$q | .contentRatingResult=null
' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
assert_fails "questionnaire must be tracked in Git" \
  "$test_root/tool/gf-content-rating" validate test-game
jq --arg q "$questionnaire_relative" --arg r "$result_relative" '
  .contentRatingQuestionnaire=$q | .contentRatingResult=$r
' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"

future_questionnaire="$test_root/future-questionnaire.json"
jq '.preparedAt="2099-01-01T00:00:00Z"' "$questionnaire" >"$future_questionnaire"
future_questionnaire_sha="$(sha256sum "$future_questionnaire" | awk '{print $1}')"
future_questionnaire_relative="publishing/play/content-rating/questionnaires/$future_questionnaire_sha.json"
mv -f -- "$future_questionnaire" "$test_root/games/test-game/$future_questionnaire_relative"
chmod 0444 "$test_root/games/test-game/$future_questionnaire_relative"
jq --arg q "$future_questionnaire_relative" '
  .contentRatingQuestionnaire=$q | .contentRatingResult=null
' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json \
  "games/test-game/$future_questionnaire_relative"
git -C "$test_root" commit -qm "test: add future questionnaire fixture"
assert_fails "preparedAt is in the future" \
  "$test_root/tool/gf-content-rating" validate test-game
jq --arg q "$questionnaire_relative" --arg r "$result_relative" '
  .contentRatingQuestionnaire=$q | .contentRatingResult=$r
' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json
git -C "$test_root" commit -qm "test: restore complete content-rating store"

zero_result="$test_root/zero-play-app-result.json"
jq '.playAppId="0"' "$result" >"$zero_result"
zero_result_sha="$(sha256sum "$zero_result" | awk '{print $1}')"
zero_result_relative="publishing/play/content-rating/results/$zero_result_sha.json"
mv -f -- "$zero_result" "$test_root/games/test-game/$zero_result_relative"
chmod 0444 "$test_root/games/test-game/$zero_result_relative"
jq --arg r "$zero_result_relative" '.contentRatingResult=$r' \
  "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json \
  "games/test-game/$zero_result_relative"
git -C "$test_root" commit -qm "test: add zero Play app ID result fixture"
assert_fails "result does not match its exact schema" \
  "$test_root/tool/gf-content-rating" validate test-game
jq --arg r "$result_relative" '.contentRatingResult=$r' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json
git -C "$test_root" commit -qm "test: restore positive Play app ID result"

bad_questionnaire="$test_root/bad-questionnaire.json"
jq '.answers[0].basis.factualBasis="op://Private Vault/Secret/password"' \
  "$questionnaire" >"$bad_questionnaire"
bad_questionnaire_sha="$(sha256sum "$bad_questionnaire" | awk '{print $1}')"
bad_questionnaire_relative="publishing/play/content-rating/questionnaires/$bad_questionnaire_sha.json"
mv -f -- "$bad_questionnaire" \
  "$test_root/games/test-game/$bad_questionnaire_relative"
chmod 0444 "$test_root/games/test-game/$bad_questionnaire_relative"
jq --arg q "$bad_questionnaire_relative" '
  .contentRatingQuestionnaire=$q | .contentRatingResult=null
' "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
git -C "$test_root" add games/test-game/publishing/play/store.json \
  "games/test-game/$bad_questionnaire_relative"
git -C "$test_root" commit -qm "test: add secret-like questionnaire fixture"
assert_fails "secret-like key or credential value" \
  "$test_root/tool/gf-content-rating" validate test-game

jq '.contentRatingQuestionnaire=null | .contentRatingResult="publishing/play/content-rating/results/'"$result_sha"'.json"' \
  "$store" >"$store.tmp"
mv -f -- "$store.tmp" "$store"
assert_fails "result cannot exist without its questionnaire" \
  "$test_root/tool/gf-content-rating" validate test-game

echo "gf-content-rating tests: PASS"
