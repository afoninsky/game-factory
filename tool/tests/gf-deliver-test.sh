#!/usr/bin/env bash
set -euo pipefail

test_root="$(mktemp -d /tmp/gf-deliver-test.XXXXXXXX)"
cleanup() {
  if [[ -n "${long_pid:-}" ]]; then
    touch "$repo/slow-release"
    wait "$long_pid" 2>/dev/null || true
  fi
  rm -rf -- "$test_root"
}
trap cleanup EXIT
repo="$test_root/repo"
mkdir -p "$repo/tool" "$repo/config" \
  "$repo/games/test-game/docs/releases/1.2.3" \
  "$repo/.gf/artifacts/test-game/source/android-bundle"
cp "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gf-deliver" \
  "$repo/tool/gf-deliver"
chmod 0755 "$repo/tool/gf-deliver"
cat >"$repo/tool/gf-workflow" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == 'assert-release-target test-game 1.2.3+7' ]] || exit 1
[[ "${GF_TEST_WRONG_REVISION:-false}" != true ]] || { echo wrong-requested-revision >&2; exit 1; }
EOF
chmod 0755 "$repo/tool/gf-workflow"


cat >"$repo/config/release-automation.json" <<'EOF'
{"publisherProfile":{"closedTrack":"alpha","testerGroup":"testers@example.invalid"}}
EOF
cat >"$repo/games/test-game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
EOF
cat >"$repo/games/test-game/game.yaml" <<'EOF'
id: test-game
publishing_eligible: true
android_application_id: com.example.test_game
capability_profile: local_only_no_sdk
android_upload_certificate_sha256: AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA
play_app_signing_status: active
EOF
cat >"$repo/games/test-game/docs/releases/1.2.3/release-state.json" <<'EOF'
{
  "schemaVersion":2,"game":"test-game","versionName":"1.2.3","versionCode":7,
  "state":"MVP_FROZEN",
  "automationContract":{
    "active":true,
    "allowedActions":["create_play_app_with_approved_identity","update_play_listing",
      "submit_evidence_derived_test_declarations","assign_configured_tester_group",
      "start_closed_test"],
    "allowedTracks":["alpha"],"capabilityProfile":"local_only_no_sdk",
    "package":"com.example.test_game",
    "productProfile":{"commercialModel":"free","targetAgeGroups":["18_plus"]},
    "prohibitedActions":["publish_production","enable_paid_service",
      "change_free_or_paid_posture","change_package_identity",
      "expand_audience_or_markets","add_sdk_data_or_permission_scope"],
    "testerGroup":"testers@example.invalid"
  },
  "external":{"playAppSigningStatus":"active",
    "playAppSigningCertificateSha256":"BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB:BB"}
}
EOF

artifact="$repo/.gf/artifacts/test-game/source/android-bundle/app-release.aab"
printf 'immutable-signed-aab\n' >"$artifact"
artifact_sha="$(sha256sum "$artifact" | awk '{print $1}')"
relative_artifact="${artifact#"$repo/"}"
printf '%s  %s\n' "$artifact_sha" "$relative_artifact" >"$artifact.sha256"
contract_sha="$(jq -cS .automationContract \
  "$repo/games/test-game/docs/releases/1.2.3/release-state.json" | sha256sum | awk '{print $1}')"
signing_receipt="$repo/.gf/artifacts/test-game/source/android-bundle/signing-receipt.json"
jq -n --arg artifact "$artifact" --arg sha "$artifact_sha" --arg contract "$contract_sha" '
  {game:"test-game",package:"com.example.test_game",versionName:"1.2.3",versionCode:7,
   signedArtifact:$artifact,signedArtifactSha256:$sha,
   uploadCertificateSha256:"AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA",
   contractSha256:$contract,capabilityProfile:"local_only_no_sdk",
   verification:{contractMatched:true,signedPayloadMatchedUnsignedArtifact:true,
     uploadCertificateMatched:true}}' >"$signing_receipt"
signing_receipt_sha="$(sha256sum "$signing_receipt" | awk '{print $1}')"
jq -n --arg artifact "$artifact" --arg sha "$artifact_sha" \
  --arg contract "$contract_sha" --arg signing "$signing_receipt" \
  --arg signingSha "$signing_receipt_sha" '
  {game:"test-game",package:"com.example.test_game",versionName:"1.2.3",versionCode:7,
   artifact:$artifact,artifactSha256:$sha,
   uploadCertificateSha256:"AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA",
   contractSha256:$contract,capabilityProfile:"local_only_no_sdk",
   capabilityInventorySha256:"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc",
   releasePermissions:["com.example.test_game.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"],
   signingReceipt:$signing,signingReceiptSha256:$signingSha}' >"$artifact.receipt.json"
printf '%s\n' "$relative_artifact" >"$repo/.gf/artifacts/test-game/latest-android-bundle"

cat >"$repo/tool/gf-google" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf '%s\n' "$*" >>"$repo/calls"
request="${GF_DELIVERY_REQUEST:-}"
case "$*" in
  auth)
    if [[ -f "$repo/auth-needed" ]]; then
      echo 'error: Google authentication expired' >&2
      exit 1
    fi
    jq -n '{authenticated:true,serviceAccount:"test@example.invalid",tokenPrinted:false}'
    ;;
  "play status test-game")
    if [[ -f "$repo/api-unavailable" ]]; then
      echo '{"error":{"code":503,"status":"UNAVAILABLE"}}' >&2
      exit 1
    fi
    [[ -f "$repo/app-exists" ]] || { echo 'error: Play app not found' >&2; exit 1; }
    if [[ -f "$repo/published" ]]; then
      jq -n --arg sha "$(jq -r .artifactSha256 "$request")" '
        {package:"com.example.test_game",
         tracks:[{track:"alpha",releases:[{status:"completed",versionCodes:["7"]}]}],
         bundles:[{versionCode:7,sha256:$sha}]}'
    elif [[ -f "$repo/draft-released" ]]; then
      jq -n --arg sha "$(jq -r .artifactSha256 "$request")" '
        {package:"com.example.test_game",
         tracks:[{track:"alpha",releases:[{status:"draft",versionCodes:["7"]}]}],
         bundles:[{versionCode:7,sha256:$sha}]}'
    else
      jq -n '{package:"com.example.test_game",tracks:[],bundles:[]}'
    fi
    ;;
  "play testers status test-game alpha")
    if [[ -f "$repo/published" || -f "$repo/draft-released" ]]; then
      jq -n '{package:"com.example.test_game",track:"alpha",googleGroups:["testers@example.invalid"]}'
    else
      jq -n '{package:"com.example.test_game",track:"alpha",googleGroups:[]}'
    fi
    ;;
  "play listing plan test-game")
    if [[ -f "$repo/slow" ]]; then
      touch "$repo/slow-entered"
      for _ in {1..600}; do
        [[ ! -f "$repo/slow-release" ]] || break
        sleep 0.1
      done
      [[ -f "$repo/slow-release" ]] || exit 1
    fi
    if [[ -f "$repo/listing-synced" ]]; then changed=false; else changed=true; fi
    jq -n --argjson changed "$changed" '
      {apiContentSha256:"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
       changed:$changed,desired:{dataSafetyCsv:{requestBodySha256:
       "dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"}}}'
    ;;
  "play listing sync test-game --commit --confirm listing:com.example.test_game:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    touch "$repo/listing-synced"
    jq -n '{committed:true,changed:true}'
    ;;
  play\ publish\ test-game\ alpha\ completed*)
    printf 'publish\n' >>"$repo/mutations"
    if [[ -f "$repo/draft-app" ]]; then
      echo 'error: Only releases with status draft may be created on draft app.' >&2
      exit 1
    fi
    if [[ -f "$repo/fail-publish-once" ]]; then
      rm "$repo/fail-publish-once"
      echo 'error: simulated interrupted publish' >&2
      exit 1
    fi
    touch "$repo/published"
    jq -n --arg sha "$(jq -r .artifactSha256 "$request")" \
      '{committed:true,package:"com.example.test_game",versionCode:7,
        track:"alpha",status:"completed",artifactSha256:$sha,
        testerGroup:"testers@example.invalid"}'
    ;;
  play\ publish\ test-game\ alpha\ draft*)
    printf 'publish-draft\n' >>"$repo/mutations"
    touch "$repo/draft-released"
    jq -n --arg sha "$(jq -r .artifactSha256 "$request")" \
      '{committed:true,package:"com.example.test_game",versionCode:7,
        track:"alpha",status:"draft",artifactSha256:$sha,
        testerGroup:"testers@example.invalid"}'
    ;;
  *) echo "unexpected Google call: $*" >&2; exit 2 ;;
esac
EOF
chmod 0755 "$repo/tool/gf-google"

cat >"$repo/tool/gf-play-console" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf '%s\n' "$*" >>"$repo/console-calls"
case "$*" in
  "app ensure test-game") touch "$repo/app-exists"; jq -n '{complete:true,created:true,playAppId:"123456789"}' ;;
  "app-signing ensure test-game") jq -n '{status:"active",certificateSha256:"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}' ;;
  "declarations ensure test-game") jq -n '{complete:true,contentRating:"complete",declarations:"complete"}' ;;
  "first-release ensure test-game")
    if [[ -f "$repo/allow-first-release" ]]; then
      touch "$repo/published"
      if [[ -f "$repo/review-pending" ]]; then
        jq -n '{complete:true,submitted:true,productionMutated:false,
          checks:{submissionState:"changes_in_review"}}'
      else
        jq -n '{complete:true,submitted:true,productionMutated:false,
          checks:{submissionState:"active_available"}}'
      fi
    else
      echo 'error: AGENT_ACTION_REQUIRED: submit existing Alpha draft in the authenticated persistent browser' >&2
      exit 1
    fi
    ;;
  *) exit 2 ;;
esac
EOF
chmod 0755 "$repo/tool/gf-play-console"

# Every forbidden executable is a tripwire. Delivery must use only the Google
# and Console transport adapters above.
for forbidden in gf-release gf-verify gf-runtime-16k gf-signer; do
  cat >"$repo/tool/$forbidden" <<'EOF'
#!/usr/bin/env bash
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf '%s\n' "$0 $*" >>"$repo/forbidden-called"
exit 97
EOF
  chmod 0755 "$repo/tool/$forbidden"
done
cat >"$repo/tool/gf" <<'EOF'
#!/usr/bin/env bash
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf '%s\n' "$*" >>"$repo/forbidden-called"
exit 97
EOF
chmod 0755 "$repo/tool/gf"

run_json() { (cd "$repo" && ./tool/gf-deliver test-game 1.2.3 --json); }

# Hold the network operation until progress has been observed, independently
# of how quickly the process reaches it on a busy test host.
touch "$repo/slow"
run_json >"$repo/long.out" &
long_pid=$!
for _ in {1..600}; do
  [[ ! -f "$repo/slow-entered" ]] || break
  kill -0 "$long_pid" 2>/dev/null || break
  sleep 0.1
done
[[ -f "$repo/slow-entered" ]] || {
  echo 'delivery did not reach the simulated network operation' >&2
  exit 1
}
kill -0 "$long_pid" 2>/dev/null || {
  echo 'delivery did not remain active during the simulated long operation' >&2
  exit 1
}
grep -q '"stage":"listing","status":"started"' "$repo/long.out" || {
  echo 'JSON progress was not emitted before the long operation' >&2
  exit 1
}
touch "$repo/slow-release"
wait "$long_pid"
long_pid=""
rm "$repo/slow"
jq -s -e 'last | .type=="result" and .outcome=="delivered" and
  .productionMutated==false' "$repo/long.out" >/dev/null
grep -Fxq 'app ensure test-game' "$repo/console-calls"
[[ "$(grep -c '^publish$' "$repo/mutations")" == 1 ]]
[[ ! -e "$repo/forbidden-called" ]]

# A completed delivery is a live-verified no-op and repeats no mutation.
before_mutations="$(wc -l <"$repo/mutations")"
run_json >"$repo/noop.out"
jq -s -e 'last | .outcome=="no-op" and .code=="DELIVERY_ALREADY_COMPLETE" and
  .track=="alpha" and .testerGroup=="testers@example.invalid"' \
  "$repo/noop.out" >/dev/null
[[ "$(wc -l <"$repo/mutations")" == "$before_mutations" ]]

# Unrelated tooling/documentation/evidence changes do not invalidate the
# content-addressed AAB delivery identity.
mkdir -p "$repo/docs"
printf 'transport notes changed after qualification\n' >"$repo/docs/delivery.md"
run_json >"$repo/post-tooling-change.out"
jq -s -e 'last | .outcome=="no-op" and .artifactSha256==
  "'"$artifact_sha"'"' "$repo/post-tooling-change.out" >/dev/null
[[ "$(wc -l <"$repo/mutations")" == "$before_mutations" ]]

# Resume after the listing checkpoint without repeating that mutation.
rm -rf "$repo/.gf/deliveries" "$repo/published" "$repo/listing-synced"
: >"$repo/calls"
: >"$repo/mutations"
touch "$repo/fail-publish-once"
set +e
run_json >"$repo/interrupted.out"
interrupted_status=$?
set -e
[[ "$interrupted_status" == 1 ]]
jq -s -e 'last | .code=="PLAY_MUTATION_FAILED"' "$repo/interrupted.out" >/dev/null
[[ "$(grep -c '^play listing sync ' "$repo/calls")" == 1 ]]
run_json >"$repo/resumed.out"
jq -s -e 'last | .outcome=="delivered"' "$repo/resumed.out" >/dev/null
[[ "$(grep -c '^play listing sync ' "$repo/calls")" == 1 ]]
[[ "$(grep -c '^publish$' "$repo/mutations")" == 2 ]]

# A draft Play app commits the AAB once, then resumes after the agent-operated
# first-publication submission without repeating the draft mutation.
rm -rf "$repo/.gf/deliveries" "$repo/published" "$repo/listing-synced" \
  "$repo/draft-released"
: >"$repo/calls"
: >"$repo/mutations"
touch "$repo/draft-app"
set +e
run_json >"$repo/draft-first.out"
draft_first_status=$?
set -e
[[ "$draft_first_status" == 1 ]]
jq -s -e 'last | .code=="AGENT_ACTION_REQUIRED" and
  .classification=="AUTO_WITHIN_CONTRACT"' "$repo/draft-first.out" >/dev/null
[[ "$(grep -c '^publish-draft$' "$repo/mutations")" == 1 ]]
touch "$repo/allow-first-release" "$repo/review-pending"
set +e
run_json >"$repo/draft-resumed.out"
draft_pending_status=$?
set -e
[[ "$draft_pending_status" == 1 ]]
jq -s -e 'last | .code=="PLAY_REVIEW_PENDING" and
  .classification=="WAIT_EXTERNAL" and
  .externalWait=="Google Play first-release review"' \
  "$repo/draft-resumed.out" >/dev/null
jq -e '.completedStages.complete == null and
  .completedStages.first_publication_submission.complete == true' \
  "$repo/.gf/deliveries/com.example.test_game/7/$artifact_sha/journal.json" >/dev/null
[[ "$(grep -c '^publish-draft$' "$repo/mutations")" == 1 ]]
rm "$repo/review-pending"
run_json >"$repo/draft-reviewed.out"
jq -s -e 'last | .outcome=="no-op" and
  .code=="DELIVERY_ALREADY_COMPLETE" and .productionMutated==false' \
  "$repo/draft-reviewed.out" >/dev/null
[[ "$(grep -c '^publish-draft$' "$repo/mutations")" == 1 ]]
rm "$repo/draft-app" "$repo/allow-first-release" "$repo/draft-released"

# Authentication produces exactly one concise HUMAN_ASSIST result.
rm -rf "$repo/.gf/deliveries" "$repo/published"
touch "$repo/auth-needed"
set +e
run_json >"$repo/auth.out"
auth_status=$?
set -e
[[ "$auth_status" == 1 ]]
jq -s -e '[.[]|select(.type=="result" and .classification=="HUMAN_ASSIST")]|length==1' \
  "$repo/auth.out" >/dev/null
rm "$repo/auth-needed"

# A transient Play failure is not misclassified as an absent app and never
# triggers app creation or infrastructure repair.
rm -rf "$repo/.gf/deliveries"
touch "$repo/app-exists" "$repo/api-unavailable"
before_console_calls="$(wc -l <"$repo/console-calls")"
set +e
run_json >"$repo/api-unavailable.out"
api_unavailable_status=$?
set -e
[[ "$api_unavailable_status" == 1 ]]
jq -s -e 'last | .code=="PLAY_READBACK_FAILED" and
  .classification=="BLOCKED"' "$repo/api-unavailable.out" >/dev/null
[[ "$(wc -l <"$repo/console-calls")" == "$before_console_calls" ]]
[[ ! -e "$repo/forbidden-called" ]]
rm "$repo/api-unavailable"

# Missing inputs fail locally in under five seconds and name their producer.
mv "$artifact" "$artifact.missing"
start_ns="$(date +%s%N)"
set +e
run_json >"$repo/missing.out"
missing_status=$?
set -e
elapsed_ms=$(( ($(date +%s%N) - start_ns) / 1000000 ))
[[ "$missing_status" == 1 && "$elapsed_ms" -lt 5000 ]]
jq -s -e 'last | .code=="MISSING_DELIVERY_INPUT" and
  any(.missingInputs[]; .name=="signed_aab" and
    .producerCommand=="./tool/gf build test-game android-bundle")' \
  "$repo/missing.out" >/dev/null
mv "$artifact.missing" "$artifact"

# A valid older candidate cannot satisfy the newer requested revision.
before_calls="$(wc -l <"$repo/calls")"
if GF_TEST_WRONG_REVISION=true run_json >"$repo/wrong-revision.out"; then exit 1; fi
jq -s -e 'last | .code=="RELEASE_TARGET_MISMATCH"' "$repo/wrong-revision.out" >/dev/null
[[ "$(wc -l <"$repo/calls")" == "$before_calls" ]]

# Production is unavailable and rejected before auth or any mutation.
jq '.publisherProfile.closedTrack="production"' \
  "$repo/config/release-automation.json" >"$repo/config/release-automation.tmp"
mv "$repo/config/release-automation.tmp" "$repo/config/release-automation.json"
before_calls="$(wc -l <"$repo/calls")"
set +e
run_json >"$repo/production.out"
production_status=$?
set -e
[[ "$production_status" == 1 ]]
jq -s -e 'last | .code=="PROHIBITED_DELIVERY_SCOPE"' "$repo/production.out" >/dev/null
[[ "$(wc -l <"$repo/calls")" == "$before_calls" ]]
[[ ! -e "$repo/forbidden-called" ]]

echo 'gf deliver focused tests: PASS'
