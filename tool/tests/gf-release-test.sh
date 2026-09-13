#!/usr/bin/env bash
set -euo pipefail
umask 0077

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
release_tool="$repo_root/tool/gf-release"
focus=all
if [[ $# -gt 0 ]]; then
  [[ $# -eq 2 && "$1" == --focus ]] || {
    echo 'Usage: gf-release-test.sh [--focus receipt-reuse|delegated-authority|catalogue-fast-path]' >&2
    exit 2
  }
  focus="$2"
  [[ "$focus" == receipt-reuse || "$focus" == delegated-authority ||
    "$focus" == catalogue-fast-path ]] || {
    echo "unknown release-test focus: $focus" >&2
    exit 2
  }
fi
fixture="$(mktemp -d /tmp/gf-release-test.XXXXXXXX)"
test_sentinel="$fixture/.gf-release-tools-test-sentinel"
trap 'chmod -R u+w -- "$fixture" 2>/dev/null || true; rm -r -- "$fixture"' EXIT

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
  grep -Fq -- "$expected" <<<"$output" ||
    fail "failure did not contain '$expected': $output"
}

mkdir -p \
  "$fixture/config" \
  "$fixture/games/legacy-game/docs/releases/0.9.0" \
  "$fixture/games/legacy-game/docs/design" \
  "$fixture/games/init-game/android/app" \
  "$fixture/games/init-game/docs/design" \
  "$fixture/games/test-game/docs/releases/1.2.3" \
  "$fixture/games/test-game/docs/design" \
  "$fixture/games/test-game/publishing/play" \
  "$fixture/games/test-game/publishing/play/content-rating/questionnaires" \
  "$fixture/games/test-game/publishing/play/content-rating/results" \
  "$fixture/games/test-game/store-assets" \
  "$fixture/schemas" \
  "$fixture/tool" \
  "$fixture/tools/k8s/release"

printf '.gf/\n.gf-release-tools-test-sentinel\n' > "$fixture/.gitignore"

cp "$repo_root/config/release-automation.json" "$fixture/config/release-automation.json"
cp "$repo_root/config/android-release-policy.json" "$fixture/config/android-release-policy.json"
cp "$repo_root/config/google-publishing.conf" "$fixture/config/google-publishing.conf"
cp "$repo_root/schemas/play-store.schema.json" "$fixture/schemas/play-store.schema.json"
cp "$repo_root/schemas/play-data-safety-declaration.schema.json" \
  "$fixture/schemas/play-data-safety-declaration.schema.json"
cp "$repo_root/schemas/play-content-rating-questionnaire.schema.json" \
  "$fixture/schemas/play-content-rating-questionnaire.schema.json"
cp "$repo_root/schemas/play-content-rating-result.schema.json" \
  "$fixture/schemas/play-content-rating-result.schema.json"
cp "$repo_root/schemas/play-console-readiness-evidence.schema.json" \
  "$fixture/schemas/play-console-readiness-evidence.schema.json"
cp "$repo_root/schemas/play-app-bootstrap-evidence.schema.json" \
  "$fixture/schemas/play-app-bootstrap-evidence.schema.json"
cp "$repo_root/tool/gf-content-rating" "$fixture/tool/gf-content-rating"
chmod +x "$fixture/tool/gf-content-rating"
jq '.publisherProfile.testerGroup = "factory-testers@example.com" |
    .publisherProfile.privacyPolicyUrl = "https://example.com/test-game/privacy"' \
  "$fixture/config/release-automation.json" > "$fixture/config/release-automation.json.tmp"
mv -f -- "$fixture/config/release-automation.json.tmp" "$fixture/config/release-automation.json"

cat > "$fixture/games/test-game/game.yaml" <<'EOF'
id: test-game
publishing_eligible: true
android_application_id: com.polarthread.testgame
play_app_name: Test Game
play_console_app_id: "123456789"
play_app_signing_status: active
play_support_email: play@example.com
capability_profile: local_only_no_sdk
debug_smoke_semantics: test-game game ready
android_app_signing_classical_certificate_sha256: 11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11
android_upload_certificate_sha256: 33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33
release_signing_configured: true
EOF

cat > "$fixture/games/init-game/game.yaml" <<'EOF'
id: init-game
status: prototype
engine: flame
publishing_eligible: false
android_application_id: dev.gamesfactory.prototype.init_game
play_app_name: Init Game
play_support_email: play@example.com
capability_profile: local_only_no_sdk
release_signing_configured: false
debug_smoke_semantics: Init Game ready
EOF
cat > "$fixture/games/init-game/pubspec.yaml" <<'EOF'
name: init_game
version: 0.1.0+1
EOF
cat > "$fixture/games/init-game/docs/design/brief.md" <<'EOF'
---
type: games-factory-note-pointer
status: active
game: init-game
gf_note_id: games-factory:init-game:design-brief
vault_path: Work/GamesFactory/Games/init-game/brief.md
gf_source_content_sha256: aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
gf_sync_base_sha256: aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
---

Approved design proposal pending owner receipt.
EOF
cat > "$fixture/games/init-game/android/app/build.gradle.kts" <<'EOF'
android {
    defaultConfig {
        applicationId = "dev.gamesfactory.prototype.init_game"
    }
}
EOF

cat > "$fixture/games/test-game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
EOF

cat > "$fixture/games/legacy-game/game.yaml" <<'EOF'
id: legacy-game
android_application_id: com.polarthread.legacygame
play_app_name: Legacy Game
play_support_email: play@example.com
capability_profile: local_only_no_sdk
debug_smoke_semantics: legacy-game game ready
android_app_signing_classical_certificate_sha256: 22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22:22
release_signing_configured: true
EOF
cat > "$fixture/games/legacy-game/pubspec.yaml" <<'EOF'
name: legacy_game
version: 0.9.0+4
EOF
mkdir -p "$fixture/games/legacy-game/lib" "$fixture/games/test-game/lib"
printf '%s\n' 'const reviewedLoop = "legacy";' > \
  "$fixture/games/legacy-game/lib/reviewed-loop.dart"
printf '%s\n' 'const reviewedLoop = "accepted";' > \
  "$fixture/games/test-game/lib/reviewed-loop.dart"
jq '
  .game = "legacy-game" |
  .versionName = "0.9.0" |
  .versionCode = 4 |
  .schemaVersion = 2 |
  .state = "CLOSED_TEST_PREPARED" |
  .currentHumanDecision = null |
  .humanAssist = [] |
  .automationContract.active = true |
  .automationContract.allowedActions = [
    "build_sign_and_qualify_candidate",
    "update_play_listing",
    "submit_evidence_derived_test_declarations",
    "record_observed_console_readiness",
    "upload_internal",
    "verify_play_generated_apks",
    "assign_configured_tester_group",
    "start_closed_test",
    "monitor_internal_and_closed_tracks"
  ] |
  .automationContract.package = "com.polarthread.legacygame" |
  .automationContract.productProfile.appName = "Legacy Game" |
  .automationContract.productProfile.supportEmail = "play@example.com" |
  .automationContract.testerGroup = "factory-testers@example.com" |
  .candidate = {
    gitCommit:null,sourceSha256:("a" * 64),artifactSha256:("b" * 64),
    reproducible:false,provenanceNote:"legacy fixture without retained proof"
  } |
  .evidence = {designDecision:null,prototypeReview:null,
    prototypeDisposition:null,candidateReview:null} |
  .external = {
    appStatus:"published",playAppId:"987654321",
    internalTrack:{name:"internal",status:"completed",versionCode:4},
    closedTrack:{name:"alpha",status:"draft",versionCode:4}
  }
' "$repo_root/games/program-pulse/docs/releases/0.1.0/release-state.json" > \
  "$fixture/games/legacy-game/docs/releases/0.9.0/release-state.json"

cat > "$fixture/games/test-game/publishing/play/store.json" <<'EOF'
{
  "$schema": "../../../../schemas/play-store.schema.json",
  "schemaVersion": 2,
  "details": {"defaultLanguage": "en-US"},
  "listings": [{
    "language": "en-US",
    "title": "Test Game",
    "shortDescription": "Fixture short description",
    "fullDescription": "Fixture full description",
    "video": null
  }],
  "assets": {
    "icon": "store-assets/icon.png",
    "featureGraphic": "store-assets/feature.png",
    "phoneScreenshots": [
      "store-assets/phone-1.png",
      "store-assets/phone-2.png"
    ]
  },
  "dataSafetyCsv": "publishing/play/data-safety.csv",
  "dataSafetyDeclaration": "publishing/play/data-safety-declaration.json",
  "contentRatingQuestionnaire": null,
  "contentRatingResult": null,
  "privacyPolicyUrl": "https://example.com/test-game/privacy"
}
EOF
for input in icon.png feature.png phone-1.png phone-2.png; do
  printf 'fixture %s\n' "$input" > "$fixture/games/test-game/store-assets/$input"
done
printf '%s\n' \
  'Question ID (machine readable),Response ID (machine readable),Response value,Answer requirement,Human-friendly question label' \
  'PSL_DATA_COLLECTION_COLLECTS_PERSONAL_DATA,,FALSE,REQUIRED,Does your app collect or share any of the required user data types?' \
  > "$fixture/games/test-game/publishing/play/data-safety.csv"
jq -n '
  {"$schema":"../../../../schemas/play-data-safety-declaration.schema.json",
   schemaVersion:1,package:"com.polarthread.testgame",versionName:"1.2.3",
   versionCode:7,capabilityProfile:"local_only_no_sdk",
   dataPractices:{collectsOrSharesRequiredUserData:false,dataTypeResponseIds:[]}}
' > "$fixture/games/test-game/publishing/play/data-safety-declaration.json"

jq '
  .game = "test-game" |
  .versionName = "1.2.3" |
  .versionCode = 7 |
  .schemaVersion = 2 |
  .state = "MVP_FROZEN" |
  .humanAssist = [] |
  .automationContract.active = true |
  .automationContract.allowedActions = [
    "build_sign_and_qualify_candidate",
    "update_play_listing",
    "submit_evidence_derived_test_declarations",
    "record_observed_console_readiness",
    "upload_internal",
    "verify_play_generated_apks",
    "assign_configured_tester_group",
    "start_closed_test",
    "monitor_internal_and_closed_tracks"
  ] |
  .automationContract.package = "com.polarthread.testgame" |
  .automationContract.productProfile.appName = "Test Game" |
  .automationContract.productProfile.supportEmail = "play@example.com" |
  .automationContract.allowedTracks = ["internal", "alpha"] |
  .automationContract.testerGroup = "factory-testers@example.com" |
  .candidate = null |
  .evidence = {designDecision:null,prototypeReview:null,
    prototypeDisposition:null,candidateReview:null} |
  .external = {appStatus: "draft", playAppId: "123456789"}
' "$repo_root/games/program-pulse/docs/releases/0.1.0/release-state.json" > \
  "$fixture/games/test-game/docs/releases/1.2.3/release-state.json"

create_product_evidence() {
  local game="$1" version="$2" version_code="$3" package="$4" create_candidate="$5"
  local state brief execution source artifact artifact_sha device_root ui_xml ui_sha screenshot screenshot_sha
  local device_log device_log_sha handoff_tmp handoff handoff_sha brief_sha execution_sha
  local artifact_relative artifact_checksum artifact_receipt
  local contract_sha review_tmp review_sha review_relative decision_tmp decision_sha decision_relative
  local disposition_tmp disposition_sha disposition_relative candidate_tmp candidate_sha candidate_relative
  local bound_source bound_source_relative bound_source_sha
  state="$fixture/games/$game/docs/releases/$version/release-state.json"
  brief="$fixture/games/$game/docs/design/brief.md"
  execution="$fixture/games/$game/docs/releases/$version/release-execution.md"
  bound_source_relative="games/$game/lib/reviewed-loop.dart"
  bound_source="$fixture/$bound_source_relative"
  bound_source_sha="$(sha256sum "$bound_source" | awk '{print $1}')"
  source="$(printf '%064d' 0 | tr '0' c)"
  artifact="$fixture/.gf/artifacts/$game/$source/android/app-debug.apk"
  mkdir -p "$(dirname "$artifact")"
  printf '%s\n' \
    '---' \
    'type: games-factory-note-pointer' \
    'status: active' \
    "game: $game" \
    "gf_note_id: games-factory:$game:design-brief" \
    "vault_path: Work/GamesFactory/Games/$game/brief.md" \
    'gf_source_content_sha256: aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' \
    'gf_sync_base_sha256: aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' \
    '---' \
    '' \
    "Approved $game mechanic, scope, G1 criteria, and original assets." > "$brief"
  printf 'debug artifact for %s\n' "$game" > "$artifact"
  artifact_sha="$(sha256sum "$artifact" | awk '{print $1}')"
  artifact_relative=".gf/artifacts/$game/$source/android/app-debug.apk"
  artifact_checksum="$artifact.sha256"
  artifact_receipt="$artifact.receipt.json"
  printf '%s  %s\n' "$artifact_sha" "$artifact_relative" > "$artifact_checksum"
  jq -n --arg game "$game" --arg source "$source" \
    --arg artifactPath "$game/$source/android/app-debug.apk" \
    --arg artifactSha "$artifact_sha" --arg package "$package" \
    --arg version "$version" --argjson code "$version_code" '
      {schemaVersion:1,kind:"games-factory-debug-apk-host-qualification",producer:"gf-device-host",
       game:$game,sourceSha256:$source,artifactPath:$artifactPath,
       artifactSha256:$artifactSha,package:$package,versionName:$version,
       versionCode:$code,debugSignerCertificateSha256:("d" * 64),
       buildToolsRevision:"36.0.0",qualifiedAt:"2026-09-01T00:00:00Z"}
    ' > "$artifact_receipt"
  device_root="$fixture/.gf/evidence/$game/device-review/$artifact_sha"
  mkdir -p "$device_root/files" "$device_root/manifests"
  ui_xml="$device_root/files/ui.xml"
  screenshot="$device_root/files/screenshot.png"
  device_log="$device_root/files/app.log"
  printf '<hierarchy game="%s"/>\n' "$game" > "$ui_xml"
  printf 'fixture png for %s\n' "$game" > "$screenshot"
  printf 'foreground marker and no fatal logs for %s\n' "$game" > "$device_log"
  ui_sha="$(sha256sum "$ui_xml" | awk '{print $1}')"
  screenshot_sha="$(sha256sum "$screenshot" | awk '{print $1}')"
  device_log_sha="$(sha256sum "$device_log" | awk '{print $1}')"
  handoff_tmp="$device_root/manifests/pending.json"
  jq -n --arg game "$game" --arg artifact ".gf/artifacts/$game/$source/android/app-debug.apk" \
    --arg artifactSha "$artifact_sha" --arg source "$source" --arg package "$package" \
    --arg version "$version" --argjson code "$version_code" \
    --arg xml ".gf/evidence/$game/device-review/$artifact_sha/files/ui.xml" \
    --arg xmlSha "$ui_sha" \
    --arg png ".gf/evidence/$game/device-review/$artifact_sha/files/screenshot.png" \
    --arg pngSha "$screenshot_sha" \
    --arg log ".gf/evidence/$game/device-review/$artifact_sha/files/app.log" \
    --arg logSha "$device_log_sha" --arg marker "$game game ready" '
      {"$schema":"../../../../../../schemas/device-review-handoff.schema.json",
       schemaVersion:1,kind:"games-factory-device-review-handoff",game:$game,
       capturedAt:"2026-09-01T00:00:00Z",
       device:{label:"Fixture Android device",adbSerial:"fixture-adb",
         hardwareSerial:"fixture-device",productDevice:"fixture-product",
         manufacturer:"Fixture",model:"Fixture Phone",apiLevel:36,identityVerified:true},
       artifact:{path:$artifact,sha256:$artifactSha,sourceSha256:$source,
         package:$package,versionName:$version,versionCode:$code,
         debugSignerCertificateSha256:("d" * 64)},
       evidence:[
         {kind:"sanitizedUiXml",path:$xml,sha256:$xmlSha,mediaType:"application/xml"},
         {kind:"screenshotPng",path:$png,sha256:$pngSha,mediaType:"image/png"},
         {kind:"boundedAppLog",path:$log,sha256:$logSha,
           mediaType:"text/plain; charset=utf-8"}],
       foregroundPackage:$package,semanticMarker:$marker,technicalSmokePassed:true}
    ' > "$handoff_tmp"
  handoff_sha="$(sha256sum "$handoff_tmp" | awk '{print $1}')"
  handoff="$device_root/manifests/$handoff_sha.json"
  mv -f -- "$handoff_tmp" "$handoff"
  chmod 0444 "$handoff" "$ui_xml" "$screenshot" "$device_log"
  printf 'Explicit owner approval and GO for %s %s %s %s.\n' \
    "$package" "$source" "$artifact_sha" "$version" > "$execution"
  brief_sha="$(sha256sum "$brief" | awk '{print $1}')"
  execution_sha="$(sha256sum "$execution" | awk '{print $1}')"
  contract_sha="$(jq -Sc .automationContract "$state" | sha256sum | awk '{print $1}')"

  review_tmp="$(dirname "$state")/evidence/reviews/prototype-pending.json"
  mkdir -p "$(dirname "$review_tmp")"
  jq -n --arg game "$game" --arg version "$version" --argjson code "$version_code" \
    --arg brief "games/$game/docs/design/brief.md" --arg briefSha "$brief_sha" \
    --arg execution "games/$game/docs/releases/$version/release-execution.md" \
    --arg executionSha "$execution_sha" --arg boundSource "$bound_source_relative" \
    --arg boundSourceSha "$bound_source_sha" --arg source "$source" \
    --arg artifact ".gf/artifacts/$game/$source/android/app-debug.apk" \
    --arg artifactSha "$artifact_sha" --arg package "$package" '
      {"$schema":"../../../../../../../schemas/release-review-receipt.schema.json",
       schemaVersion:1,kind:"prototype-independent-review",game:$game,
       versionName:$version,versionCode:$code,reviewedOn:"2026-08-31",
       reviewer:{identity:"fixture-independent-agent",role:"independent_agent_reviewer",
         independence:"separate deterministic fixture reviewer"},
       provenance:"legacy-migration",result:"PASS",
       binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:null,
         source:{gitCommit:null,gitTree:null,sourceSha256:$source},
         artifact:{kind:"debug-apk",path:$artifact,sha256:$artifactSha,
           sourceSha256:$source,package:$package,versionName:$version,versionCode:$code}},
       checks:["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] |
         map({id:.,result:"PASS",detail:(. + " fixture passed")}),
       evidence:[{path:$brief,sha256:$briefSha},{path:$execution,sha256:$executionSha},
         {path:$boundSource,sha256:$boundSourceSha}]}
    ' > "$review_tmp"
  review_sha="$(sha256sum "$review_tmp" | awk '{print $1}')"
  review_relative="games/$game/docs/releases/$version/evidence/reviews/$review_sha.json"
  mv -f -- "$review_tmp" "$fixture/$review_relative"

  decision_tmp="$(dirname "$state")/evidence/decisions/design-pending.json"
  mkdir -p "$(dirname "$decision_tmp")"
  jq -n --arg game "$game" --arg version "$version" \
    --arg brief "games/$game/docs/design/brief.md" --arg briefSha "$brief_sha" \
    --arg execution "games/$game/docs/releases/$version/release-execution.md" \
    --arg executionSha "$execution_sha" '
      {"$schema":"../../../../../../../schemas/release-decision-receipt.schema.json",
       schemaVersion:1,kind:"core-design-decision",game:$game,recordedVersion:$version,
       decidedOn:"2026-09-01",decisionMaker:{identity:"Fixture owner",role:"product_owner"},
       provenance:"legacy-migration",outcome:"APPROVE",
       binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:null,
         source:{gitCommit:null,gitTree:null,sourceSha256:$briefSha},prototypeReview:null,
         reviewedArtifact:null,deviceReview:null},
       checks:["core_mechanic","prototype_scope","success_pivot_kill","originality_assets"] |
         map({id:.,result:"PASS",detail:(. + " explicitly approved")}),
       evidence:[{path:$brief,sha256:$briefSha},{path:$execution,sha256:$executionSha}]}
    ' > "$decision_tmp"
  decision_sha="$(sha256sum "$decision_tmp" | awk '{print $1}')"
  decision_relative="games/$game/docs/releases/$version/evidence/decisions/$decision_sha.json"
  mv -f -- "$decision_tmp" "$fixture/$decision_relative"

  disposition_tmp="$(dirname "$state")/evidence/decisions/prototype-pending.json"
  jq -n --arg game "$game" --arg version "$version" --argjson code "$version_code" \
    --arg brief "games/$game/docs/design/brief.md" --arg briefSha "$brief_sha" \
    --arg execution "games/$game/docs/releases/$version/release-execution.md" \
    --arg executionSha "$execution_sha" --arg boundSource "$bound_source_relative" \
    --arg boundSourceSha "$bound_source_sha" --arg source "$source" \
    --arg artifact ".gf/artifacts/$game/$source/android/app-debug.apk" \
    --arg artifactSha "$artifact_sha" --arg package "$package" \
    --arg review "$review_relative" --arg reviewSha "$review_sha" \
    --arg device ".gf/evidence/$game/device-review/$artifact_sha/manifests/$handoff_sha.json" \
    --arg deviceSha "$handoff_sha" \
    --arg contractSha "$contract_sha" '
      {"$schema":"../../../../../../../schemas/release-decision-receipt.schema.json",
       schemaVersion:1,kind:"prototype-disposition",game:$game,recordedVersion:$version,
       decidedOn:"2026-09-01",decisionMaker:{identity:"Fixture owner",role:"product_owner"},
       provenance:"legacy-migration",outcome:"GO",
       binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:$contractSha,
         source:{gitCommit:null,gitTree:null,sourceSha256:$source},
         prototypeReview:{path:$review,sha256:$reviewSha},
         reviewedArtifact:{kind:"debug-apk",path:$artifact,sha256:$artifactSha,
           sourceSha256:$source,package:$package,versionName:$version,versionCode:$code},
         deviceReview:{deviceId:"fixture-device",deviceLabel:"Fixture Android device",
           evidence:[{path:$device,sha256:$deviceSha}]}},
       checks:["device_review","core_loop","retry_motivation","product_identity","audience",
         "commercial_model","capability_scope","closed_test_authority"] |
         map({id:.,result:"PASS",detail:(. + " explicitly approved")}),
       evidence:[{path:$brief,sha256:$briefSha},{path:$execution,sha256:$executionSha},
         {path:$boundSource,sha256:$boundSourceSha}]}
    ' > "$disposition_tmp"
  disposition_sha="$(sha256sum "$disposition_tmp" | awk '{print $1}')"
  disposition_relative="games/$game/docs/releases/$version/evidence/decisions/$disposition_sha.json"
  mv -f -- "$disposition_tmp" "$fixture/$disposition_relative"

  candidate_relative=''
  candidate_sha=''
  if [[ "$create_candidate" == true ]]; then
    candidate_tmp="$(dirname "$state")/evidence/reviews/candidate-pending.json"
    jq -n --arg game "$game" --arg version "$version" --argjson code "$version_code" \
      --arg execution "games/$game/docs/releases/$version/release-execution.md" \
      --arg executionSha "$execution_sha" --arg source "$(jq -r .candidate.sourceSha256 "$state")" \
      --arg contractSha "$contract_sha" '
        {"$schema":"../../../../../../../schemas/release-review-receipt.schema.json",
         schemaVersion:1,kind:"candidate-independent-review",game:$game,
         versionName:$version,versionCode:$code,reviewedOn:"2026-09-01",
         reviewer:{identity:"fixture-independent-agent",role:"independent_agent_reviewer",
           independence:"separate deterministic fixture reviewer"},
         provenance:"legacy-migration",result:"PASS",
         binding:{brief:null,contractSha256:$contractSha,
           source:{gitCommit:null,gitTree:null,sourceSha256:$source},artifact:null},
         checks:["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] |
           map({id:.,result:"PASS",detail:(. + " fixture passed")}),
         evidence:[{path:$execution,sha256:$executionSha}]}
      ' > "$candidate_tmp"
    candidate_sha="$(sha256sum "$candidate_tmp" | awk '{print $1}')"
    candidate_relative="games/$game/docs/releases/$version/evidence/reviews/$candidate_sha.json"
    mv -f -- "$candidate_tmp" "$fixture/$candidate_relative"
  fi
  jq --arg design "$decision_relative" --arg designSha "$decision_sha" \
    --arg review "$review_relative" --arg reviewSha "$review_sha" \
    --arg disposition "$disposition_relative" --arg dispositionSha "$disposition_sha" \
    --arg candidate "$candidate_relative" --arg candidateSha "$candidate_sha" '
      .evidence = {
        designDecision:{path:$design,sha256:$designSha},
        prototypeReview:{path:$review,sha256:$reviewSha},
        prototypeDisposition:{path:$disposition,sha256:$dispositionSha},
        candidateReview:(if ($candidate | length) > 0
          then {path:$candidate,sha256:$candidateSha} else null end)
      }
    ' "$state" > "$state.tmp"
  mv -f -- "$state.tmp" "$state"
}

create_product_evidence legacy-game 0.9.0 4 com.polarthread.legacygame true
create_product_evidence test-game 1.2.3 7 com.polarthread.testgame false

fixture_state="$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
capture_relative='.gf/releases/test-game/7/evidence/play-console/captures/readiness.txt'
capture="$fixture/$capture_relative"
mkdir -p "$(dirname "$capture")"
printf 'sanitized authenticated Console readiness fixture\n' > "$capture"
capture_sha="$(sha256sum "$capture" | awk '{print $1}')"
chmod 0444 "$capture"
fixture_contract_sha="$(jq -Sc .automationContract "$fixture_state" | sha256sum | awk '{print $1}')"
test_bootstrap_observed_at="$(date -u -d '-180 seconds' +%Y-%m-%dT%H:%M:%SZ)"
test_bootstrap_observed_date="${test_bootstrap_observed_at%%T*}"
test_bootstrap_developer_id="$(sed -n 's/^play_developer_id=//p' \
  "$fixture/config/google-publishing.conf")"
test_bootstrap_certificate="$(sed -n \
  's/^android_app_signing_classical_certificate_sha256:[[:space:]]*//p' \
  "$fixture/games/test-game/game.yaml")"
test_bootstrap_capture_dir="$fixture/.gf/releases/test-game/7/evidence/play-bootstrap/captures"
mkdir -p "$test_bootstrap_capture_dir"
printf 'redacted existing Play app bootstrap observation\n' > \
  "$test_bootstrap_capture_dir/pending.txt"
test_bootstrap_capture_sha="$(sha256sum "$test_bootstrap_capture_dir/pending.txt" | awk '{print $1}')"
test_bootstrap_capture_relative=".gf/releases/test-game/7/evidence/play-bootstrap/captures/$test_bootstrap_capture_sha.txt"
mv -f -- "$test_bootstrap_capture_dir/pending.txt" \
  "$fixture/$test_bootstrap_capture_relative"
chmod 0444 "$fixture/$test_bootstrap_capture_relative"
test_bootstrap_pending="$fixture/.gf/test-game-play-bootstrap.pending.json"
jq -n --arg contract "$fixture_contract_sha" \
  --arg observedAt "$test_bootstrap_observed_at" \
  --arg developerId "$test_bootstrap_developer_id" \
  --arg certificate "$test_bootstrap_certificate" \
  --arg capture "$test_bootstrap_capture_relative" \
  --arg captureSha "$test_bootstrap_capture_sha" '
    {"$schema":"../../../../../../../schemas/play-app-bootstrap-evidence.schema.json",
     schemaVersion:1,kind:"google-play-app-bootstrap-observation",
     game:"test-game",versionName:"1.2.3",versionCode:7,
     contractSha256:$contract,package:"com.polarthread.testgame",
     appName:"Test Game",commercialModel:"free",playDeveloperId:$developerId,
     playAppId:"123456789",appStatus:"draft",
     appSigning:{status:"active",classicalCertificateSha256:$certificate},
     observedAt:$observedAt,source:"agent_operated_console",
     reference:"redacted fixture capture of the existing Play app bootstrap",
     capture:{kind:"sanitized_dom",path:$capture,sha256:$captureSha,redacted:true}}
  ' > "$test_bootstrap_pending"
test_bootstrap_sha="$(sha256sum "$test_bootstrap_pending" | awk '{print $1}')"
test_bootstrap_relative="games/test-game/docs/releases/1.2.3/evidence/play-bootstrap/$test_bootstrap_sha.json"
mkdir -p "$(dirname "$fixture/$test_bootstrap_relative")"
mv -f -- "$test_bootstrap_pending" "$fixture/$test_bootstrap_relative"
chmod 0444 "$fixture/$test_bootstrap_relative"
jq --arg evidence "$test_bootstrap_relative" --arg sha "$test_bootstrap_sha" \
  --arg contract "$fixture_contract_sha" --arg developerId "$test_bootstrap_developer_id" \
  --arg certificate "$test_bootstrap_certificate" \
  --arg observedAt "$test_bootstrap_observed_at" --arg observedDate "$test_bootstrap_observed_date" \
  --arg capture "$test_bootstrap_capture_relative" --arg captureSha "$test_bootstrap_capture_sha" '
    .external.playDeveloperId = $developerId |
    .external.playAppSigningStatus = "active" |
    .external.playAppSigningCertificateSha256 = $certificate |
    .external.lastVerified = $observedDate |
    .external.playBootstrap = {
      status:"recorded",evidence:$evidence,evidenceSha256:$sha,
      contractSha256:$contract,playAppId:"123456789",
      playDeveloperId:$developerId,appStatus:"draft",appSigningStatus:"active",
      appSigningCertificateSha256:$certificate,observedAt:$observedAt,
      source:"agent_operated_console",
      reference:"redacted fixture capture of the existing Play app bootstrap",
      capture:{kind:"sanitized_dom",path:$capture,sha256:$captureSha,redacted:true}}
  ' "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
content_prepared_at="$(date -u -d '-120 seconds' +%Y-%m-%dT%H:%M:%SZ)"
content_submitted_at="$(date -u -d '-60 seconds' +%Y-%m-%dT%H:%M:%SZ)"
content_observed_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
content_questionnaire_draft="$fixture/.gf/content-rating-questionnaire.json"
jq -n --arg briefSha "$(sha256sum "$fixture/games/test-game/docs/design/brief.md" | awk '{print $1}')" \
  --arg loopSha "$(sha256sum "$fixture/games/test-game/lib/reviewed-loop.dart" | awk '{print $1}')" \
  --arg contract "$fixture_contract_sha" --arg preparedAt "$content_prepared_at" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-questionnaire.schema.json",
    schemaVersion:1,kind:"google-play-iarc-questionnaire-declaration",
    game:"test-game",package:"com.polarthread.testgame",
    versionName:"1.2.3",versionCode:7,contractSha256:$contract,
    preparedAt:$preparedAt,
    questionnaire:{authority:"IARC",surface:"Google Play Console",locale:"en-US",
      revisionReference:"Fixture questionnaire displayed by Play Console"},
    supportEmail:"play@example.com",
    answers:[{
      questionId:"FIXTURE.VIOLENCE",consoleQuestionId:null,
      prompt:"Does this app contain violence?",
      answer:{kind:"boolean",value:false,displayedValue:"No"},
      basis:{repositoryEvidence:[
        {path:"games/test-game/docs/design/brief.md",sha256:$briefSha},
        {path:"games/test-game/lib/reviewed-loop.dart",sha256:$loopSha}],
        factualBasis:"Synthetic release fixture with no violent content."}
    }]
  }
' > "$content_questionnaire_draft"
content_questionnaire_sha="$(sha256sum "$content_questionnaire_draft" | awk '{print $1}')"
content_questionnaire_relative="publishing/play/content-rating/questionnaires/$content_questionnaire_sha.json"
content_questionnaire="$fixture/games/test-game/$content_questionnaire_relative"
mv -f -- "$content_questionnaire_draft" "$content_questionnaire"
chmod 0644 "$content_questionnaire"
content_answers_sha="$(jq -cS .answers "$content_questionnaire" | sha256sum | awk '{print $1}')"

git -C "$fixture" init -q
git -C "$fixture" config user.email gf-release-test@example.invalid
git -C "$fixture" config user.name 'Games Factory release test'
git -C "$fixture" add "games/test-game/$content_questionnaire_relative" \
  games/test-game/docs/design/brief.md games/test-game/lib/reviewed-loop.dart
git -C "$fixture" commit -qm 'test: retain exact IARC questionnaire fixture'

content_result_draft="$fixture/.gf/content-rating-result.json"
jq -n --arg contract "$fixture_contract_sha" \
  --arg questionnairePath "$content_questionnaire_relative" \
  --arg questionnaireSha "$content_questionnaire_sha" \
  --arg answersSha "$content_answers_sha" \
  --arg submittedAt "$content_submitted_at" --arg observedAt "$content_observed_at" \
  --arg capturePath "$capture_relative" --arg captureSha "$capture_sha" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-result.schema.json",
    schemaVersion:1,kind:"google-play-iarc-content-rating-observation",
    game:"test-game",package:"com.polarthread.testgame",
    versionName:"1.2.3",versionCode:7,contractSha256:$contract,
    playAppId:"123456789",
    questionnaire:{path:$questionnairePath,sha256:$questionnaireSha,
      canonicalAnswersSha256:$answersSha},
    submittedAt:$submittedAt,observedAt:$observedAt,
    source:"agent_operated_console",reference:"Fixture Play Console IARC result",
    submissionAttestation:{exactQuestionnaireSubmitted:true,answersChangedInConsole:false},
    captures:{
      questionnaireSubmission:{kind:"redacted_screenshot",path:$capturePath,
        sha256:$captureSha,redacted:true},
      ratingResult:{kind:"redacted_screenshot",path:$capturePath,
        sha256:$captureSha,redacted:true}},
    certificateReference:"fixture-iarc-certificate",
    regionalRatings:[{
      ratingAuthorityId:"TEST",ratingAuthorityName:"Fixture Rating Authority",
      territories:["ZZ"],rating:"TEST 3+",descriptors:[],interactiveElements:[]
    }]
  }
' > "$content_result_draft"
content_result_sha="$(sha256sum "$content_result_draft" | awk '{print $1}')"
content_result_relative="publishing/play/content-rating/results/$content_result_sha.json"
content_result="$fixture/games/test-game/$content_result_relative"
mv -f -- "$content_result_draft" "$content_result"
chmod 0644 "$content_result"
git -C "$fixture" add "games/test-game/$content_result_relative"
git -C "$fixture" commit -qm 'test: retain observed IARC result fixture'
jq --arg questionnaire "$content_questionnaire_relative" \
  --arg result "$content_result_relative" '
    .contentRatingQuestionnaire=$questionnaire | .contentRatingResult=$result
  ' "$fixture/games/test-game/publishing/play/store.json" > \
  "$fixture/games/test-game/publishing/play/store.json.tmp"
mv -f -- "$fixture/games/test-game/publishing/play/store.json.tmp" \
  "$fixture/games/test-game/publishing/play/store.json"
content_rating="$("$fixture/tool/gf-content-rating" validate test-game --require result)"
content_rating_control="$(jq -c '{questionnaire,result}' <<<"$content_rating")"
approved_console="$(jq -n \
  --arg contractSha256 "$fixture_contract_sha" \
  --argjson productProfile "$(jq -c .automationContract.productProfile "$fixture_state")" \
  --argjson contentRating "$content_rating_control" \
  --argjson capability "$(jq -c \
    '.capabilityProfiles.local_only_no_sdk' "$fixture/config/release-automation.json")" '
    {schemaVersion:1,game:"test-game",versionCode:7,
     contractSha256:$contractSha256,productProfile:$productProfile,
     capabilityProfile:"local_only_no_sdk",capability:$capability,
     controls:{
       privacyPolicy:"https://example.com/test-game/privacy",
       categoryAndTags:{categoryId:$productProfile.playCategoryId,
         tagIds:$productProfile.playTagIds},
       contentRating:$contentRating,
       targetAudienceAndChildDirectedContent:{
         targetAgeGroups:$productProfile.targetAgeGroups,
         childDirectedContent:$productProfile.childDirectedContent},
       ads:{containsAds:$productProfile.containsAds},
       appAccess:{value:$productProfile.appAccess},
       firstDraftToPublishedTransition:{complete:true}}}
  ')"
approved_console_sha="$(jq -Sc . <<<"$approved_console" | sha256sum | awk '{print $1}')"
console_evidence_tmp="$fixture/.gf/console-readiness-observation.json"
observed_at="$content_observed_at"
jq -n --arg approvedSha "$approved_console_sha" \
  --argjson controls "$(jq -c .controls <<<"$approved_console")" \
  --arg observedAt "$observed_at" --arg capturePath "$capture_relative" \
  --arg captureSha "$capture_sha" '
    {"$schema":"../../../../../../schemas/play-console-readiness-evidence.schema.json",
     schemaVersion:1,kind:"google-play-console-readiness-observation",
     game:"test-game",package:"com.polarthread.testgame",versionCode:7,
     playAppId:"123456789",observedAt:$observedAt,
     source:"agent_operated_console",reference:"offline release-tool fixture",
     approvedInputSha256:$approvedSha,controls:$controls,
     capture:{kind:"sanitized_dom",path:$capturePath,sha256:$captureSha}}
  ' > "$console_evidence_tmp"
console_evidence_sha="$(sha256sum "$console_evidence_tmp" | awk '{print $1}')"
console_evidence_relative="games/test-game/docs/releases/1.2.3/evidence/play-console/$console_evidence_sha.json"
mkdir -p "$(dirname "$fixture/$console_evidence_relative")"
mv -f -- "$console_evidence_tmp" "$fixture/$console_evidence_relative"
console_control="$(jq -n --arg evidence "$console_evidence_relative" \
  --arg sha "$console_evidence_sha" --arg approvedSha "$approved_console_sha" \
  --arg observedAt "$observed_at" '
    {status:"complete",evidence:$evidence,evidenceSha256:$sha,
     approvedInputSha256:$approvedSha,observedAt:$observedAt,
     source:"agent_operated_console"}
  ')"
jq --arg evidence "$console_evidence_relative" --arg sha "$console_evidence_sha" \
  --arg approvedSha "$approved_console_sha" --arg observedAt "$observed_at" \
  --arg capturePath "$capture_relative" --arg captureSha "$capture_sha" \
  --argjson control "$console_control" '
    .external.lastVerified = ($observedAt | split("T")[0]) |
    .external.consoleReadiness = {
      status:"complete",evidence:$evidence,evidenceSha256:$sha,
      approvedInputSha256:$approvedSha,
      capture:{kind:"sanitized_dom",path:$capturePath,sha256:$captureSha},
      observedAt:$observedAt,source:"agent_operated_console",
      privacyPolicy:$control,categoryAndTags:$control,contentRating:$control,
      targetAudienceAndChildDirectedContent:$control,ads:$control,
      appAccess:$control,firstDraftToPublishedTransition:$control}
  ' "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"

cat > "$fixture/tool/gf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${GF_RELEASE_TEST_CALL_LOG:-}" ]] &&
  [[ "${1:-}" != knowledge || "${2:-}" != verify ]]; then
  printf '%s\n' "$*" >> "$GF_RELEASE_TEST_CALL_LOG"
fi
has_argument() {
  local wanted="$1" argument
  shift
  for argument in "$@"; do
    [[ "$argument" == "$wanted" ]] && return 0
  done
  return 1
}
validate_release_apply_capability() {
  local action="$1" binding="$2" expected_actions="$3" plan_mode="$4"
  local nonce="${GF_RELEASE_APPLY_CAPABILITY:-}" result="${GF_RELEASE_APPLY_RESULT:-}"
  local capability_sha plan_sha=''
  [[ "$nonce" =~ ^[0-9a-f]{64}$ && "$result" == /* && -f "$result" && ! -L "$result" ]] || {
    echo "missing fixture release apply capability for $action" >&2
    exit 7
  }
  [[ "$(realpath -e -- "$result")" == "$result" &&
    "$(stat -c %a -- "$result")" == 600 && "$(stat -c %h -- "$result")" == 1 ]] || {
    echo "unsafe fixture release apply journal for $action" >&2
    exit 7
  }
  capability_sha="$(printf '%s' "$nonce" | sha256sum | awk '{print $1}')"
  if [[ "$plan_mode" == plan ]]; then
    [[ "${GF_RELEASE_PLAN:-}" == /* && -f "$GF_RELEASE_PLAN" ]] || exit 7
    plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
    jq -e --arg action "$action" --arg binding "$binding" \
      --arg capabilitySha "$capability_sha" --arg plan "$GF_RELEASE_PLAN" \
      --arg planSha "$plan_sha" --argjson actions "$expected_actions" '
        .schemaVersion == 1 and .status == "applying" and
        .plan == $plan and .planSha256 == $planSha and
        .capabilitySha256 == $capabilitySha and
        .allowedActions == $actions and
        (.actionBindings | keys) == $actions and
        .actionBindings[$action] == $binding
      ' "$result" >/dev/null || exit 7
  else
    jq -e --arg action "$action" --arg binding "$binding" \
      --arg capabilitySha "$capability_sha" --argjson actions "$expected_actions" '
        .schemaVersion == 1 and .status == "applying" and
        .plan == null and .planSha256 == null and
        .capabilitySha256 == $capabilitySha and
        .allowedActions == $actions and
        (.actionBindings | keys) == $actions and
        .actionBindings[$action] == $binding and
        .actionBindings.submit_evidence_derived_test_declarations == ("d" * 64)
      ' "$result" >/dev/null || exit 7
  fi
  ! grep -Fq "$nonce" "$result" || {
    echo "raw fixture capability leaked into its journal" >&2
    exit 7
  }
  if [[ -n "${GF_RELEASE_TEST_CAPABILITY_LOG:-}" ]]; then
    jq -cn --arg action "$action" --arg result "$result" \
      --arg capabilitySha256 "$capability_sha" \
      '{action:$action,result:$result,capabilitySha256:$capabilitySha256}' \
      >> "$GF_RELEASE_TEST_CAPABILITY_LOG"
  fi
}
if [[ "${1:-}" == knowledge && "${2:-}" == verify && "${4:-}" == --json &&
  $# -eq 4 ]]; then
  knowledge_status="${GF_RELEASE_TEST_KNOWLEDGE_STATUS:-VALID_CURRENT}"
  if [[ "${GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST:-0}" == 1 &&
    -n "${GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG:-}" ]]; then
    knowledge_call_count="$(awk -v game="$3" '
      $1 == game { count += 1 }
      END { print count + 0 }
    ' "$GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG")"
    if ((knowledge_call_count > 0)); then
      knowledge_status=CHANGED
    else
      knowledge_status=VALID_CURRENT
    fi
  fi
  if [[ -n "${GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG:-}" ]]; then
    printf '%s %s\n' "$3" "$knowledge_status" >> "$GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG"
  fi
  case "$knowledge_status" in
    VALID_CURRENT) knowledge_exit=0; knowledge_valid=true ;;
    INVALID) knowledge_exit=2; knowledge_valid=false ;;
    CHANGED) knowledge_exit=3; knowledge_valid=false ;;
    CONFLICT) knowledge_exit=4; knowledge_valid=false ;;
    *) exit 9 ;;
  esac
  jq -cn --arg game "$3" --arg status "$knowledge_status" \
    --argjson valid "$knowledge_valid" \
    --arg body "${GF_RELEASE_TEST_KNOWLEDGE_BODY_SHA:-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa}" '
      {schemaVersion:1,game:$game,status:$status,valid:$valid,current:$valid,
       vaultAvailable:true,
       documents:[{noteId:("games-factory:" + $game + ":design-brief"),
         pointer:("games/" + $game + "/docs/design/brief.md"),bodySha256:$body}],
       issues:[]}'
  exit "$knowledge_exit"
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == publish ]] &&
  has_argument --commit "$@"; then
  apply_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
  if [[ "$(jq -r .mode "$GF_RELEASE_PLAN")" == direct_upload ]]; then
    validate_release_apply_capability assign_configured_tester_group "$apply_plan_sha" \
      '["assign_configured_tester_group","start_closed_test"]' plan
    validate_release_apply_capability start_closed_test "$apply_plan_sha" \
      '["assign_configured_tester_group","start_closed_test"]' plan
  else
    validate_release_apply_capability upload_internal "$apply_plan_sha" \
      '["upload_internal","verify_play_generated_apks"]' plan
  fi
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == testers &&
  "${4:-}" == sync ]] && has_argument --commit "$@"; then
  apply_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
  validate_release_apply_capability assign_configured_tester_group "$apply_plan_sha" \
    '["assign_configured_tester_group","start_closed_test"]' plan
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == promote ]] &&
  has_argument --commit "$@"; then
  apply_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
  validate_release_apply_capability start_closed_test "$apply_plan_sha" \
    '["assign_configured_tester_group","start_closed_test"]' plan
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == generated-apks &&
  "${4:-}" == download-universal ]]; then
  apply_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
  validate_release_apply_capability verify_play_generated_apks "$apply_plan_sha" \
    '["upload_internal","verify_play_generated_apks"]' plan
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == listing &&
  "${4:-}" == sync ]] && has_argument --commit "$@"; then
  listing_confirmation=''
  while (($# > 0)); do
    if [[ "$1" == --confirm ]]; then
      listing_confirmation="$2"
      break
    fi
    shift
  done
  listing_content_sha="${listing_confirmation##*:}"
  validate_release_apply_capability update_play_listing "$listing_content_sha" \
    '["submit_evidence_derived_test_declarations","update_play_listing"]' listing
  jq -n --arg content "$listing_content_sha" \
    '{committed:true,apiContentSha256:$content}'
  exit
fi
if [[ "$*" == "runtime-smoke-16k contract-sha" ]]; then
  printf '%s\n' "${GF_RELEASE_TEST_RUNTIME_CONTRACT_SHA:-$(printf '%064d' 0 | tr '0' b)}"
  exit
fi
if [[ "${1:-}" == runtime-smoke-16k && "${2:-}" == validate-evidence ]]; then
  jq -c . "$3/receipt.json"
  exit
fi
if [[ "${1:-}" == device && "${2:-}" == handoff &&
  ("${3:-}" == verify || "${3:-}" == verify-existing) ]]; then
  manifest=''
  manifest_sha=''
  shift 4
  while (($# > 0)); do
    case "$1" in
      --manifest) manifest="$2"; shift 2 ;;
      --sha256) manifest_sha="$2"; shift 2 ;;
      *) exit 2 ;;
    esac
  done
  jq -n --arg manifest "$manifest" \
    --arg manifestSha "$manifest_sha" '
      {verified:true,game:"init-game",handoffManifest:$manifest,
       handoffManifestSha256:$manifestSha,artifactSha256:("a" * 64),
       deviceHardwareSerial:"fixture-device",guardActive:true,
       verificationReceipt:(".gf/device/verifications/" + $manifestSha + "/" +
         ("b" * 64) + ".json"),verificationReceiptSha256:("b" * 64)}
    '
  exit
fi
if [[ "${1:-}" == device && "${2:-}" == handoff && "${3:-}" == consume ]]; then
  jq -n '{consumed:true,idempotent:false,game:"init-game"}'
  exit
fi
if [[ "$*" == runtime-smoke-16k\ run\ test-game\ --artifact\ * ]]; then
  printf '16 KB runtime smoke: PASS\nevidence: %s\n' "$GF_RELEASE_TEST_AAB_RUNTIME_EVIDENCE"
  jq -c . "$GF_RELEASE_TEST_AAB_RUNTIME_EVIDENCE/receipt.json"
  exit
fi
if [[ "$*" == runtime-smoke-16k\ run-apk\ test-game\ --artifact\ * ]]; then
  printf '16 KB runtime smoke: PASS\nevidence: %s\n' "$GF_RELEASE_TEST_PLAY_RUNTIME_EVIDENCE"
  jq -c . "$GF_RELEASE_TEST_PLAY_RUNTIME_EVIDENCE/receipt.json"
  exit
fi
if [[ "$*" == "google play generated-apks test-game 7" ]]; then
  jq -n '{
    package: "com.polarthread.testgame",
    versionCode: 7,
    signingKeys: [{
      certificateSha256Hash: "11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11",
      protectedSplitApkCount: 1,
      unprotectedSplitApkCount: 1,
      standaloneApkCount: 0,
      unprotectedStandaloneApkCount: 0,
      hasUniversalApk: true
    }]
  }'
  exit
fi
if [[ "${1:-}" == google && "${2:-}" == play && "${3:-}" == generated-apks &&
  "${4:-}" == download-universal ]]; then
  jq '. + {reused: true}' "$GF_RELEASE_TEST_PLAY_APK.receipt.json"
  exit
fi
if [[ "$*" == "google play status test-game" ]]; then
  [[ "${GF_RELEASE_TEST_PLAY_STATUS_UNAVAILABLE:-0}" != 1 ]] || exit 9
  if [[ "${GF_RELEASE_TEST_PLAY_UNCONSUMED:-0}" == 1 ]]; then
    jq -n '{package:"com.polarthread.testgame",tracks:[],bundles:[]}'
    exit
  fi
  if [[ "${GF_RELEASE_TEST_PLAY_PARTIAL:-}" == bundle-only ]]; then
    jq -n --arg sha "$(jq -r .sourceAabSha256 "$GF_RELEASE_TEST_PLAY_APK.receipt.json")" \
      '{package:"com.polarthread.testgame",tracks: [], bundles: [{versionCode: 7, sha256: $sha}]}'
    exit
  fi
  jq -n --arg sha "$(jq -r .sourceAabSha256 "$GF_RELEASE_TEST_PLAY_APK.receipt.json")" '{package:"com.polarthread.testgame",tracks: [
    {track: "internal", releases: [{status: "completed", versionCodes: ["7"]}]},
    {track: "alpha", releases: [{status: "completed", versionCodes: ["7"]}]}
  ], bundles: [{versionCode: 7, sha256: $sha}]}'
  exit
fi
if [[ "$*" == "google play status legacy-game" ]]; then
  jq -n '{tracks: [
    {track: "internal", releases: [{status: "completed", versionCodes: ["4"]}]},
    {track: "alpha", releases: [{status: "draft", versionCodes: ["4"]}]}
  ], bundles: [{versionCode: 9, sha256: ("9" * 64)}]}'
  exit
fi
if [[ "$*" == "google play testers status test-game alpha" ]]; then
  if [[ "${GF_RELEASE_TEST_LISTING_STDERR:-0}" == 1 ]]; then
    printf '\033[0mdirenv: loading /redacted/test/.envrc\n' >&2
  fi
  if [[ "${GF_RELEASE_TEST_TESTERS_PARTIAL:-0}" == 1 ]]; then
    jq -n '{package:"com.polarthread.testgame",track:"alpha",googleGroups: []}'
  else
    jq -n '{package:"com.polarthread.testgame",track:"alpha",googleGroups: ["factory-testers@example.com"]}'
  fi
  exit
fi
if [[ "$*" == "google play listing plan test-game" ]]; then
  if [[ "${GF_RELEASE_TEST_LISTING_STDERR:-0}" == 1 ]]; then
    printf '\033[0mdirenv: loading /redacted/test/.envrc\n' >&2
  fi
  listing_ready=false
  [[ ! -f "${GF_RELEASE_TEST_LISTING_READY:-}" ]] || listing_ready=true
  if [[ -f "${GF_RELEASE_TEST_LISTING_CHANGE:-}" ]]; then
    jq -n --argjson ready "$listing_ready" '{
      changed:true,package:"com.polarthread.testgame",
      apiContentSha256:("c" * 64),
      commitConfirmation:("listing:com.polarthread.testgame:" + ("c" * 64)),
      desired:{dataSafetyCsv:{requestBodySha256:("d" * 64)}},
      current:{dataSafetyCsv:{synchronized:false}},
      repositoryReadiness:{repositoryInputsComplete:$ready}}
    '
  else
    jq -n --argjson ready "$listing_ready" '{
      changed:false,package:"com.polarthread.testgame",
      apiContentSha256:("c" * 64),
      commitConfirmation:("listing:com.polarthread.testgame:" + ("c" * 64)),
      desired:{dataSafetyCsv:{requestBodySha256:("d" * 64)}},
      current:{dataSafetyCsv:{synchronized:true}},
      repositoryReadiness:{repositoryInputsComplete:$ready}}
    '
  fi
  exit
fi
printf '{"fake":true,"arguments":%s}\n' "$(printf '%s\n' "$*" | jq -R .)"
EOF
chmod +x "$fixture/tool/gf"

cat > "$fixture/tool/gf-k8s" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "$*" == "source-sha" ]] || exit 2
printf '%064d\n' 0 | tr '0' a
EOF
chmod +x "$fixture/tool/gf-k8s"
printf 'resources: []\n' > "$fixture/tools/k8s/release/kustomization.yaml"
mkdir -p "$fixture/games/test-game/docs/evidence/review"
printf '%s\n' 'Initial publishing evidence.' > \
  "$fixture/games/test-game/docs/evidence/review/publishing-evidence.md"

git -C "$fixture" init -q
git -C "$fixture" config user.email gf-release-test@example.invalid
git -C "$fixture" config user.name 'Games Factory release test'
git -C "$fixture" add .
git -C "$fixture" commit -qm 'test fixture'

fixture_review_source_sha="$({
  git -C "$fixture" ls-files --cached --others --exclude-standard -z -- \
    games/test-game framework pubspec.yaml pubspec.lock |
    LC_ALL=C sort -z |
    while IFS= read -r -d '' path; do
      case "$path" in games/test-game/docs/releases/*) continue ;; esac
      [[ -f "$fixture/$path" && ! -L "$fixture/$path" ]] || continue
      printf '%s  %s\n' "$(sha256sum "$fixture/$path" | awk '{print $1}')" "$path"
    done |
    sha256sum | awk '{print $1}'
})"
fixture_review_commit="$(git -C "$fixture" rev-parse HEAD)"
fixture_review_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
fixture_contract_sha="$(jq -Sc .automationContract "$fixture_state" | sha256sum | awk '{print $1}')"
fixture_execution_relative='games/test-game/docs/releases/1.2.3/release-execution.md'
fixture_execution_sha="$(sha256sum "$fixture/$fixture_execution_relative" | awk '{print $1}')"
fixture_publishing_evidence_relative='games/test-game/docs/evidence/review/publishing-evidence.md'
fixture_publishing_evidence_sha="$(sha256sum \
  "$fixture/$fixture_publishing_evidence_relative" | awk '{print $1}')"
candidate_review_tmp="$fixture/games/test-game/docs/releases/1.2.3/evidence/reviews/candidate-native-pending.json"
jq -n --arg commit "$fixture_review_commit" --arg tree "$fixture_review_tree" \
  --arg source "$fixture_review_source_sha" --arg contract "$fixture_contract_sha" \
  --arg execution "$fixture_execution_relative" --arg executionSha "$fixture_execution_sha" \
  --arg publishing "$fixture_publishing_evidence_relative" \
  --arg publishingSha "$fixture_publishing_evidence_sha" '
    {"$schema":"../../../../../../../schemas/release-review-receipt.schema.json",
     schemaVersion:1,kind:"candidate-independent-review",game:"test-game",
     versionName:"1.2.3",versionCode:7,reviewedOn:"2026-09-01",
     reviewer:{identity:"fixture-native-agent",role:"independent_agent_reviewer",
       independence:"separate deterministic fixture reviewer"},
     provenance:"native",result:"PASS",
     binding:{brief:null,contractSha256:$contract,
       source:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},artifact:null},
     checks:["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] |
       map({id:.,result:"PASS",detail:(. + " native fixture passed")}),
     evidence:[{path:$execution,sha256:$executionSha},
       {path:$publishing,sha256:$publishingSha}]}
  ' > "$candidate_review_tmp"
candidate_review_sha="$(sha256sum "$candidate_review_tmp" | awk '{print $1}')"
candidate_review_relative="games/test-game/docs/releases/1.2.3/evidence/reviews/$candidate_review_sha.json"
mv -f -- "$candidate_review_tmp" "$fixture/$candidate_review_relative"
jq --arg path "$candidate_review_relative" --arg sha "$candidate_review_sha" \
  '.evidence.candidateReview = {path:$path,sha256:$sha}' \
  "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
git -C "$fixture" add games/test-game/docs/releases/1.2.3
git -C "$fixture" commit -qm 'test: bind independent candidate review'

install -m 0600 /dev/null "$test_sentinel"
printf '%s\n' 'games-factory-release-tools-test:v1' > "$test_sentinel"

assert_fails 'test-only release hooks require GF_RELEASE_TOOLS_TEST_SENTINEL' \
  env -u GF_RELEASE_TOOLS_TEST_SENTINEL \
  GF_RELEASE_REPO_ROOT="$fixture" "$release_tool" status test-game --json
assert_fails 'GF_RELEASE_REPO_ROOT must be the isolated release test root' \
  env GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
  GF_RELEASE_REPO_ROOT=/tmp "$release_tool" status test-game --json
assert_fails 'release test hooks require an isolated GF_RELEASE_REPO_ROOT' \
  env GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
  GF_RELEASE_TEST_INSPECTION_JSON='{"forged":true}' \
  "$release_tool" status program-pulse --json

run_release() {
  GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
    GF_RELEASE_REPO_ROOT="$fixture" \
    GF_RELEASE_DOCTOR_SKIP_EXTERNAL=true \
    GF_RELEASE_TEST_AAB_RUNTIME_EVIDENCE="${aab_runtime_evidence:-}" \
    GF_RELEASE_TEST_PLAY_RUNTIME_EVIDENCE="${play_runtime_evidence:-}" \
    GF_RELEASE_TEST_PLAY_APK="${play_apk:-}" \
    GF_RELEASE_TEST_CALL_LOG="$fixture/.gf/gf-calls.log" \
    GF_RELEASE_TEST_CAPABILITY_LOG="$fixture/.gf/capability.log" \
    GF_RELEASE_TEST_LISTING_READY="$fixture/.gf/listing-ready" \
    GF_RELEASE_TEST_LISTING_CHANGE="$fixture/.gf/listing-change" \
    GF_RELEASE_TEST_PLAY_PARTIAL="${GF_RELEASE_TEST_PLAY_PARTIAL:-}" \
    GF_RELEASE_TEST_PLAY_STATUS_UNAVAILABLE="${GF_RELEASE_TEST_PLAY_STATUS_UNAVAILABLE:-0}" \
    GF_RELEASE_TEST_PLAY_UNCONSUMED="${GF_RELEASE_TEST_PLAY_UNCONSUMED:-0}" \
    GF_RELEASE_TEST_TESTERS_PARTIAL="${GF_RELEASE_TEST_TESTERS_PARTIAL:-0}" \
    GF_RELEASE_TEST_KNOWLEDGE_STATUS="${GF_RELEASE_TEST_KNOWLEDGE_STATUS:-VALID_CURRENT}" \
    GF_RELEASE_TEST_KNOWLEDGE_BODY_SHA="${GF_RELEASE_TEST_KNOWLEDGE_BODY_SHA:-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa}" \
    GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST="${GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST:-0}" \
    GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG="$fixture/.gf/knowledge-calls.log" \
    "$release_tool" "$@"
}

run_release_with_external_doctor() {
  GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
    GF_RELEASE_REPO_ROOT="$fixture" \
    GF_RELEASE_TEST_CALL_LOG="$fixture/.gf/gf-calls.log" \
    GF_RELEASE_TEST_CAPABILITY_LOG="$fixture/.gf/capability.log" \
    GF_RELEASE_TEST_LISTING_READY="$fixture/.gf/listing-ready" \
    GF_RELEASE_TEST_LISTING_CHANGE="$fixture/.gf/listing-change" \
    GF_RELEASE_TEST_LISTING_STDERR="${GF_RELEASE_TEST_LISTING_STDERR:-0}" \
    GF_RELEASE_TEST_KNOWLEDGE_STATUS="${GF_RELEASE_TEST_KNOWLEDGE_STATUS:-VALID_CURRENT}" \
    GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST="${GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST:-0}" \
    GF_RELEASE_TEST_KNOWLEDGE_CALL_LOG="$fixture/.gf/knowledge-calls.log" \
    "$release_tool" "$@"
}

: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/knowledge-calls.log"

# Catalogue publication consumes an exact already-reviewed candidate without
# invoking a new review or any Play-facing command. Product drift still fails
# before snapshot, signer, runner, or Play-facing work.
catalogue_status="$(run_release catalogue-status test-game --json)"
jq -e '.ok==true and .state=="MVP_FROZEN" and
  .approval.ownerAccepted==true and .approval.productSourceUnchanged==true and
  .playAccessed==false' <<<"$catalogue_status" >/dev/null ||
  fail 'catalogue status did not accept the unchanged owner-approved source'
catalogue_product="$fixture/games/test-game/lib/reviewed-loop.dart"
cp -- "$catalogue_product" "$fixture/.gf/catalogue-product.backup"
printf '\nchanged after owner GO\n' >>"$catalogue_product"
assert_fails 'accepted prototype lacks a current independent agent-review receipt' \
  run_release catalogue-status test-game --json
mv -f -- "$fixture/.gf/catalogue-product.backup" "$catalogue_product"
if [[ "$focus" == catalogue-fast-path ]]; then
  printf 'gf release catalogue fast-path tests passed\n'
  exit 0
fi

if [[ "$focus" == receipt-reuse ]]; then
  run_release status test-game --json >/dev/null
  mkdir -p "$fixture/games/test-game/docs/evidence/workflow/focused-goal"
  printf '%s\n' '{"kind":"workflow-test-receipt"}' > \
    "$fixture/games/test-game/docs/evidence/workflow/focused-goal/receipt.json"
  git -C "$fixture" add games/test-game/docs/evidence/workflow
  git -C "$fixture" commit -qm 'test: record post-review workflow receipt'
  run_release status test-game --json >/dev/null
  printf 'gf release focused receipt-reuse tests passed\n'
  exit 0
fi
GF_RELEASE_TEST_KNOWLEDGE_STATUS=CHANGED
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release status test-game --json
GF_RELEASE_TEST_KNOWLEDGE_STATUS=INVALID
assert_fails 'knowledge must be VALID_CURRENT before release work; found INVALID' \
  run_release advance test-game --until closed-testing
unset GF_RELEASE_TEST_KNOWLEDGE_STATUS
[[ "$(grep -c '^test-game CHANGED$' "$fixture/.gf/knowledge-calls.log")" == 1 &&
  "$(grep -c '^test-game INVALID$' "$fixture/.gf/knowledge-calls.log")" == 1 ]] ||
  fail 'release status/advance did not invoke the exact knowledge verification barrier'
[[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
  fail 'changed or invalid high-level knowledge reached Play-facing release work'

cp -- "$fixture/games/test-game/publishing/play/store.json" \
  "$fixture/.gf/test-game-store.valid.json"
jq '.details.defaultLanguage = "nl-NL"' \
  "$fixture/.gf/test-game-store.valid.json" > \
  "$fixture/games/test-game/publishing/play/store.json"
assert_fails 'Play store default language does not match the release contract' \
  run_release status test-game --json
mv -f -- "$fixture/.gf/test-game-store.valid.json" \
  "$fixture/games/test-game/publishing/play/store.json"

test_review="$fixture/$(jq -r .evidence.prototypeReview.path "$fixture_state")"
test_debug_artifact="$fixture/$(jq -r .binding.artifact.path "$test_review")"
test_host_qualification="$test_debug_artifact.receipt.json"
chmod 0664 "$test_host_qualification"
assert_fails 'accepted prototype lacks' \
  run_release status test-game --json
chmod 0644 "$test_host_qualification"
cp -- "$test_host_qualification" "$fixture/.gf/host-qualification.valid.json"
jq '.producer = "gf-k8s" | .kind = "games-factory-debug-apk-runner-receipt"' \
  "$fixture/.gf/host-qualification.valid.json" >"$test_host_qualification"
assert_fails 'accepted prototype lacks' \
  run_release status test-game --json
mv -f -- "$fixture/.gf/host-qualification.valid.json" "$test_host_qualification"

write_interrupted_apply_journal() {
  (($# >= 6 && ($# - 4) % 2 == 0)) || fail 'invalid interrupted journal fixture'
  local result="$1" game="$2" version_code="$3" plan="$4"
  shift 4
  local action binding actions='[]' bindings='{}' plan_json='null' plan_sha_json='null'
  if [[ -n "$plan" ]]; then
    plan_json="$(jq -cn --arg value "$plan" '$value')"
    plan_sha_json="$(jq -cn --arg value "$(sha256sum "$plan" | awk '{print $1}')" '$value')"
  fi
  while (($# > 0)); do
    action="$1"
    binding="$2"
    shift 2
    actions="$(jq -cn --argjson actions "$actions" --arg action "$action" \
      '$actions + [$action] | sort | unique')"
    bindings="$(jq -cn --argjson bindings "$bindings" --arg action "$action" \
      --arg binding "$binding" '$bindings + {($action):$binding}')"
  done
  mkdir -p "$(dirname "$result")"
  jq -nS --arg game "$game" --argjson versionCode "$version_code" \
    --argjson plan "$plan_json" --argjson planSha256 "$plan_sha_json" \
    --argjson allowedActions "$actions" --argjson actionBindings "$bindings" '
      {schemaVersion:1,status:"applying",game:$game,versionCode:$versionCode,
       plan:$plan,planSha256:$planSha256,startedAt:"2026-09-01T00:00:00Z",
       capabilitySha256:("f" * 64),allowedActions:$allowedActions,
       actionBindings:$actionBindings}
    ' > "$result"
  chmod 0600 "$result"
}

init_state="$fixture/games/init-game/docs/releases/0.1.0/release-state.json"
cp -- "$fixture/config/release-automation.json" "$fixture/.gf/release-automation.valid.json"
jq '.publisherProfile.defaultLanguage = "english_US"' \
  "$fixture/.gf/release-automation.valid.json" > "$fixture/config/release-automation.json"
assert_fails 'invalid release automation config' run_release init init-game
[[ ! -e "$init_state" ]] || fail 'invalid publisher defaults created release authority'
jq '.publisherProfile.defaultCapabilityProfile = "missing_profile"' \
  "$fixture/.gf/release-automation.valid.json" > "$fixture/config/release-automation.json"
assert_fails 'invalid release automation config' run_release init init-game
[[ ! -e "$init_state" ]] || fail 'unknown default capability created release authority'
mv -f -- "$fixture/.gf/release-automation.valid.json" \
  "$fixture/config/release-automation.json"
assert_fails 'replace the disposable Android ID' run_release init init-game
[[ ! -e "$init_state" ]] || fail 'failed init created release authority'
sed -i 's/dev\.gamesfactory\.prototype\.init_game/com.polarthread.initgame/g' \
  "$fixture/games/init-game/game.yaml" \
  "$fixture/games/init-game/android/app/build.gradle.kts"
sed -i 's/^publishing_eligible: false$/publishing_eligible: true/' \
  "$fixture/games/init-game/game.yaml"
assert_fails 'publishing_eligible must remain false' run_release init init-game
[[ ! -e "$init_state" ]] || fail 'publishing-eligible proposal created release authority'
sed -i 's/^publishing_eligible: true$/publishing_eligible: false/' \
  "$fixture/games/init-game/game.yaml"
sed -i 's/^play_app_name: Init Game$/play_app_name: This Proposed Play App Name Is Too Long/' \
  "$fixture/games/init-game/game.yaml"
assert_fails 'Play app name of 1-30 characters' run_release init init-game
[[ ! -e "$init_state" ]] || fail 'overlong Play app name created release authority'
sed -i 's/^play_app_name: This Proposed Play App Name Is Too Long$/play_app_name: Init Game/' \
  "$fixture/games/init-game/game.yaml"
cp -- "$fixture/games/init-game/docs/design/brief.md" \
  "$fixture/.gf/init-game-design-pointer.valid.md"
printf 'Legacy inline design brief is not executable workflow authority.\n' > \
  "$fixture/games/init-game/docs/design/brief.md"
assert_fails 'valid active or migrated game-design note pointer' \
  run_release init init-game
[[ ! -e "$init_state" ]] || fail 'legacy inline brief created release authority'
mv -f -- "$fixture/.gf/init-game-design-pointer.valid.md" \
  "$fixture/games/init-game/docs/design/brief.md"
init_result="$(run_release init init-game)"
jq -e '
  .changed == true and .state == "DESIGN_PENDING" and
  .contractActive == false and .classification == "HUMAN_DECISION" and
  .proposedContract.package == "com.polarthread.initgame"
' <<<"$init_result" >/dev/null
jq -e '
  .schemaVersion == 2 and .state == "DESIGN_PENDING" and
  .automationContract.active == false and
  .automationContract.package == "com.polarthread.initgame" and
  .automationContract.productProfile.supportEmail == "play@example.com" and
  .automationContract.productProfile.defaultLanguage == "en-US" and
  .automationContract.productProfile.targetAgeGroups == ["18_plus"] and
  .automationContract.productProfile.childDirectedContent == false and
  .automationContract.productProfile.containsAds == false and
  .automationContract.capabilityPolicy.allowedDirectDependencies == ["flame","flutter"] and
  (.automationContract.capabilityPolicy.releaseProfileSha256 | test("^[0-9a-f]{64}$")) and
  (.automationContract.capabilityPolicy.androidProfileSha256 | test("^[0-9a-f]{64}$")) and
  all(.evidence[]; . == null) and .external == {}
' "$init_state" >/dev/null
expected_release_profile_sha="$(jq -cS '.capabilityProfiles.local_only_no_sdk' \
  "$fixture/config/release-automation.json" | sha256sum | awk '{print $1}')"
expected_android_profile_sha="$(jq -cS '.capabilityProfiles.local_only_no_sdk' \
  "$fixture/config/android-release-policy.json" | sha256sum | awk '{print $1}')"
[[ "$(jq -r .automationContract.capabilityPolicy.releaseProfileSha256 "$init_state")" == "$expected_release_profile_sha" ]] ||
  fail 'release init did not bind the exact selected release capability profile'
[[ "$(jq -r .automationContract.capabilityPolicy.androidProfileSha256 "$init_state")" == "$expected_android_profile_sha" ]] ||
  fail 'release init did not bind the exact selected Android capability profile'
grep -Fxq 'publishing_eligible: false' "$fixture/games/init-game/game.yaml"
jq -e '.changed == false and .alreadyInitialized == true' \
  <<<"$(run_release init init-game)" >/dev/null
: > "$fixture/.gf/gf-calls.log"
early_doctor="$(run_release_with_external_doctor doctor init-game --profile closed-test || true)"
jq -e '
  any(.checks[]; .name == "contract" and .status == "PASS" and
    (.detail | startswith("INACTIVE:"))) and
  any(.checks[]; .name == "physical-device" and .status == "PASS")
' <<<"$early_doctor" >/dev/null
[[ "$(grep -c '^device status$' "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'pre-GO doctor did not probe the configured physical device exactly once'
if grep -q '^google ' "$fixture/.gf/gf-calls.log"; then
  fail 'pre-GO doctor authenticated to Google under an inactive contract'
fi
cp -- "$init_state" "$fixture/.gf/init-state.valid.json"
cp -- "$fixture/games/init-game/game.yaml" "$fixture/.gf/init-game.valid.yaml"
jq '.automationContract.productProfile.appName = ("x" * 31)' \
  "$fixture/.gf/init-state.valid.json" > "$init_state"
sed -i 's/^play_app_name: Init Game$/play_app_name: xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx/' \
  "$fixture/games/init-game/game.yaml"
assert_fails 'invalid release state or lifecycle authority' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/init-state.valid.json" "$init_state"
mv -f -- "$fixture/.gf/init-game.valid.yaml" "$fixture/games/init-game/game.yaml"

cp -- "$init_state" "$fixture/.gf/init-state.valid.json"
jq '.automationContract.productProfile.defaultLanguage = "nl-NL"' \
  "$fixture/.gf/init-state.valid.json" >"$init_state"
assert_fails 'invalid release state or lifecycle authority' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/init-state.valid.json" "$init_state"

cp -- "$init_state" "$fixture/.gf/init-state.valid.json"
jq '.automationContract.capabilityPolicy.androidProfileSha256 = ("f" * 64)' \
  "$fixture/.gf/init-state.valid.json" >"$init_state"
assert_fails 'release-state capability policy binding has drifted' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/init-state.valid.json" "$init_state"

cp -- "$fixture/config/android-release-policy.json" "$fixture/.gf/android-policy.valid.json"
jq '.capabilityProfiles.local_only_no_sdk.allowedDirectDependencies += ["path_provider"]' \
  "$fixture/.gf/android-policy.valid.json" >"$fixture/config/android-release-policy.json"
assert_fails 'release-state capability policy binding has drifted' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/android-policy.valid.json" "$fixture/config/android-release-policy.json"

cp -- "$fixture/config/release-automation.json" "$fixture/.gf/release-policy.valid.json"
jq '.capabilityProfiles.local_only_no_sdk.analytics = true' \
  "$fixture/.gf/release-policy.valid.json" >"$fixture/config/release-automation.json"
assert_fails 'release-state capability policy binding has drifted' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/release-policy.valid.json" "$fixture/config/release-automation.json"

cp -- "$fixture/games/init-game/game.yaml" "$fixture/.gf/init-game.valid.yaml"
sed -i 's/^play_support_email: play@example.com$/play_support_email: drift@example.com/' \
  "$fixture/games/init-game/game.yaml"
assert_fails 'release-state support email does not match game.yaml' \
  run_release status init-game --json
mv -f -- "$fixture/.gf/init-game.valid.yaml" "$fixture/games/init-game/game.yaml"
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: initialize proposed game contract'

if [[ "$focus" == delegated-authority ]]; then
  delegated_goal='init-game-0123456789abcdef'
  delegated_dir="$fixture/games/init-game/docs/evidence/workflow/$delegated_goal"
  mkdir -p "$delegated_dir"
  delegated_text='Choose the exact mechanic and local prototype; stop before owner APK review.'
  delegated_text_sha="$(printf '%s' "$delegated_text" | sha256sum | awk '{print $1}')"
  delegated_authority_pending="$delegated_dir/authority-pending.json"
  jq -nS --arg game init-game --arg goal "$delegated_goal" \
    --arg text "$delegated_text" --arg textSha "$delegated_text_sha" '
      {schemaVersion:1,kind:"workflow-delegated-development-authority",game:$game,
       goalId:$goal,occurrence:1,requestSha256:("b" * 64),
       authorizationText:$text,authorizationSha256:$textSha,
       authorizedByRole:"game-owner",delegatedToRole:"agent",
       scope:{target:"playable-verified",coreDesignDecision:true,
         browserFeedbackRequired:false,playerExperience:"unknown",
         androidDisposition:false,releaseContract:false,externalMutation:false},
       authorizedAt:"2026-09-01T00:00:00Z"}
    ' > "$delegated_authority_pending"
  delegated_authority_sha="$(sha256sum "$delegated_authority_pending" | awk '{print $1}')"
  delegated_authority_relative="games/init-game/docs/evidence/workflow/$delegated_goal/authority-$delegated_authority_sha.json"
  delegated_authority="$fixture/$delegated_authority_relative"
  mv -f -- "$delegated_authority_pending" "$delegated_authority"
  delegated_workflow_pending="$delegated_dir/decision-pending.json"
  jq -nS --arg goal "$delegated_goal" --arg authority "$delegated_authority_relative" \
    --arg authoritySha "$delegated_authority_sha" '
      {schemaVersion:1,kind:"workflow-core-design-decision",
       decisionMaker:{identity:"Games Factory development agent",role:"agent"},
       provenance:"native-delegated",
       workflowAuthority:{path:$authority,sha256:$authoritySha},
       game:"init-game",goalId:$goal,occurrence:1,requestSha256:("b" * 64),
       outcome:"APPROVE",observation:"Agent approves the exact bounded local design.",
       facets:["material-experience","player-promise","rules"],
       successCriteriaSha256:("a" * 64),
       proposal:{noteId:"games-factory:init-game:design-brief",
         pointer:"games/init-game/docs/design/brief.md",bodySha256:("a" * 64)},
       checks:[
         {id:"player-promise",result:"APPROVED"},
         {id:"core-rules",result:"APPROVED"},
         {id:"prototype-scope",result:"APPROVED"},
         {id:"success-pivot-kill-criteria",result:"APPROVED"}],
       observedAt:"2026-09-01T00:00:00Z"}
    ' > "$delegated_workflow_pending"
  delegated_workflow_sha="$(sha256sum "$delegated_workflow_pending" | awk '{print $1}')"
  delegated_workflow="$delegated_dir/decision-$delegated_workflow_sha.json"
  mv -f -- "$delegated_workflow_pending" "$delegated_workflow"
  git -C "$fixture" add games/init-game/docs/evidence/workflow
  git -C "$fixture" commit -qm 'test: retain delegated local design authority'

  delegated_import="$(run_release decision-import init-game \
    --workflow-evidence "$delegated_workflow")"
  delegated_release_receipt="$fixture/$(jq -r .evidence <<<"$delegated_import")"
  jq -e --arg authority "$delegated_authority_relative" \
    --arg authoritySha "$delegated_authority_sha" '
      .state == "DESIGN_APPROVED" and .outcome == "APPROVE" and
      .importedWorkflowDecision.goalId == "init-game-0123456789abcdef"
    ' <<<"$delegated_import" >/dev/null
  jq -e --arg authority "$delegated_authority_relative" \
    --arg authoritySha "$delegated_authority_sha" '
      .kind == "core-design-decision" and
      .decisionMaker == {identity:"Games Factory development agent",role:"agent"} and
      .provenance == "native-delegated" and
      .binding.workflowAuthority == {path:$authority,sha256:$authoritySha} and
      any(.evidence[]; .path == $authority and .sha256 == $authoritySha)
    ' "$delegated_release_receipt" >/dev/null ||
    fail 'delegated workflow decision was not imported with its exact authority'
  jq -e '.state == "DESIGN_APPROVED" and .automationContract.active == false' \
    <<<"$(run_release status init-game --json)" >/dev/null ||
    fail 'delegated core approval activated release authority'
  printf 'gf release focused delegated-authority tests passed\n'
  exit 0
fi

fixture_review_digest() {
  local selected_game="$1"
  (
    cd "$fixture"
    git ls-files --cached --others --exclude-standard -z -- \
      "games/$selected_game" framework pubspec.yaml pubspec.lock |
      LC_ALL=C sort -z |
      while IFS= read -r -d '' path; do
        case "$path" in "games/$selected_game/docs/releases/"*) continue ;; esac
        [[ -f "$path" && ! -L "$path" ]] || return 1
        printf '%s  %s\n' "$(sha256sum "$path" | awk '{print $1}')" "$path"
      done |
      sha256sum | awk '{print $1}'
  )
}

init_commit="$(git -C "$fixture" rev-parse HEAD)"
init_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
init_source="$(fixture_review_digest init-game)"
init_brief_relative='games/init-game/docs/design/brief.md'
init_brief_sha="$(sha256sum "$fixture/$init_brief_relative" | awk '{print $1}')"
init_contract_sha="$(jq -Sc .automationContract "$init_state" | sha256sum | awk '{print $1}')"
init_decision="$fixture/.gf/init-game-design-decision.json"
jq -n --arg commit "$init_commit" --arg tree "$init_tree" --arg source "$init_source" \
  --arg brief "$init_brief_relative" --arg briefSha "$init_brief_sha" \
  --arg contract "$init_contract_sha" '
    {"$schema":"../../../../../../../schemas/release-decision-receipt.schema.json",
     schemaVersion:1,kind:"core-design-decision",game:"init-game",
     recordedVersion:"0.1.0",decidedOn:"2026-09-01",
     decisionMaker:{identity:"Fixture owner",role:"product_owner"},
     provenance:"native",outcome:"APPROVE",
     binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:$contract,
       source:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},
       prototypeReview:null,reviewedArtifact:null,deviceReview:null},
     checks:["core_mechanic","prototype_scope","success_pivot_kill","originality_assets"] |
       map({id:.,result:"PASS",detail:(. + " approved")}),
     evidence:[{path:$brief,sha256:$briefSha}]}
  ' > "$init_decision"
init_state_sha_before_knowledge_block="$(sha256sum "$init_state" | awk '{print $1}')"
init_manifest_sha_before_knowledge_block="$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')"
GF_RELEASE_TEST_KNOWLEDGE_STATUS=CHANGED
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release decision-record init-game --evidence "$init_decision"
unset GF_RELEASE_TEST_KNOWLEDGE_STATUS
[[ "$(sha256sum "$init_state" | awk '{print $1}')" == "$init_state_sha_before_knowledge_block" &&
  "$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')" == \
    "$init_manifest_sha_before_knowledge_block" ]] ||
  fail 'changed knowledge allowed decision-record to mutate product state'
decision_result="$(run_release decision-record init-game --evidence "$init_decision")"
jq -e '.state == "DESIGN_APPROVED" and .publishingEligible == true' \
  <<<"$decision_result" >/dev/null
grep -Fxq 'publishing_eligible: true' "$fixture/games/init-game/game.yaml"
sed -i 's/^publishing_eligible: true$/publishing_eligible: false/' \
  "$fixture/games/init-game/game.yaml"
recovered_decision="$(run_release decision-record init-game --evidence "$init_decision")"
jq -e '.changed == false and .recorded == true and
  .recoveredPublishingEligibility == true and .publishingEligible == true' \
  <<<"$recovered_decision" >/dev/null
grep -Fxq 'publishing_eligible: true' "$fixture/games/init-game/game.yaml"
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: record core design approval'

mkdir -p "$fixture/games/init-game/lib"
printf '%s\n' '// Integrated prototype source evolves after design approval.' > \
  "$fixture/games/init-game/lib/prototype.dart"
git -C "$fixture" add games/init-game/lib/prototype.dart
git -C "$fixture" commit -qm 'test: implement approved prototype'
prototype_commit="$(git -C "$fixture" rev-parse HEAD)"
prototype_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
prototype_source="$(fixture_review_digest init-game)"
[[ "$prototype_source" != "$init_source" ]] || fail 'prototype source digest did not evolve'
init_review="$fixture/.gf/init-game-prototype-review.json"
init_manifest_relative='games/init-game/game.yaml'
init_manifest_sha="$(sha256sum "$fixture/$init_manifest_relative" | awk '{print $1}')"
init_prototype_relative='games/init-game/lib/prototype.dart'
init_prototype_sha="$(sha256sum "$fixture/$init_prototype_relative" | awk '{print $1}')"
jq -n --arg commit "$prototype_commit" --arg tree "$prototype_tree" \
  --arg source "$prototype_source" --arg brief "$init_brief_relative" \
  --arg briefSha "$init_brief_sha" --arg manifest "$init_manifest_relative" \
  --arg manifestSha "$init_manifest_sha" --arg prototype "$init_prototype_relative" \
  --arg prototypeSha "$init_prototype_sha" '
    ["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] as $dimensions |
    {"$schema":"../../../../../../../schemas/release-review-receipt.schema.json",
     schemaVersion:2,kind:"prototype-independent-review",game:"init-game",
     versionName:"0.1.0",versionCode:1,reviewedOn:"2026-09-01",
     reviewer:{identity:"fixture-agent",role:"independent_agent_reviewer",
       independence:"separate fixture implementation review"},
     provenance:"native",result:"PASS",
     binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:null,
       source:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},artifact:null},
     checks:$dimensions |
       map({id:.,result:"PASS",detail:(. + " passed")}),
     claims:$dimensions | map({id:("claim-" + .),dimension:.,
       promise:(. + " claim is covered"),result:"PASS",
       evidence:[{path:$prototype,
         method:(if . == "lifecycle" then "cold-launch"
           elif . == "spec" then "generator-trace"
           elif . == "accessibility" then "accessibility-inspection"
           else "source-inspection" end),
         detail:(. + " distinguishing fixture evidence passed") }]}),
    evidence:[{path:$brief,sha256:$briefSha},{path:$manifest,sha256:$manifestSha},
      {path:$prototype,sha256:$prototypeSha}]}
  ' > "$init_review"
init_state_sha_before_review_block="$(sha256sum "$init_state" | awk '{print $1}')"
init_review_sha="$(sha256sum "$init_review" | awk '{print $1}')"
GF_RELEASE_TEST_KNOWLEDGE_STATUS=CONFLICT
assert_fails 'knowledge must be VALID_CURRENT before release work; found CONFLICT' \
  run_release review-record init-game --evidence "$init_review"
unset GF_RELEASE_TEST_KNOWLEDGE_STATUS
[[ "$(sha256sum "$init_state" | awk '{print $1}')" == "$init_state_sha_before_review_block" &&
  ! -e "$fixture/games/init-game/docs/releases/0.1.0/evidence/reviews/$init_review_sha.json" ]] ||
  fail 'conflicting knowledge allowed review-record to record a product conclusion'
review_result="$(run_release review-record init-game --evidence "$init_review")"
jq -e '.state == "PROTOTYPE_READY" and .recorded == true' <<<"$review_result" >/dev/null
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: retain evolved prototype review'

# Product evolution makes the retained review stale. Recording its exact
# replacement must validate the rest of release state without requiring the
# stale pointer itself to pass first.
printf '%s\n' '// Release-review remediation.' >> \
  "$fixture/games/init-game/lib/prototype.dart"
git -C "$fixture" add games/init-game/lib/prototype.dart
git -C "$fixture" commit -qm 'test: remediate independently reviewed prototype'
prototype_commit="$(git -C "$fixture" rev-parse HEAD)"
prototype_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
prototype_source="$(fixture_review_digest init-game)"
init_prototype_sha="$(sha256sum "$fixture/$init_prototype_relative" | awk '{print $1}')"
replacement_review="$fixture/.gf/init-game-replacement-prototype-review.json"
jq --arg commit "$prototype_commit" --arg tree "$prototype_tree" \
  --arg source "$prototype_source" --arg prototype "$init_prototype_relative" \
  --arg prototypeSha "$init_prototype_sha" '
    .binding.source = {gitCommit:$commit,gitTree:$tree,sourceSha256:$source} |
    (.evidence[] | select(.path == $prototype).sha256) = $prototypeSha
  ' \
  "$init_review" > "$replacement_review"
replacement_result="$(run_release review-record init-game \
  --evidence "$replacement_review")"
jq -e '.state == "PROTOTYPE_READY" and .recorded == true' \
  <<<"$replacement_result" >/dev/null
replacement_sha="$(sha256sum "$replacement_review" | awk '{print $1}')"
jq -e --arg sha "$replacement_sha" '.evidence.prototypeReview.sha256 == $sha' \
  "$fixture/games/init-game/docs/releases/0.1.0/release-state.json" >/dev/null
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: retain replacement prototype review'

prototype_build_source="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
init_artifact_relative=".gf/artifacts/init-game/$prototype_build_source/android/app-debug.apk"
init_artifact="$fixture/$init_artifact_relative"
mkdir -p "$(dirname "$init_artifact")"
printf 'native init-game prototype APK fixture\n' > "$init_artifact"
init_artifact_sha="$(sha256sum "$init_artifact" | awk '{print $1}')"
printf '%s  %s\n' "$init_artifact_sha" "$init_artifact_relative" > \
  "$init_artifact.sha256"
captured_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
jq -n --arg source "$prototype_build_source" --arg sha "$init_artifact_sha" \
  --arg qualifiedAt "$captured_at" '
    {schemaVersion:1,kind:"games-factory-debug-apk-host-qualification",producer:"gf-device-host",
     game:"init-game",sourceSha256:$source,
     artifactPath:("init-game/" + $source + "/android/app-debug.apk"),
     artifactSha256:$sha,package:"com.polarthread.initgame",versionName:"0.1.0",
     versionCode:1,debugSignerCertificateSha256:("f" * 64),
     buildToolsRevision:"36.0.0",qualifiedAt:$qualifiedAt}
  ' > "$init_artifact.receipt.json"
init_device_root="$fixture/.gf/evidence/init-game/device-review/$init_artifact_sha"
mkdir -p "$init_device_root/files" "$init_device_root/manifests"
printf '<hierarchy game="init-game"/>\n' > "$init_device_root/files/ui.xml"
printf 'native png fixture\n' > "$init_device_root/files/screenshot.png"
printf 'Init Game ready; no fatal logs\n' > "$init_device_root/files/app.log"
init_ui_sha="$(sha256sum "$init_device_root/files/ui.xml" | awk '{print $1}')"
init_png_sha="$(sha256sum "$init_device_root/files/screenshot.png" | awk '{print $1}')"
init_log_sha="$(sha256sum "$init_device_root/files/app.log" | awk '{print $1}')"
init_handoff_tmp="$init_device_root/manifests/pending.json"
jq -n --arg capturedAt "$captured_at" --arg artifact "$init_artifact_relative" \
  --arg artifactSha "$init_artifact_sha" --arg source "$prototype_build_source" \
  --arg xml ".gf/evidence/init-game/device-review/$init_artifact_sha/files/ui.xml" \
  --arg xmlSha "$init_ui_sha" \
  --arg png ".gf/evidence/init-game/device-review/$init_artifact_sha/files/screenshot.png" \
  --arg pngSha "$init_png_sha" \
  --arg log ".gf/evidence/init-game/device-review/$init_artifact_sha/files/app.log" \
  --arg logSha "$init_log_sha" '
    {"$schema":"../../../../../../schemas/device-review-handoff.schema.json",
     schemaVersion:1,kind:"games-factory-device-review-handoff",game:"init-game",
     capturedAt:$capturedAt,
     device:{label:"Fixture Android device",adbSerial:"fixture-adb",
       hardwareSerial:"fixture-device",productDevice:"fixture-product",
       manufacturer:"Fixture",model:"Fixture Phone",apiLevel:36,identityVerified:true},
     artifact:{path:$artifact,sha256:$artifactSha,sourceSha256:$source,
       package:"com.polarthread.initgame",versionName:"0.1.0",versionCode:1,
       debugSignerCertificateSha256:("f" * 64)},
     evidence:[
       {kind:"sanitizedUiXml",path:$xml,sha256:$xmlSha,mediaType:"application/xml"},
       {kind:"screenshotPng",path:$png,sha256:$pngSha,mediaType:"image/png"},
       {kind:"boundedAppLog",path:$log,sha256:$logSha,
         mediaType:"text/plain; charset=utf-8"}],
     foregroundPackage:"com.polarthread.initgame",semanticMarker:"Init Game ready",
     technicalSmokePassed:true}
  ' > "$init_handoff_tmp"
init_handoff_sha="$(sha256sum "$init_handoff_tmp" | awk '{print $1}')"
init_handoff_relative=".gf/evidence/init-game/device-review/$init_artifact_sha/manifests/$init_handoff_sha.json"
init_handoff="$fixture/$init_handoff_relative"
mv -f -- "$init_handoff_tmp" "$init_handoff"
chmod 0444 "$init_handoff" "$init_device_root/files/ui.xml" \
  "$init_device_root/files/screenshot.png" "$init_device_root/files/app.log"
init_active_contract_sha="$(jq -Sc '.automationContract | .active = true' "$init_state" |
  sha256sum | awk '{print $1}')"
init_disposition="$fixture/.gf/init-game-prototype-disposition.json"
jq -n --arg decidedOn "$(date -u +%Y-%m-%d)" \
  --arg commit "$prototype_commit" --arg tree "$prototype_tree" \
  --arg source "$prototype_source" --arg brief "$init_brief_relative" \
  --arg briefSha "$init_brief_sha" --arg review "$(jq -r .evidence.prototypeReview.path "$init_state")" \
  --arg reviewSha "$(jq -r .evidence.prototypeReview.sha256 "$init_state")" \
  --arg artifact "$init_artifact_relative" --arg artifactSha "$init_artifact_sha" \
  --arg reviewedSource "$prototype_build_source" \
  --arg handoff "$init_handoff_relative" --arg handoffSha "$init_handoff_sha" \
  --arg contract "$init_active_contract_sha" '
    {"$schema":"../../../../../../../schemas/release-decision-receipt.schema.json",
     schemaVersion:1,kind:"prototype-disposition",game:"init-game",
     recordedVersion:"0.1.0",decidedOn:$decidedOn,
     decisionMaker:{identity:"Fixture owner",role:"product_owner"},
     provenance:"native",outcome:"GO",
     binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:$contract,
       source:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},
       prototypeReview:{path:$review,sha256:$reviewSha},
       reviewedArtifact:{kind:"debug-apk",path:$artifact,sha256:$artifactSha,
         sourceSha256:$reviewedSource,package:"com.polarthread.initgame",versionName:"0.1.0",
         versionCode:1},
       deviceReview:{deviceId:"fixture-device",deviceLabel:"Fixture Android device",
         evidence:[{path:$handoff,sha256:$handoffSha}]}},
     checks:["device_review","core_loop","retry_motivation","product_identity",
       "audience","commercial_model","capability_scope","closed_test_authority"] |
       map({id:.,result:"PASS",detail:(. + " explicitly approved")}),
     evidence:[{path:$brief,sha256:$briefSha}]}
  ' > "$init_disposition"
disposition_result="$(run_release decision-record init-game --evidence "$init_disposition")"
jq -e '.state == "PROTOTYPE_ACCEPTED" and .outcome == "GO" and .recorded == true and
  .deviceHandoffGuardActive == true' \
  <<<"$disposition_result" >/dev/null
[[ "$(grep -c '^device handoff verify init-game ' "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'prototype disposition did not verify the exact active device handoff once'
if grep -q '^device handoff consume init-game ' "$fixture/.gf/gf-calls.log"; then
  fail 'prototype disposition cleared its device guard before the decision was committed'
fi
assert_fails 'required input must be committed before external work' \
  run_release decision-record init-game --evidence "$init_disposition"
jq -e '.state == "PROTOTYPE_ACCEPTED" and .automationContract.active == true' \
  <<<"$(run_release status init-game --json)" >/dev/null
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: retain native owner prototype GO'
replayed_disposition="$(run_release decision-record init-game --evidence "$init_disposition")"
jq -e '.state == "PROTOTYPE_ACCEPTED" and .changed == false and
  .recoveredDeviceHandoff == true' <<<"$replayed_disposition" >/dev/null
[[ "$(grep -c '^device handoff verify init-game ' "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'committed disposition replay redundantly re-read the physical device'
[[ "$(grep -c '^device handoff consume init-game ' "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'committed disposition replay did not consume the handoff exactly once'
printf '%s\n' '// Post-GO implementation evolution remains inside the approved contract.' >> \
  "$fixture/games/init-game/lib/prototype.dart"
git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: evolve implementation after prototype GO'
jq -e '.state == "PROTOTYPE_ACCEPTED" and .automationContract.active == true' \
  <<<"$(run_release status init-game --json)" >/dev/null

# A new app is created once through the owner-assisted Console path after GO.
# Its non-secret Draft identity must be captured before upload-key provisioning;
# the recorder itself performs no external mutation.
bootstrap_capture_dir="$fixture/.gf/releases/init-game/1/evidence/play-bootstrap/captures"
mkdir -p "$bootstrap_capture_dir"
bootstrap_capture_pending="$bootstrap_capture_dir/pending.txt"
printf 'redacted Play Create App and Play App Signing observation\n' > \
  "$bootstrap_capture_pending"
bootstrap_capture_sha="$(sha256sum "$bootstrap_capture_pending" | awk '{print $1}')"
bootstrap_capture_relative=".gf/releases/init-game/1/evidence/play-bootstrap/captures/$bootstrap_capture_sha.txt"
bootstrap_capture="$fixture/$bootstrap_capture_relative"
mv -f -- "$bootstrap_capture_pending" "$bootstrap_capture"
chmod 0444 "$bootstrap_capture"
bootstrap_contract_sha="$(jq -Sc .automationContract "$init_state" | sha256sum | awk '{print $1}')"
bootstrap_certificate='AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA'
bootstrap_observed_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
bootstrap_developer_id="$(sed -n 's/^play_developer_id=//p' \
  "$fixture/config/google-publishing.conf")"
bootstrap_evidence="$fixture/.gf/init-game-play-bootstrap.json"
jq -n --arg contract "$bootstrap_contract_sha" \
  --arg observedAt "$bootstrap_observed_at" \
  --arg developerId "$bootstrap_developer_id" \
  --arg certificate "$bootstrap_certificate" \
  --arg capture "$bootstrap_capture_relative" \
  --arg captureSha "$bootstrap_capture_sha" '
    {"$schema":"../../../../../../../schemas/play-app-bootstrap-evidence.schema.json",
     schemaVersion:1,kind:"google-play-app-bootstrap-observation",
     game:"init-game",versionName:"0.1.0",versionCode:1,
     contractSha256:$contract,package:"com.polarthread.initgame",
     appName:"Init Game",commercialModel:"free",playDeveloperId:$developerId,
     playAppId:"246813579",
     appStatus:"draft",
     appSigning:{status:"active",classicalCertificateSha256:$certificate},
     observedAt:$observedAt,source:"agent_operated_console",
     reference:"sanitized fixture capture from agent-operated Create App",
     capture:{kind:"sanitized_dom",path:$capture,sha256:$captureSha,redacted:true}}
  ' > "$bootstrap_evidence"

assert_bootstrap_rejected() {
  local label="$1" expected="$2" filter="$3" invalid state_sha manifest_sha
  invalid="$fixture/.gf/invalid-play-bootstrap.json"
  jq "$filter" "$bootstrap_evidence" > "$invalid"
  state_sha="$(sha256sum "$init_state" | awk '{print $1}')"
  manifest_sha="$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')"
  assert_fails "$expected" run_release play-bootstrap-record init-game --evidence "$invalid"
  [[ "$(sha256sum "$init_state" | awk '{print $1}')" == "$state_sha" &&
    "$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')" == "$manifest_sha" ]] ||
    fail "$label mutated canonical state or manifest while rejecting bootstrap evidence"
}

assert_bootstrap_rejected 'wrong active contract' \
  'does not match the exact active release contract and approved identity' \
  '.contractSha256 = ("0" * 64)'
assert_bootstrap_rejected 'wrong package' \
  'does not match the exact active release contract and approved identity' \
  '.package = "com.attacker.wrong"'
assert_bootstrap_rejected 'wrong Play developer account' \
  'does not match the exact active release contract and approved identity' \
  '.playDeveloperId = "1111111111111111111"'
assert_bootstrap_rejected 'malformed app-signing certificate' \
  'does not match the exact active release contract and approved identity' \
  '.appSigning.classicalCertificateSha256 = ("A" * 64)'
assert_bootstrap_rejected 'unredacted capture attestation' \
  'does not match the exact active release contract and approved identity' \
  '.capture.redacted = false'
assert_bootstrap_rejected 'secret-shaped extra evidence' \
  'does not match the exact active release contract and approved identity' \
  '.serviceAccountKey = "must-not-be-retained"'
assert_bootstrap_rejected 'capture hash mismatch' \
  'capture is missing, mutable, noncanonical, or hash-mismatched' \
  '.capture.sha256 = ("0" * 64)'
bootstrap_future="$(date -u -d '+120 seconds' +%Y-%m-%dT%H:%M:%SZ)"
assert_bootstrap_rejected 'future bootstrap observation' \
  'must not be future-dated' \
  ".observedAt = \"$bootstrap_future\""

bootstrap_evidence_link="$fixture/.gf/init-game-play-bootstrap-link.json"
ln -s -- "$(basename "$bootstrap_evidence")" "$bootstrap_evidence_link"
assert_fails 'absolute, readable, nonsymlink observation JSON file' \
  run_release play-bootstrap-record init-game --evidence "$bootstrap_evidence_link"
unlink -- "$bootstrap_evidence_link"
mv -f -- "$bootstrap_capture" "$bootstrap_capture.real"
ln -s -- "$(basename "$bootstrap_capture.real")" "$bootstrap_capture"
assert_fails 'capture is missing, mutable, noncanonical, or hash-mismatched' \
  run_release play-bootstrap-record init-game --evidence "$bootstrap_evidence"
unlink -- "$bootstrap_capture"
mv -f -- "$bootstrap_capture.real" "$bootstrap_capture"
chmod 0644 "$bootstrap_capture"
assert_fails 'capture is missing, mutable, noncanonical, or hash-mismatched' \
  run_release play-bootstrap-record init-game --evidence "$bootstrap_evidence"
chmod 0444 "$bootstrap_capture"

bootstrap_result="$(run_release play-bootstrap-record init-game \
  --evidence "$bootstrap_evidence")"
jq -e '
  .game == "init-game" and .recorded == true and .changed == true and
  .commitRequired == true and .appStatus == "draft" and
  .playAppId == "246813579" and
  (.evidenceSha256 | test("^[0-9a-f]{64}$"))
' <<<"$bootstrap_result" >/dev/null
bootstrap_receipt_relative="$(jq -r .evidence <<<"$bootstrap_result")"
bootstrap_receipt="$fixture/$bootstrap_receipt_relative"
bootstrap_receipt_sha="$(jq -r .evidenceSha256 <<<"$bootstrap_result")"
[[ -f "$bootstrap_receipt" && ! -L "$bootstrap_receipt" &&
  "$(stat -c %a "$bootstrap_receipt")" == 444 &&
  "$(sha256sum "$bootstrap_receipt" | awk '{print $1}')" == "$bootstrap_receipt_sha" &&
  "$(basename "$bootstrap_receipt" .json)" == "$bootstrap_receipt_sha" ]] ||
  fail 'Play bootstrap receipt was not stored content-addressed and read-only'
bootstrap_schema_ref="$(jq -r '.["$schema"]' "$bootstrap_receipt")"
[[ "$(realpath -m -- "$(dirname "$bootstrap_receipt")/$bootstrap_schema_ref")" == \
  "$fixture/schemas/play-app-bootstrap-evidence.schema.json" ]] ||
  fail 'Play bootstrap receipt schema reference does not resolve to the repository schema'
grep -Fxq 'play_console_app_id: "246813579"' "$fixture/games/init-game/game.yaml"
grep -Fxq 'play_app_signing_status: active' "$fixture/games/init-game/game.yaml"
grep -Fxq "android_app_signing_classical_certificate_sha256: $bootstrap_certificate" \
  "$fixture/games/init-game/game.yaml"
grep -Fxq 'release_signing_configured: false' "$fixture/games/init-game/game.yaml" ||
  fail 'Play bootstrap incorrectly claimed upload signing was already configured'
jq -e --arg evidence "$bootstrap_receipt_relative" --arg sha "$bootstrap_receipt_sha" \
  --arg contract "$bootstrap_contract_sha" --arg certificate "$bootstrap_certificate" \
  --arg developerId "$bootstrap_developer_id" '
    .state == "PROTOTYPE_ACCEPTED" and
    .external.playAppId == "246813579" and .external.appStatus == "draft" and
    .external.playDeveloperId == $developerId and
    .external.playAppSigningStatus == "active" and
    .external.playAppSigningCertificateSha256 == $certificate and
    .external.playBootstrap.status == "recorded" and
    .external.playBootstrap.evidence == $evidence and
    .external.playBootstrap.evidenceSha256 == $sha and
    .external.playBootstrap.contractSha256 == $contract and
    .external.playBootstrap.playDeveloperId == $developerId
  ' "$init_state" >/dev/null

bootstrap_state_sha="$(sha256sum "$init_state" | awk '{print $1}')"
bootstrap_manifest_sha="$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')"
bootstrap_replay="$(run_release play-bootstrap-record init-game \
  --evidence "$bootstrap_evidence")"
jq -e '.recorded == true and .changed == false and .commitRequired == true' \
  <<<"$bootstrap_replay" >/dev/null
[[ "$(sha256sum "$init_state" | awk '{print $1}')" == "$bootstrap_state_sha" &&
  "$(sha256sum "$fixture/games/init-game/game.yaml" | awk '{print $1}')" == "$bootstrap_manifest_sha" ]] ||
  fail 'exact Play bootstrap replay changed canonical files'

assert_fails 'must be committed before upload-key provisioning' \
  run_release authorize init-game provision_and_back_up_upload_key
assert_bootstrap_rejected 'conflicting Play app ID replay' \
  'conflicts with the accepted observation' '.playAppId = "975318642"'
assert_bootstrap_rejected 'conflicting valid certificate replay' \
  'conflicts with the accepted observation' \
  '.appSigning.classicalCertificateSha256 = ("BB:" * 31 + "BB")'

git -C "$fixture" add games/init-game
git -C "$fixture" commit -qm 'test: retain Play app bootstrap evidence'
bootstrap_committed_replay="$(run_release play-bootstrap-record init-game \
  --evidence "$bootstrap_evidence")"
jq -e '.recorded == true and .changed == false and .commitRequired == false' \
  <<<"$bootstrap_committed_replay" >/dev/null
cp -- "$init_state" "$fixture/.gf/init-state.before-publication.json"
jq '.external.appStatus = "published"' "$init_state" > "$init_state.tmp"
mv -f -- "$init_state.tmp" "$init_state"
jq -e '
  .external.appStatus == "published" and
  .external.playBootstrap.appStatus == "draft"
' <<<"$(run_release status init-game --json)" >/dev/null ||
  fail 'historical Draft bootstrap evidence did not survive app publication'
mv -f -- "$fixture/.gf/init-state.before-publication.json" "$init_state"
chmod 0644 "$bootstrap_receipt"
run_release status init-game --json >/dev/null ||
  fail 'safe 0644 Git-checkout mode invalidated committed Play bootstrap evidence'
chmod 0664 "$bootstrap_receipt"
assert_fails 'release state contains invalid, drifting, or unavailable Play app bootstrap evidence' \
  run_release status init-game --json
chmod 0444 "$bootstrap_receipt"
bootstrap_receipt_hardlink="$fixture/.gf/bootstrap-receipt-hardlink.json"
ln -- "$bootstrap_receipt" "$bootstrap_receipt_hardlink"
assert_fails 'release state contains invalid, drifting, or unavailable Play app bootstrap evidence' \
  run_release status init-game --json
unlink -- "$bootstrap_receipt_hardlink"
sed -i 's/^debug_smoke_semantics: Init Game ready$/debug_smoke_semantics: Init Game tampered/' \
  "$fixture/games/init-game/game.yaml"
assert_fails 'accepted prototype lacks a current independent agent-review receipt' \
  run_release status init-game --json
sed -i 's/^debug_smoke_semantics: Init Game tampered$/debug_smoke_semantics: Init Game ready/' \
  "$fixture/games/init-game/game.yaml"
jq -e '.authorized == true and
  .action == "provision_and_back_up_upload_key"' \
  <<<"$(run_release authorize init-game provision_and_back_up_upload_key)" >/dev/null

legacy_state="$fixture/games/legacy-game/docs/releases/0.9.0/release-state.json"
legacy_disposition_relative="$(jq -r .evidence.prototypeDisposition.path "$legacy_state")"
legacy_disposition="$fixture/$legacy_disposition_relative"
legacy_handoff_relative="$(jq -r .binding.deviceReview.evidence[0].path "$legacy_disposition")"
legacy_handoff="$fixture/$legacy_handoff_relative"

assert_invalid_legacy_disposition() {
  local label="$1" filter="$2" invalid_tmp invalid_sha invalid_relative state_backup invalid_state_sha
  invalid_tmp="$fixture/.gf/invalid-disposition.json"
  jq "$filter" "$legacy_disposition" > "$invalid_tmp"
  invalid_sha="$(sha256sum "$invalid_tmp" | awk '{print $1}')"
  invalid_relative="games/legacy-game/docs/releases/0.9.0/evidence/decisions/$invalid_sha.json"
  mv -f -- "$invalid_tmp" "$fixture/$invalid_relative"
  state_backup="$fixture/.gf/legacy-state.valid.json"
  cp -- "$legacy_state" "$state_backup"
  jq --arg path "$invalid_relative" --arg sha "$invalid_sha" \
    '.evidence.prototypeDisposition = {path:$path,sha256:$sha}' \
    "$state_backup" > "$legacy_state"
  invalid_state_sha="$(sha256sum "$legacy_state" | awk '{print $1}')"
  assert_fails 'accepted prototype lacks an exact content-bound owner disposition receipt' \
    run_release status legacy-game --json
  [[ "$(sha256sum "$legacy_state" | awk '{print $1}')" == "$invalid_state_sha" ]] ||
    fail "$label mutated release state while rejecting evidence"
  mv -f -- "$state_backup" "$legacy_state"
  unlink -- "$fixture/$invalid_relative"
}

assert_invalid_legacy_handoff() {
  local label="$1" filter="$2" handoff_tmp handoff_sha handoff_relative
  local disposition_tmp disposition_sha disposition_relative state_backup invalid_state_sha
  handoff_tmp="$fixture/.gf/invalid-handoff.json"
  jq "$filter" "$legacy_handoff" > "$handoff_tmp"
  handoff_sha="$(sha256sum "$handoff_tmp" | awk '{print $1}')"
  handoff_relative="${legacy_handoff_relative%/*}/$handoff_sha.json"
  mv -f -- "$handoff_tmp" "$fixture/$handoff_relative"
  chmod 0444 "$fixture/$handoff_relative"
  disposition_tmp="$fixture/.gf/invalid-handoff-disposition.json"
  jq --arg path "$handoff_relative" --arg sha "$handoff_sha" \
    '.binding.deviceReview.evidence = [{path:$path,sha256:$sha}]' \
    "$legacy_disposition" > "$disposition_tmp"
  disposition_sha="$(sha256sum "$disposition_tmp" | awk '{print $1}')"
  disposition_relative="games/legacy-game/docs/releases/0.9.0/evidence/decisions/$disposition_sha.json"
  mv -f -- "$disposition_tmp" "$fixture/$disposition_relative"
  state_backup="$fixture/.gf/legacy-state.valid.json"
  cp -- "$legacy_state" "$state_backup"
  jq --arg path "$disposition_relative" --arg sha "$disposition_sha" \
    '.evidence.prototypeDisposition = {path:$path,sha256:$sha}' \
    "$state_backup" > "$legacy_state"
  invalid_state_sha="$(sha256sum "$legacy_state" | awk '{print $1}')"
  assert_fails 'accepted prototype lacks an exact content-bound owner disposition receipt' \
    run_release status legacy-game --json
  [[ "$(sha256sum "$legacy_state" | awk '{print $1}')" == "$invalid_state_sha" ]] ||
    fail "$label mutated release state while rejecting device evidence"
  mv -f -- "$state_backup" "$legacy_state"
  unlink -- "$fixture/$disposition_relative"
  unlink -- "$fixture/$handoff_relative"
}

assert_invalid_legacy_disposition 'duplicate product-decision check ID' \
  '.checks[0].id = .checks[1].id'
assert_invalid_legacy_disposition 'future-dated product decision' \
  '.decidedOn = "2099-01-01"'
assert_invalid_legacy_disposition 'product decision predating the device handoff' \
  '.decidedOn = "2026-08-31"'
assert_invalid_legacy_handoff 'device handoff missing exact artifact package' \
  'del(.artifact.package)'
assert_invalid_legacy_handoff 'device handoff with duplicate/missing evidence kind' \
  '.evidence[0].kind = .evidence[1].kind'
near_future="$(date -u -d '+120 seconds' +%Y-%m-%dT%H:%M:%SZ)"
assert_invalid_legacy_handoff 'near-future-dated device handoff' \
  ".capturedAt = \"$near_future\""
assert_invalid_legacy_handoff 'device handoff certificate differing from runner receipt' \
  '.artifact.debugSignerCertificateSha256 = ("e" * 64)'

legacy_runner_receipt="$(jq -r .binding.reviewedArtifact.path "$legacy_disposition")"
legacy_runner_receipt="$fixture/$legacy_runner_receipt.receipt.json"
cp -- "$legacy_runner_receipt" "$fixture/.gf/legacy-runner-receipt.valid.json"
jq '.debugSignerCertificateSha256 = ("e" * 64)' \
  "$fixture/.gf/legacy-runner-receipt.valid.json" > "$legacy_runner_receipt"
legacy_state_sha="$(sha256sum "$legacy_state" | awk '{print $1}')"
assert_fails 'accepted prototype lacks an exact content-bound owner disposition receipt' \
  run_release status legacy-game --json
[[ "$(sha256sum "$legacy_state" | awk '{print $1}')" == "$legacy_state_sha" ]] ||
  fail 'tampered debug runner receipt mutated release state'
mv -f -- "$fixture/.gf/legacy-runner-receipt.valid.json" "$legacy_runner_receipt"

legacy_raw_evidence="$(jq -r .evidence[0].path "$legacy_handoff")"
chmod 0644 "$fixture/$legacy_raw_evidence"
legacy_state_sha="$(sha256sum "$legacy_state" | awk '{print $1}')"
assert_fails 'accepted prototype lacks an exact content-bound owner disposition receipt' \
  run_release status legacy-game --json
[[ "$(sha256sum "$legacy_state" | awk '{print $1}')" == "$legacy_state_sha" ]] ||
  fail 'mutable device evidence rejection changed release state'
chmod 0444 "$fixture/$legacy_raw_evidence"

# Historical migrations may have a truthful retrospective
# agent review dated after the already-recorded owner decision. Raw legacy
# device evidence identifies that one-time migration; native/structured
# handoffs remain subject to strict review -> device capture -> decision order.
legacy_review_relative="$(jq -r .evidence.prototypeReview.path "$legacy_state")"
legacy_review="$fixture/$legacy_review_relative"
legacy_retro_review_tmp="$fixture/.gf/legacy-retrospective-review.json"
jq '.reviewedOn = "2026-09-01"' "$legacy_review" > "$legacy_retro_review_tmp"
legacy_retro_review_sha="$(sha256sum "$legacy_retro_review_tmp" | awk '{print $1}')"
legacy_retro_review_relative="games/legacy-game/docs/releases/0.9.0/evidence/reviews/$legacy_retro_review_sha.json"
mv -f -- "$legacy_retro_review_tmp" "$fixture/$legacy_retro_review_relative"
legacy_raw_bindings="$(jq -c '[.evidence[] |
  select(.kind == "screenshotPng" or .kind == "sanitizedUiXml") |
  {path,sha256}]' "$legacy_handoff")"
legacy_retro_disposition_tmp="$fixture/.gf/legacy-retrospective-disposition.json"
jq --arg review "$legacy_retro_review_relative" \
  --arg reviewSha "$legacy_retro_review_sha" \
  --argjson rawEvidence "$legacy_raw_bindings" '
    .decidedOn = "2026-08-31" |
    .binding.prototypeReview = {path:$review,sha256:$reviewSha} |
    .binding.deviceReview.evidence = $rawEvidence
  ' "$legacy_disposition" > "$legacy_retro_disposition_tmp"
legacy_retro_disposition_sha="$(sha256sum "$legacy_retro_disposition_tmp" | awk '{print $1}')"
legacy_retro_disposition_relative="games/legacy-game/docs/releases/0.9.0/evidence/decisions/$legacy_retro_disposition_sha.json"
mv -f -- "$legacy_retro_disposition_tmp" "$fixture/$legacy_retro_disposition_relative"
cp -- "$legacy_state" "$fixture/.gf/legacy-state.before-retrospective-migration.json"
jq --arg review "$legacy_retro_review_relative" \
  --arg reviewSha "$legacy_retro_review_sha" \
  --arg disposition "$legacy_retro_disposition_relative" \
  --arg dispositionSha "$legacy_retro_disposition_sha" '
    .evidence.prototypeReview = {path:$review,sha256:$reviewSha} |
    .evidence.prototypeDisposition = {path:$disposition,sha256:$dispositionSha}
  ' "$fixture/.gf/legacy-state.before-retrospective-migration.json" > "$legacy_state"
jq -e '.state == "CLOSED_TEST_PREPARED"' \
  <<<"$(run_release status legacy-game --json)" >/dev/null
mv -f -- "$fixture/.gf/legacy-state.before-retrospective-migration.json" "$legacy_state"
unlink -- "$fixture/$legacy_retro_disposition_relative"
unlink -- "$fixture/$legacy_retro_review_relative"

cp -- "$fixture/games/legacy-game/game.yaml" "$fixture/.gf/legacy-game.valid.yaml"
sed -i 's/legacy-game game ready/legacy-game later marker/' \
  "$fixture/games/legacy-game/game.yaml"
jq -e '.state == "CLOSED_TEST_PREPARED"' \
  <<<"$(run_release status legacy-game --json)" >/dev/null
mv -f -- "$fixture/.gf/legacy-game.valid.yaml" "$fixture/games/legacy-game/game.yaml"

legacy_decisions_directory="$(dirname "$legacy_disposition")"
legacy_decisions_real="${legacy_decisions_directory}-real"
mv -f -- "$legacy_decisions_directory" "$legacy_decisions_real"
ln -s -- "$(basename "$legacy_decisions_real")" "$legacy_decisions_directory"
assert_fails 'exact current core-design approval receipt' \
  run_release status legacy-game --json
unlink -- "$legacy_decisions_directory"
mv -f -- "$legacy_decisions_real" "$legacy_decisions_directory"

legacy_handoff_files="$(dirname "$(jq -r .evidence[0].path "$legacy_handoff" | \
  sed "s#^#$fixture/#")")"
legacy_handoff_files_real="${legacy_handoff_files}-real"
mv -f -- "$legacy_handoff_files" "$legacy_handoff_files_real"
ln -s -- "$(basename "$legacy_handoff_files_real")" "$legacy_handoff_files"
assert_fails 'accepted prototype lacks an exact content-bound owner disposition receipt' \
  run_release status legacy-game --json
unlink -- "$legacy_handoff_files"
mv -f -- "$legacy_handoff_files_real" "$legacy_handoff_files"

cp "$legacy_state" "$fixture/.gf/legacy-state.original"
jq '.state = "DESIGN_PENDING" | .automationContract.active = false | .candidate = null |
  .evidence = {designDecision:null,prototypeReview:null,
    prototypeDisposition:null,candidateReview:null}' \
  "$fixture/.gf/legacy-state.original" > "$legacy_state"
jq -e '.state == "DESIGN_PENDING" and .automationContract.active == false' \
  <<<"$(run_release status legacy-game --json)" >/dev/null
assert_fails 'release authority is inactive or stopped' \
  run_release authorize legacy-game build_sign_and_qualify_candidate
: > "$fixture/.gf/gf-calls.log"
assert_fails 'before any Play access; found DESIGN_PENDING' \
  run_release advance legacy-game --until closed-testing
[[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
  fail 'pre-GO release advance invoked an external tool before lifecycle rejection'
jq '.state = "STOPPED" | .automationContract.active = false' \
  "$fixture/.gf/legacy-state.original" > "$legacy_state"
jq -e '.changed == false and .state == "STOPPED" and
  .classification == "HUMAN_DECISION"' \
  <<<"$(run_release init legacy-game)" >/dev/null
assert_fails 'release advance is unavailable because the release is stopped' \
  run_release advance legacy-game --until closed-testing
mv -f -- "$fixture/.gf/legacy-state.original" "$legacy_state"

legacy_state_sha="$(sha256sum "$legacy_state" | awk '{print $1}')"
superseded="$(run_release supersede legacy-game)"
jq -e '
  .changed == true and .classification == "AUTO_PENDING" and
  .previousVersion == {versionName:"0.9.0",versionCode:4} and
  .successor.versionName == "0.9.1" and .successor.versionCode == 10 and
  .successor.state == "PROTOTYPE_ACCEPTED" and
  (.action | test("candidate review"; "i"))
' <<<"$superseded" >/dev/null
[[ "$(sha256sum "$legacy_state" | awk '{print $1}')" == "$legacy_state_sha" ]] ||
  fail 'legacy supersession changed historical release evidence'
grep -Fxq 'version: 0.9.1+10' "$fixture/games/legacy-game/pubspec.yaml"
successor_state="$fixture/games/legacy-game/docs/releases/0.9.1/release-state.json"
jq -e '
  .state == "PROTOTYPE_ACCEPTED" and .versionName == "0.9.1" and .versionCode == 10 and
  .candidate == null and .automationContract.active == true and
  .evidence.designDecision != null and .evidence.prototypeReview != null and
  .evidence.prototypeDisposition != null and .evidence.candidateReview == null and
  .external.internalTrack == {name:"internal",status:"pending",versionCode:10} and
  .external.closedTrack == {name:"alpha",status:"pending",versionCode:10} and
  .external.supersededFrom.versionCode == 4
' "$successor_state" >/dev/null
git -C "$fixture" add games/legacy-game
git -C "$fixture" commit -qm 'test: retain generated legacy successor'
jq -e '.state == "PROTOTYPE_ACCEPTED" and .automationContract.active == true and
  .external.supersededFrom.versionCode == 4' \
  <<<"$(run_release status legacy-game --json)" >/dev/null
: > "$fixture/.gf/gf-calls.log"
assert_fails 'release advance requires MVP_FROZEN' \
  run_release advance legacy-game --until closed-testing
[[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
  fail 'unreviewed successor reached Google or another delegated command'
jq -e '.authorized == true and .action == "monitor_internal_and_closed_tracks"' \
  <<<"$(run_release authorize legacy-game monitor_internal_and_closed_tracks)" >/dev/null

console_state_sha="$(sha256sum "$fixture_state" | awk '{print $1}')"
wrong_console="$fixture/.gf/wrong-console.json"
jq '.controls.privacyPolicy = "https://attacker.invalid/privacy"' \
  "$fixture/$console_evidence_relative" > "$wrong_console"
assert_fails 'does not match the exact game/version/app or complete approved control set' \
  run_release console-record test-game --evidence "$wrong_console"
jq '.controls.targetAudienceAndChildDirectedContent.targetAgeGroups += ["5_and_under"]' \
  "$fixture/$console_evidence_relative" > "$wrong_console"
assert_fails 'does not match the exact game/version/app or complete approved control set' \
  run_release console-record test-game --evidence "$wrong_console"
jq '.observedAt = "2020-01-01T00:00:00Z"' \
  "$fixture/$console_evidence_relative" > "$wrong_console"
assert_fails 'must not be future-dated or older than 30 days' \
  run_release console-record test-game --evidence "$wrong_console"
mv -f -- "$capture" "$capture.saved"
assert_fails 'capture is missing' \
  run_release console-record test-game --evidence "$fixture/$console_evidence_relative"
mv -f -- "$capture.saved" "$capture"
[[ "$(sha256sum "$fixture_state" | awk '{print $1}')" == "$console_state_sha" ]] ||
  fail 'rejected Console observations changed canonical release state'

# Workflow evidence written after candidate review changes orchestration state,
# not the reviewed or buildable product.
post_review_workflow_dir="$fixture/games/test-game/docs/evidence/workflow/test-goal"
mkdir -p "$post_review_workflow_dir"
printf '%s\n' '{"kind":"accepted-game-handoff","schemaVersion":1}' > \
  "$post_review_workflow_dir/handoff.json"
git -C "$fixture" add games/test-game/docs/evidence/workflow/test-goal/handoff.json
git -C "$fixture" commit -qm 'test: retain post-review workflow handoff'

status="$(run_release status test-game --json)"
jq -e '.state == "MVP_FROZEN" and .source.dirty == false' <<<"$status" >/dev/null

if sed -n '/^release_advance() {/,/^}/p' "$release_tool" |
  grep -Fq '"$gf_tool" check "$game"'; then
  fail 'release advance repeats the full check already bound by candidate review'
fi

snapshot_pointer="$fixture/.gf/releases/test-game/7/current-snapshot"
snapshot_root="$fixture/.gf/releases/test-game/7/snapshots"
[[ ! -e "$snapshot_pointer" && ! -e "$snapshot_root" ]] ||
  fail 'snapshot knowledge-barrier fixture unexpectedly already exists'
: > "$fixture/.gf/knowledge-calls.log"
GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST=1
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release snapshot test-game
unset GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST
[[ ! -e "$snapshot_pointer" && ! -e "$snapshot_root" ]] ||
  fail 'knowledge changed during snapshot creation but candidate evidence was frozen'
[[ "$(sed -n '1p' "$fixture/.gf/knowledge-calls.log")" == 'test-game VALID_CURRENT' &&
  "$(sed -n '2p' "$fixture/.gf/knowledge-calls.log")" == 'test-game CHANGED' ]] ||
  fail 'release snapshot did not reverify knowledge before freezing evidence'
snapshot_symlink_target="$fixture/.gf/snapshot-pointer-sentinel"
printf 'do not overwrite through current-snapshot\n' > "$snapshot_symlink_target"
snapshot_symlink_sha="$(sha256sum "$snapshot_symlink_target" | awk '{print $1}')"
ln -s -- "$snapshot_symlink_target" "$snapshot_pointer"
assert_fails 'current pointer must not be symlinks' run_release snapshot test-game
[[ "$(sha256sum "$snapshot_symlink_target" | awk '{print $1}')" == "$snapshot_symlink_sha" ]] ||
  fail 'snapshot pointer symlink overwrote its target'
unlink -- "$snapshot_pointer"

snapshot="$(run_release snapshot test-game)"
jq -e '.clean == true and (.gitCommit | test("^[0-9a-f]{40}$")) and
  (.sourceArchiveSha256 | test("^[0-9a-f]{64}$")) and
  .buildSourceSha256 == "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" and
  (.contractSha256 | test("^[0-9a-f]{64}$"))' <<<"$snapshot" >/dev/null
[[ -f "$(jq -r .sourceArchive <<<"$snapshot")" ]]
snapshot_manifest="$(<"$fixture/.gf/releases/test-game/7/current-snapshot")"
snapshot_manifest_sha="$(sha256sum "$snapshot_manifest" | awk '{print $1}')"
snapshot_again="$(run_release snapshot test-game)"
[[ "$(sha256sum "$snapshot_manifest" | awk '{print $1}')" == "$snapshot_manifest_sha" ]]
[[ "$(jq -Sc . <<<"$snapshot_again")" == "$(jq -Sc . <<<"$snapshot")" ]]

authorization="$(run_release authorize test-game build_sign_and_qualify_candidate)"
jq -e '.authorized == true and .action == "build_sign_and_qualify_candidate"' \
  <<<"$authorization" >/dev/null

source_sha="$(jq -r .buildSourceSha256 <<<"$snapshot")"
artifact_dir="$fixture/.gf/artifacts/test-game/$source_sha/android-bundle"
mkdir -p "$artifact_dir"
artifact="$artifact_dir/app-release.aab"
printf 'fake signed aab\n' > "$artifact"
artifact_sha="$(sha256sum "$artifact" | awk '{print $1}')"
printf '%s  %s\n' "$artifact_sha" "${artifact#"$fixture"/}" > "$artifact.sha256"
git_commit="$(git -C "$fixture" rev-parse HEAD)"
git_tree="$(jq -r .gitTree <<<"$snapshot")"
policy_sha="$(sha256sum "$fixture/config/android-release-policy.json" | awk '{print $1}')"
contract_sha="$(jq -Sc .automationContract "$fixture_state" | sha256sum | awk '{print $1}')"
upload_certificate='33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33:33'
built_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
unsigned="$artifact_dir/app-release-unsigned.aab"
printf 'fake unsigned aab\n' > "$unsigned"
unsigned_sha="$(sha256sum "$unsigned" | awk '{print $1}')"
printf '%s  %s\n' "$unsigned_sha" "${unsigned#"$fixture"/}" > "$unsigned.sha256"
unsigned_sidecar_sha="$(sha256sum "$unsigned.sha256" | awk '{print $1}')"

signing_root="$fixture/.gf/releases/test-game/7"
mkdir -p "$signing_root/signing-requests" "$signing_root/signing-receipts"
request_tmp="$signing_root/signing-request.pending.json"
jq -n --arg state "$fixture_state" --arg snapshot "$snapshot_manifest" \
  --arg snapshotSha "$snapshot_manifest_sha" --arg commit "$git_commit" \
  --arg tree "$git_tree" --arg source "$source_sha" --arg contract "$contract_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecar "$unsigned.sha256" --arg sidecarSha "$unsigned_sidecar_sha" \
  --arg artifact "$artifact" '
    {"$schema":"../../../../../schemas/android-signing-request.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-request",game:"test-game",
     package:"com.polarthread.testgame",versionName:"1.2.3",versionCode:7,
     capabilityProfile:"local_only_no_sdk",contractSha256:$contract,releaseState:$state,
     snapshotManifest:$snapshot,snapshotManifestSha256:$snapshotSha,
     gitCommit:$commit,gitTree:$tree,buildSourceSha256:$source,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     unsignedChecksumSidecar:$sidecar,unsignedChecksumSidecarSha256:$sidecarSha,
     outputArtifact:$artifact}
  ' > "$request_tmp"
request_sha="$(sha256sum "$request_tmp" | awk '{print $1}')"
request="$signing_root/signing-requests/$request_sha.json"
mv -f -- "$request_tmp" "$request"

transfer="$artifact.signer-transfer.json"
jq -n --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg artifact "$artifact" --arg artifactSha "$artifact_sha" --arg at "$built_at" \
  --arg job "games-factory-signer-${request_sha:0:20}" '
    {"$schema":"../../../../../schemas/android-signer-transfer.schema.json",
     schemaVersion:1,kind:"games-factory-isolated-signer-transfer",
     signingRequest:$request,signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     signedArtifact:$artifact,signedArtifactSha256:$artifactSha,
     namespace:"games-factory-release",job:$job,container:"signer",
     pod:($job + "-fixture"),transferredAt:$at}
  ' > "$transfer"
transfer_sha="$(sha256sum "$transfer" | awk '{print $1}')"

signing_receipt_tmp="$signing_root/signing-receipt.pending.json"
jq -n --arg snapshot "$snapshot_manifest" --arg snapshotSha "$snapshot_manifest_sha" \
  --arg commit "$git_commit" --arg tree "$git_tree" --arg source "$source_sha" \
  --arg contract "$contract_sha" --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecarSha "$unsigned_sidecar_sha" --arg transfer "$transfer" \
  --arg transferSha "$transfer_sha" --arg artifact "$artifact" \
  --arg artifactSha "$artifact_sha" --arg certificate "$upload_certificate" \
  --arg at "$built_at" '
    {"$schema":"../../../../../schemas/android-signing-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-result",game:"test-game",
     package:"com.polarthread.testgame",versionName:"1.2.3",versionCode:7,
     capabilityProfile:"local_only_no_sdk",contractSha256:$contract,
     snapshotManifest:$snapshot,snapshotManifestSha256:$snapshotSha,
     gitCommit:$commit,gitTree:$tree,buildSourceSha256:$source,
     signingRequest:$request,signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     unsignedChecksumSidecarSha256:$sidecarSha,
     signerTransfer:$transfer,signerTransferSha256:$transferSha,
     signedArtifact:$artifact,signedArtifactSha256:$artifactSha,
     uploadCertificateSha256:$certificate,verifiedAt:$at,
     verification:{requestContentAddressed:true,contractMatched:true,snapshotMatched:true,
       runnerChecksumMatched:true,isolatedSignerTransferMatched:true,
       signedPayloadMatchedUnsignedArtifact:true,uploadCertificateMatched:true,
       productionCredentialPersistedOnHost:false,kubernetesSecretCreated:false}}
  ' > "$signing_receipt_tmp"
signing_receipt_sha="$(sha256sum "$signing_receipt_tmp" | awk '{print $1}')"
signing_receipt="$signing_root/signing-receipts/$signing_receipt_sha.json"
mv -f -- "$signing_receipt_tmp" "$signing_receipt"

jq -n --arg source "$source_sha" --arg artifact "$artifact" --arg sha "$artifact_sha" \
  --arg commit "$git_commit" --arg tree "$git_tree" --arg policySha "$policy_sha" \
  --arg snapshot "$snapshot_manifest" --arg snapshotSha "$snapshot_manifest_sha" \
  --arg contract "$contract_sha" --arg unsigned "$unsigned" \
  --arg unsignedSha "$unsigned_sha" --arg sidecarSha "$unsigned_sidecar_sha" \
  --arg request "$request" --arg requestSha "$request_sha" \
  --arg signingReceipt "$signing_receipt" --arg signingReceiptSha "$signing_receipt_sha" \
  --arg transfer "$transfer" --arg transferSha "$transfer_sha" \
  --arg certificate "$upload_certificate" --arg builtAt "$built_at" '
    {"$schema":"../../../../../schemas/android-release-build-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-inspected-android-release-build",
     game:"test-game",sourceSha256:$source,gitCommit:$commit,gitTree:$tree,
     artifact:$artifact,artifactSha256:$sha,package:"com.polarthread.testgame",
     snapshotManifest:$snapshot,snapshotManifestSha256:$snapshotSha,
     contractSha256:$contract,unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     unsignedChecksumSidecarSha256:$sidecarSha,
     signingRequest:$request,signingRequestSha256:$requestSha,
     signingReceipt:$signingReceipt,signingReceiptSha256:$signingReceiptSha,
     signerTransfer:$transfer,signerTransferSha256:$transferSha,
     versionName:"1.2.3",versionCode:7,uploadCertificateSha256:$certificate,debuggable:false,
     targetSdk:36,abis:["arm64-v8a","x86_64"],
     releasePolicy:{schemaVersion:1,reviewedOn:"2026-09-01",
       sha256:$policySha,minimumTargetSdk:36},
     capabilityProfile:"local_only_no_sdk",
     capabilityInventorySha256:("e" * 64),releasePermissions:[],
     pageAlignment:"PAGE_ALIGNMENT_16K",elfLoadAlignment16K:true,builtAt:$builtAt}
  ' > "$artifact.receipt.json"

runtime_contract_sha="$(printf '%064d' 0 | tr '0' b)"
runtime_scenario_sha="$(printf '%064d' 0 | tr '0' c)"
write_runtime_receipt() {
  local directory="$1" kind="$2" source_artifact_sha="$3" source_aab_sha="$4"
  mkdir -p "$directory"
  jq -n --arg kind "$kind" --arg source "$source_artifact_sha" \
    --arg aab "$source_aab_sha" --arg contract "$runtime_contract_sha" \
    --arg scenario "$runtime_scenario_sha" '
      {schemaVersion: 1, result: "PASS", game: "test-game",
       package: "com.polarthread.testgame", versionName: "1.2.3", versionCode: 7,
       sourceKind: $kind, sourceArtifactSha256: $source,
       sourceAabSha256: $aab, aabSha256: $aab,
       runtimeApkSha256: $source, contractSha256: $contract,
       cacheContractSha256: ("d" * 64), scenarioSha256: $scenario,
       scenarioVersion: 1, scenarioCoverage: "launch-play-result-replay",
       scenarioStepCount: 6, scenarioCompleted: true,
       pageSizeBytes: 16384, zipalignPage16: true,
       packageForeground: true, semanticMarkerFound: true, fatalMarkerCount: 0,
       adbCredentialsPersisted: false, cacheVerified: true,
       createdAt: "2026-09-01T00:00:00Z", evidence: []}
    ' > "$directory/receipt.json"
}

aab_runtime_evidence="$fixture/.gf/evidence/test-game/runtime-16k/$artifact_sha/$runtime_contract_sha"
write_runtime_receipt "$aab_runtime_evidence" signed-aab-derived-apk \
  "$artifact_sha" "$artifact_sha"

play_delivery_dir="$fixture/.gf/releases/test-game/7/evidence/play-generated"
mkdir -p "$play_delivery_dir"
play_apk="$play_delivery_dir/universal.apk"
printf 'fake Play-generated universal APK\n' > "$play_apk"
play_apk_sha="$(sha256sum "$play_apk" | awk '{print $1}')"
printf '%s  %s\n' "$play_apk_sha" "${play_apk#"$fixture"/}" > "$play_apk.sha256"
jq -n --arg artifact "$play_apk" --arg sha "$play_apk_sha" \
  --arg source "$artifact_sha" '
    {schemaVersion: 1, game: "test-game", artifact: $artifact,
     artifactSha256: $sha, package: "com.polarthread.testgame",
     versionName: "1.2.3", versionCode: 7,
     appSigningCertificateSha256: "11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11",
     sourceAabSha256: $source, playAppId: "123456789", track: "internal",
     downloadedAt: "2026-09-01T00:00:00Z"}
  ' > "$play_apk.receipt.json"
play_runtime_evidence="$fixture/.gf/evidence/test-game/runtime-16k/play-apk/$play_apk_sha/$runtime_contract_sha"
write_runtime_receipt "$play_runtime_evidence" play-generated-apk \
  "$play_apk_sha" "$artifact_sha"

inspection="$(jq -n --arg sha256 "$artifact_sha" --arg certificate "$upload_certificate" \
  --arg policySha "$policy_sha" '
    {package:"com.polarthread.testgame",versionName:"1.2.3",versionCode:7,
     sha256:$sha256,uploadCertificateSha256:$certificate,targetSdk:36,
     abis:["arm64-v8a","x86_64"],
     releasePolicy:{schemaVersion:1,reviewedOn:"2026-09-01",
       sha256:$policySha,minimumTargetSdk:36},
     capabilityProfile:"local_only_no_sdk",capabilityInventory:{sha256:("e" * 64)},
     releasePermissions:[],pageAlignment:"PAGE_ALIGNMENT_16K",
     elfLoadAlignment16K:true,debuggable:false}
  ')"

build_receipt_backup="$fixture/.gf/build-receipt.valid.json"
cp -- "$artifact.receipt.json" "$build_receipt_backup"
assert_invalid_build_receipt() {
  local label="$1" filter="$2" state_sha
  state_sha="$(sha256sum "$fixture_state" | awk '{print $1}')"
  jq "$filter" "$build_receipt_backup" > "$artifact.receipt.json"
  : > "$fixture/.gf/gf-calls.log"
  assert_fails 'signed build receipt does not prove the exact full snapshot/signing/artifact chain' \
    env GF_RELEASE_TEST_INSPECTION_JSON="$inspection" \
    GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
    GF_RELEASE_REPO_ROOT="$fixture" GF_RELEASE_DOCTOR_SKIP_EXTERNAL=true \
    GF_RELEASE_TEST_CALL_LOG="$fixture/.gf/gf-calls.log" \
    "$release_tool" plan test-game --track internal --artifact "$artifact"
  [[ "$(sha256sum "$fixture_state" | awk '{print $1}')" == "$state_sha" ]] ||
    fail "$label changed release state"
  [[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
    fail "$label reached a runtime, Google, or other delegated command"
}
assert_invalid_build_receipt 'receipt missing gitTree' 'del(.gitTree)'
assert_invalid_build_receipt 'receipt with string versionCode' '.versionCode = "7"'
assert_invalid_build_receipt 'receipt with a forged signing-receipt hash' \
  '.signingReceiptSha256 = ("f" * 64)'
cp -- "$build_receipt_backup" "$artifact.receipt.json"

direct_state_backup="$fixture/.gf/direct-plan-state.backup.json"
cp -- "$fixture_state" "$direct_state_backup"
direct_plan="$(GF_RELEASE_TEST_INSPECTION_JSON="$inspection" run_release plan test-game \
  --track closed --artifact "$artifact")"
jq -e --arg sha "$artifact_sha" '
  .mode == "direct_upload" and .requestedTrack == "closed" and
  .track == "alpha" and .sourceTrack == null and .releaseStatus == "draft" and
  .testerGroup == "factory-testers@example.com" and .artifactSha256 == $sha and
  (.artifact | contains("/.gf/releases/test-game/7/retained-" + $sha + "/app-release.aab")) and
  (.runtimeEvidence | contains("/.gf/evidence/test-game/runtime-16k/" + $sha + "/")) and
  (.planSha256 | test("^[0-9a-f]{64}$"))
' <<<"$direct_plan" >/dev/null ||
  fail 'closed planning did not produce one exact direct-upload transaction'
direct_plan_file="$(jq -r .plan <<<"$direct_plan")"
direct_candidate_commit="$(jq -r .gitCommit <<<"$direct_plan")"
chmod u+w -- "$direct_plan_file"
unlink -- "$direct_plan_file"
git -C "$fixture" commit --allow-empty -qm 'test: tooling-only release follow-up'
direct_plan="$(GF_RELEASE_TEST_INSPECTION_JSON="$inspection" run_release plan test-game \
  --track closed --artifact "$artifact")"
jq -e --arg commit "$direct_candidate_commit" '.gitCommit == $commit' \
  <<<"$direct_plan" >/dev/null ||
  fail 'direct plan regeneration relabeled the unchanged qualified candidate'
direct_plan_file="$(jq -r .plan <<<"$direct_plan")"
git -C "$fixture" reset --soft "$direct_candidate_commit"
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/knowledge-calls.log"
GF_RELEASE_TEST_KNOWLEDGE_STATUS=CHANGED
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release apply "$direct_plan_file"
unset GF_RELEASE_TEST_KNOWLEDGE_STATUS
[[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
  fail 'direct release apply reached Google when knowledge was already changed'
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/knowledge-calls.log"
GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST=1
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release apply "$direct_plan_file"
unset GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST
[[ "$(sed -n '1p' "$fixture/.gf/knowledge-calls.log")" == 'test-game VALID_CURRENT' &&
  "$(sed -n '2p' "$fixture/.gf/knowledge-calls.log")" == 'test-game CHANGED' &&
  "$(wc -l < "$fixture/.gf/knowledge-calls.log")" == 2 ]] ||
  fail 'direct release apply did not reverify knowledge immediately before mutation'
if grep -Eq '^google .* --commit( |$)' "$fixture/.gf/gf-calls.log"; then
  fail 'direct release apply mutated Google after knowledge changed'
fi
knowledge_blocked_result="$fixture/.gf/releases/test-game/7/results/closed-$artifact_sha.json"
jq -e '.status == "applying"' "$knowledge_blocked_result" >/dev/null ||
  fail 'knowledge change did not leave a recoverable pre-mutation apply journal'
chmod u+w -- "$knowledge_blocked_result"
rm -f -- "$knowledge_blocked_result"
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/capability.log"
run_release apply "$direct_plan_file" > "$fixture/.gf/direct-closed-apply.json"
jq -e '
  .state == "CLOSED_TEST_PREPARED" and
  .external.internalTrack.status == "pending" and
  .external.closedTrack == {
    name:"alpha",status:"draft",versionCode:7,
    testerGroup:"factory-testers@example.com"}
' "$fixture_state" >/dev/null ||
  fail 'direct closed apply did not retain the exact prepared closed-track state'
[[ "$(grep -c '^google play publish test-game alpha draft .* --group factory-testers@example.com --commit ' \
  "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'direct closed apply did not use exactly one Alpha publish command'
if grep -Eq '^google play (publish test-game internal|promote|testers sync)' \
  "$fixture/.gf/gf-calls.log"; then
  fail 'direct closed apply used an internal or second-track detour'
fi
jq -s -e '
  ([.[] | .action] | sort) ==
    ["assign_configured_tester_group","start_closed_test"]
' "$fixture/.gf/capability.log" >/dev/null ||
  fail 'direct closed apply did not bind both mutations to one journal'
direct_result="$fixture/.gf/releases/test-game/7/results/closed-$artifact_sha.json"
jq '.external.appStatus = "published"' "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
run_release apply "$direct_plan_file" >/dev/null
jq -e '
  .state == "CLOSED_TEST_STARTED" and
  .external.appStatus == "published" and
  .external.closedTrack.status == "completed"
' "$fixture_state" >/dev/null ||
  fail 'completed Draft direct plan did not replay after first app publication'
chmod u+w -- "$direct_result"
unlink -- "$direct_result"
unlink -- "$direct_plan_file"
mv -f -- "$direct_state_backup" "$fixture_state"

plan="$(GF_RELEASE_TEST_INSPECTION_JSON="$inspection" run_release plan test-game \
  --track internal --artifact "$artifact")"
jq -e --arg sha "$artifact_sha" '
  .mode == "upload" and .track == "internal" and .artifactSha256 == $sha and
  .releaseStatus == "draft" and
  (.artifact | contains("/.gf/releases/test-game/7/retained-" + $sha + "/app-release.aab")) and
  (.artifactReceiptSha256 | test("^[0-9a-f]{64}$")) and
  (.retentionManifest | contains("/.gf/releases/test-game/7/retained-" + $sha + "/")) and
  (.retentionManifestSha256 | test("^[0-9a-f]{64}$")) and
  (.runtimeEvidence | contains("/.gf/evidence/test-game/runtime-16k/" + $sha + "/")) and
  (.runtimeReceiptSha256 | test("^[0-9a-f]{64}$")) and
  (.runtimeContractSha256 | test("^[0-9a-f]{64}$")) and
  (.runtimeScenarioSha256 | test("^[0-9a-f]{64}$")) and
  (.planSha256 | test("^[0-9a-f]{64}$"))
' <<<"$plan" >/dev/null
retained_artifact="$(jq -r .artifact <<<"$plan")"
[[ -f "$retained_artifact" && -f "$retained_artifact.receipt.json" ]]

plan_file="$(jq -r .plan <<<"$plan")"
[[ "$(stat -c %a -- "$plan_file")" == 444 ]] ||
  fail 'canonical release plan is not retained read-only'
chmod 0644 "$plan_file"
assert_fails 'immutable read-only plan with mode 0444' \
  run_release apply "$plan_file"
chmod 0444 "$plan_file"
canonical_plan_backup="$fixture/.gf/canonical-release-plan.backup"
cp -- "$plan_file" "$canonical_plan_backup"
chmod 0644 "$plan_file"
jq -c . "$canonical_plan_backup" > "$plan_file"
chmod 0444 "$plan_file"
assert_fails 'canonical sorted JSON plan bytes' run_release apply "$plan_file"
mv -f -- "$canonical_plan_backup" "$plan_file"
chmod 0444 "$plan_file"
assert_fails 'candidate-state Play-generated APK verification requires a completed internal plan' \
  run_release authorize test-game verify_play_generated_apks --plan "$plan_file"
copied_plan="$fixture/.gf/copied-release-plan.json"
cp -- "$plan_file" "$copied_plan"
chmod 0444 "$copied_plan"
assert_fails 'exact canonical immutable release plan' \
  run_release apply "$copied_plan"
symlinked_plan="$(dirname "$plan_file")/internal-symlink.json"
ln -s -- "$plan_file" "$symlinked_plan"
assert_fails 'nonsymlink plan path' run_release apply "$symlinked_plan"
rm -f -- "$symlinked_plan"
plan_directory="$(dirname "$plan_file")"
real_plan_directory="${plan_directory}-real"
mv -f -- "$plan_directory" "$real_plan_directory"
ln -s -- "$(basename "$real_plan_directory")" "$plan_directory"
assert_fails 'canonical plan path with no symlinked parent' \
  run_release apply "$plan_file"
rm -f -- "$plan_directory"
mv -f -- "$real_plan_directory" "$plan_directory"
rm -f -- "$copied_plan"

conflicting_result="$fixture/.gf/releases/test-game/7/results/internal-$artifact_sha.json"
mkdir -p "$(dirname "$conflicting_result")"
jq -n --arg plan "$plan_file" '
  {schemaVersion:1,status:"complete",plan:$plan,planSha256:("0" * 64),
   appliedAt:"2026-09-01T00:00:00Z",commit:{synthetic:true}}
' > "$conflicting_result"
conflicting_result_sha="$(sha256sum "$conflicting_result" | awk '{print $1}')"
assert_fails 'refusing to overwrite audit evidence' \
  run_release apply "$plan_file"
[[ "$(sha256sum "$conflicting_result" | awk '{print $1}')" == \
  "$conflicting_result_sha" ]] || fail 'conflicting completed result was overwritten'
rm -f -- "$conflicting_result"
tampered_upload_plan="$(mktemp "$(dirname "$plan_file")/.tampered-upload.XXXXXXXX.json")"
jq '.track = "alpha"' "$plan_file" > "$tampered_upload_plan"
if run_release apply "$tampered_upload_plan" >/dev/null 2>&1; then
  echo 'apply unexpectedly accepted an upload plan aimed at the closed track' >&2
  exit 1
fi
rm -f -- "$tampered_upload_plan"

plan_sha="$(sha256sum "$plan_file" | awk '{print $1}')"
recovery_state_backup="$fixture/.gf/recovery-state.backup.json"
cp -- "$fixture_state" "$recovery_state_backup"
write_interrupted_apply_journal "$conflicting_result" test-game 7 "$plan_file" \
  upload_internal "$plan_sha" verify_play_generated_apks "$plan_sha"
: > "$fixture/.gf/gf-calls.log"
recovered_upload="$(run_release apply "$plan_file")"
jq -e '
  .status == "complete" and .recovered == true and
  .commit.recoveredFromLiveTrack == true and
  (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' <<<"$recovered_upload" >/dev/null ||
  fail 'interrupted upload was not completed from exact live Play evidence'
[[ "$(stat -c %a -- "$conflicting_result")" == 400 ]] ||
  fail 'recovered upload journal was not sealed read-only'
if grep -Eq '^google play publish .* --commit ' "$fixture/.gf/gf-calls.log"; then
  fail 'live-recovered upload repeated a remote publish mutation'
fi
mv -f -- "$recovery_state_backup" "$fixture_state"
rm -f -- "$conflicting_result"

write_interrupted_apply_journal "$conflicting_result" test-game 7 "$plan_file" \
  upload_internal "$plan_sha" verify_play_generated_apks "$plan_sha"
: > "$fixture/.gf/gf-calls.log"
export GF_RELEASE_TEST_PLAY_PARTIAL=bundle-only
assert_fails 'only partially visible on Play' \
  run_release apply "$plan_file"
unset GF_RELEASE_TEST_PLAY_PARTIAL
if grep -Eq '^google play publish .* --commit ' "$fixture/.gf/gf-calls.log"; then
  fail 'partially visible upload retried a version-consuming mutation'
fi
rm -f -- "$conflicting_result"

write_interrupted_apply_journal "$conflicting_result" test-game 7 "$plan_file" \
  upload_internal "$plan_sha" verify_play_generated_apks "$plan_sha"
: > "$fixture/.gf/gf-calls.log"
export GF_RELEASE_TEST_PLAY_STATUS_UNAVAILABLE=1
assert_fails 'cannot reconcile the previous applying journal' \
  run_release apply "$plan_file"
unset GF_RELEASE_TEST_PLAY_STATUS_UNAVAILABLE
if grep -Eq '^google play publish .* --commit ' "$fixture/.gf/gf-calls.log"; then
  fail 'unreconciled upload retried a remote publish mutation'
fi
rm -f -- "$conflicting_result"

candidate_state="$(run_release status test-game --json)"
jq -e --arg sha "$artifact_sha" '
  .state == "CANDIDATE_QUALIFIED" and
  .candidate.reproducible == true and .candidate.artifactSha256 == $sha and
  (.candidate.runtimeEvidence | startswith(".gf/evidence/test-game/runtime-16k/")) and
  (.candidate.runtimeContractSha256 | test("^[0-9a-f]{64}$"))
' <<<"$candidate_state" >/dev/null
git -C "$fixture" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: retain qualified catalogue predecessor'

# Publication evidence may be completed after qualification. A fresh
# independent review must be recordable when one of the old review's exact
# evidence bindings has consequently become stale, without rewinding the
# monotonic release state.
printf '%s\n' 'Post-qualification publishing evidence.' >> \
  "$fixture/$fixture_publishing_evidence_relative"
git -C "$fixture" add "$fixture_publishing_evidence_relative"
git -C "$fixture" commit -qm 'test: complete post-qualification publication evidence'
assert_fails 'qualified candidate lacks an exact independent agent-review receipt' \
  run_release status test-game --json
qualified_review_commit="$(git -C "$fixture" rev-parse HEAD)"
qualified_review_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
qualified_review_source="$(fixture_review_digest test-game)"
qualified_publishing_evidence_sha="$(sha256sum \
  "$fixture/$fixture_publishing_evidence_relative" | awk '{print $1}')"
qualified_replacement_review="$fixture/.gf/qualified-replacement-review.json"
jq --arg commit "$qualified_review_commit" --arg tree "$qualified_review_tree" \
  --arg source "$qualified_review_source" \
  --arg publishingSha "$qualified_publishing_evidence_sha" '
    .binding.source = {gitCommit:$commit,gitTree:$tree,sourceSha256:$source} |
    .evidence[1].sha256 = $publishingSha
  ' "$fixture/$candidate_review_relative" > "$qualified_replacement_review"
qualified_replacement_result="$(run_release review-record test-game \
  --evidence "$qualified_replacement_review")"
qualified_replacement_sha="$(sha256sum "$qualified_replacement_review" | awk '{print $1}')"
jq -e --arg sha "$qualified_replacement_sha" '
  .state == "CANDIDATE_QUALIFIED" and .recorded == true and
  .evidenceSha256 == $sha
' <<<"$qualified_replacement_result" >/dev/null ||
  fail 'qualified candidate review replacement rewound state or lost its binding'
git -C "$fixture" add games/test-game/docs/releases/1.2.3
git -C "$fixture" commit -qm 'test: retain qualified replacement review'
run_release status test-game --json >/dev/null

# Restore the shared fixture's original evidence and review pointer so this
# isolated replacement case cannot alter later closed-test-update scenarios.
printf '%s\n' 'Initial publishing evidence.' > \
  "$fixture/$fixture_publishing_evidence_relative"
jq --arg path "$candidate_review_relative" --arg sha "$candidate_review_sha" '
  .evidence.candidateReview = {path:$path,sha256:$sha}
' "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
git -C "$fixture" add "$fixture_publishing_evidence_relative" \
  games/test-game/docs/releases/1.2.3
git -C "$fixture" commit -qm 'test: restore qualified fixture baseline'
run_release status test-game --json >/dev/null

qualified_update_original="$fixture/.gf/qualified-update-original.pubspec"
cp -- "$fixture/games/test-game/pubspec.yaml" "$qualified_update_original"
printf '\nconst catalogueUpdate = true;\n' >> "$fixture/games/test-game/lib/reviewed-loop.dart"
git -C "$fixture" add games/test-game/lib/reviewed-loop.dart
git -C "$fixture" commit -qm 'test: verified presentation update for catalogue'
assert_fails 'absent from Play' run_release supersede test-game \
  --qualified-update 'accepted catalogue presentation update' \
  --change-class defect-presentation --facets presentation-assets,product-source
GF_RELEASE_TEST_PLAY_UNCONSUMED=1
qualified_update="$(run_release supersede test-game \
  --qualified-update 'accepted catalogue presentation update' \
  --change-class defect-presentation --facets presentation-assets,product-source)"
unset GF_RELEASE_TEST_PLAY_UNCONSUMED
jq -e '.successor.versionName=="1.2.4" and .successor.versionCode==8 and
  .successor.state=="PROTOTYPE_ACCEPTED"' <<<"$qualified_update" >/dev/null ||
  fail 'qualified catalogue update did not allocate a monotonic successor'
run_release status test-game --json >/dev/null
qualified_retry="$(run_release supersede test-game \
  --qualified-update 'accepted catalogue presentation update' \
  --change-class defect-presentation --facets presentation-assets,product-source)"
jq -e '.changed==false and .successor.versionCode==8' <<<"$qualified_retry" >/dev/null ||
  fail 'qualified catalogue retry allocated another version'
rm -f -- "$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
rmdir -- "$fixture/games/test-game/docs/releases/1.2.4"
mv -f -- "$qualified_update_original" "$fixture/games/test-game/pubspec.yaml"
git -C "$fixture" revert --no-edit HEAD >/dev/null
: > "$fixture/.gf/gf-calls.log"
assert_fails 'missing its immutable direct closed release plan' \
  run_release advance test-game --until closed-testing
if grep -Eq '^google play publish test-game internal|^google play promote' \
  "$fixture/.gf/gf-calls.log"; then
  fail 'qualified candidate with no direct closed plan silently invoked an internal-track fallback'
fi
plan_again="$(GF_RELEASE_TEST_INSPECTION_JSON="$inspection" run_release plan test-game \
  --track internal --artifact "$artifact")"
[[ "$(jq -r .planSha256 <<<"$plan_again")" == "$(jq -r .planSha256 <<<"$plan")" ]]
retained_receipt="$(jq -r .artifactReceipt "$plan_file")"
retention_manifest="$(jq -r .retentionManifest "$plan_file")"
retained_unsigned="$(jq -r \
  '.entries[] | select(.role == "unsignedArtifact") | .retainedPath' \
  "$retention_manifest")"
retained_dir="$(dirname "$retained_artifact")"
chmod 0755 "$retained_dir"
mv -f -- "$retained_unsigned" "$fixture/.gf/retained-unsigned.saved"
chmod 0555 "$retained_dir"
assert_fails 'retained build receipt has no exact immutable retention manifest' \
  run_release validate-build-receipt test-game \
    --receipt "$retained_receipt" --artifact "$retained_artifact"
chmod 0755 "$retained_dir"
mv -f -- "$fixture/.gf/retained-unsigned.saved" "$retained_unsigned"
chmod 0555 "$retained_dir"

original_chain_backup="$fixture/.gf/original-release-chain-gc"
mkdir -p "$original_chain_backup"
mv -f -- "$artifact_dir" "$original_chain_backup/artifact-dir"
mv -f -- "$(dirname "$snapshot_manifest")" "$original_chain_backup/snapshot-dir"
mv -f -- "$fixture/.gf/releases/test-game/7/current-snapshot" \
  "$original_chain_backup/current-snapshot"
mv -f -- "$request" "$original_chain_backup/signing-request.json"
mv -f -- "$signing_receipt" "$original_chain_backup/signing-receipt.json"
jq -e '.valid == true' <<<"$(run_release validate-build-receipt test-game \
  --receipt "$retained_receipt" --artifact "$retained_artifact")" >/dev/null
cp "$aab_runtime_evidence/receipt.json" "$aab_runtime_evidence/receipt.json.saved"
jq '.scenarioCompleted = false' "$aab_runtime_evidence/receipt.json.saved" > \
  "$aab_runtime_evidence/receipt.json"
if run_release apply "$plan_file" >/dev/null 2>&1; then
  echo 'apply unexpectedly accepted drifted runtime evidence' >&2
  exit 1
fi
mv -f -- "$aab_runtime_evidence/receipt.json.saved" "$aab_runtime_evidence/receipt.json"
state_file="$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
state_backup="$fixture/.gf/test-release-state.backup"
cp "$state_file" "$state_backup"
jq '.candidate.artifactSha256 = ("0" * 64)' "$state_backup" > "$state_file"
if run_release apply "$plan_file" >/dev/null 2>&1; then
  echo 'apply unexpectedly accepted candidate identity drift in canonical state' >&2
  exit 1
fi
mv -f -- "$state_backup" "$state_file"
# The qualified predecessor was committed before exercising its successor.
git -C "$fixture" diff --exit-code HEAD -- "${state_file#"$fixture"/}" >/dev/null ||
  fail 'restored candidate qualification differs from the committed predecessor'
qualification_head="$(git -C "$fixture" rev-parse HEAD)"
qualification_authorization="$(run_release authorize test-game upload_internal \
  --plan "$plan_file")"
jq -e --arg head "$qualification_head" '
  .authorized == true and .action == "upload_internal" and .gitCommit == $head
' <<<"$qualification_authorization" >/dev/null ||
  fail 'committed candidate qualification progress invalidated upload authority'
printf '\ncommitted candidate source drift\n' >> "$fixture/games/test-game/pubspec.yaml"
git -C "$fixture" add games/test-game/pubspec.yaml
git -C "$fixture" commit -qm 'test: introduce committed candidate source drift'
assert_fails 'current product source differs from the independently reviewed candidate' \
  run_release apply "$plan_file"
git -C "$fixture" revert --no-edit HEAD >/dev/null
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/capability.log"
run_release apply "$plan_file" > "$fixture/.gf/internal-apply-1.json" &
apply_pid_one=$!
run_release apply "$plan_file" > "$fixture/.gf/internal-apply-2.json" &
apply_pid_two=$!
wait "$apply_pid_one"
wait "$apply_pid_two"
jq -e '.status == "complete"' "$fixture/.gf/internal-apply-1.json" >/dev/null
jq -e '.status == "complete"' "$fixture/.gf/internal-apply-2.json" >/dev/null
[[ "$(grep -c '^google play publish test-game internal draft .* --commit ' \
  "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'concurrent release apply performed more or fewer than one Play commit'
if grep -Eq '^google play publish .* --validate-only' "$fixture/.gf/gf-calls.log"; then
  fail 'release apply repeated the AAB upload in a separate validate-only edit'
fi
[[ "$(jq -s '[.[] | select(.action == "upload_internal")] | length' \
  "$fixture/.gf/capability.log")" == 1 ]] ||
  fail 'concurrent upload did not use exactly one journaled apply capability'
internal_result_file="$fixture/.gf/releases/test-game/7/results/internal-$artifact_sha.json"
jq -e '
  .status == "complete" and
  (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' "$internal_result_file" >/dev/null ||
  fail 'completed internal result retained mutation authority'
[[ "$(stat -c %a -- "$internal_result_file")" == 400 ]] ||
  fail 'completed internal result was not sealed read-only'
internal_state="$(run_release status test-game --json)"
jq -e --arg sha "$artifact_sha" --arg source "$source_sha" \
  '
  .state == "INTERNAL_DRAFT_PREPARED" and .candidate.reproducible == true and
  .candidate.artifactSha256 == $sha and .candidate.sourceSha256 == $source and
  .external.appStatus == "draft" and .external.internalTrack.status == "draft" and
  (.external.generatedApks // null) == null
' <<<"$internal_state" >/dev/null

git -C "$fixture" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: retain unpublished Draft state'
assert_fails 'requires --qualified-remediation' \
  run_release supersede test-game
qualified_draft_state_sha="$(sha256sum "$state_file" | awk '{print $1}')"
cp -- "$fixture/games/test-game/pubspec.yaml" \
  "$fixture/.gf/test-game-pubspec-before-qualified-remediation.yaml"
qualified_superseded="$(run_release supersede test-game \
  --qualified-remediation 'required in-app privacy-policy link missing')"
jq -e '
  .changed == true and .classification == "AUTO_PENDING" and
  .previousVersion == {versionName:"1.2.3",versionCode:7} and
  .successor.versionName == "1.2.4" and
  .successor.state == "PROTOTYPE_ACCEPTED"
' <<<"$qualified_superseded" >/dev/null
qualified_successor="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '
  .external.supersededFrom.state == "INTERNAL_DRAFT_PREPARED" and
  .external.supersededFrom.reason ==
    "qualified unpublished Draft invalidated for remediation: required in-app privacy-policy link missing"
' "$qualified_successor" >/dev/null
jq -e '.state == "PROTOTYPE_ACCEPTED" and .versionName == "1.2.4"' \
  <<<"$(run_release status test-game --json)" >/dev/null
[[ "$(sha256sum "$state_file" | awk '{print $1}')" == "$qualified_draft_state_sha" ]] ||
  fail 'qualified Draft remediation changed historical release evidence'
rm -rf -- "$(dirname "$qualified_successor")"
mv -f -- "$fixture/.gf/test-game-pubspec-before-qualified-remediation.yaml" \
  "$fixture/games/test-game/pubspec.yaml"

recorded_console="$(run_release console-record test-game \
  --evidence "$fixture/$console_evidence_relative")"
jq -e '.recorded == true and .commitRequired == true' <<<"$recorded_console" >/dev/null
touch "$fixture/.gf/listing-change"
: > "$fixture/.gf/capability.log"
: > "$fixture/.gf/gf-calls.log"
if GF_RELEASE_TEST_RUNTIME_CONTRACT_SHA="$(printf '%064d' 0 | tr '0' f)" \
  run_release advance test-game --until closed-testing \
  > "$fixture/.gf/draft-resume.out" 2>&1; then
  fail 'draft resume unexpectedly ignored deferred closed-stage listing readiness'
fi
rm -f -- "$fixture/.gf/listing-change"
listing_result="$fixture/.gf/releases/test-game/7/results/listing-$(printf '%064d' 0 | tr '0' c).json"
generated_result="$fixture/.gf/releases/test-game/7/results/internal-$artifact_sha-generated-apks.json"
jq -e '
  .status == "complete" and .operation == "update_play_listing" and
  .recovered == false and (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' "$listing_result" >/dev/null ||
  fail 'Play listing mutation did not leave a sealed capability-free completion journal'
jq -e '
  .status == "complete" and .operation == "verify_play_generated_apks" and
  .plan != null and (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' "$generated_result" >/dev/null ||
  fail 'Draft-publication APK verification did not leave a sealed upload-plan continuation journal'
[[ "$(stat -c %a -- "$listing_result")" == 400 &&
  "$(stat -c %a -- "$generated_result")" == 400 ]] ||
  fail 'listing or Draft continuation journal was not sealed read-only'
jq -s -e '
  any(.[]; .action == "update_play_listing") and
  any(.[]; .action == "verify_play_generated_apks") and
  all(.[]; (.capabilitySha256 | test("^[0-9a-f]{64}$")))
' "$fixture/.gf/capability.log" >/dev/null ||
  fail 'listing and Draft continuation did not use non-leaked journal capabilities'
if grep -Eq '^google play listing sync .* --validate-only' \
  "$fixture/.gf/gf-calls.log"; then
  fail 'release advance repeated listing assets in a separate validate-only edit'
fi
internal_state="$(run_release status test-game --json)"
jq -e --arg sha "$artifact_sha" --arg source "$source_sha" \
  --arg playSha "$play_apk_sha" '
  .state == "INTERNAL_QUALIFIED" and .candidate.reproducible == true and
  .candidate.artifactSha256 == $sha and .candidate.sourceSha256 == $source and
  .external.internalTrack.status == "completed" and
  .external.generatedApks.status == "verified" and
  .external.generatedApks.versionCode == 7 and
  .external.generatedApks.sourceAabSha256 == $sha and
  .external.generatedApks.deliveredApkSha256 == $playSha and
  .external.generatedApks.runtimeStatus == "passed" and
  .external.generatedApks.runtimeBasis ==
    "source-aab-for-play-protected-delivery" and
  .external.generatedApks.automaticProtectionDetected == true and
  .external.generatedApks.runtimeEvidence == .candidate.runtimeEvidence and
  (.external.generatedApks.runtimeScenarioSha256 | test("^[0-9a-f]{64}$"))
' <<<"$internal_state" >/dev/null
if grep -Fq 'runtime-smoke-16k run-apk test-game' "$fixture/.gf/gf-calls.log"; then
  fail 'Play-protected delivery attempted to sideload its protected universal APK'
fi

listing_attempt_two="$fixture/.gf/releases/test-game/7/results/listing-$(printf '%064d' 0 | tr '0' c)-attempt-2.json"
write_interrupted_apply_journal "$listing_attempt_two" test-game 7 '' \
  update_play_listing "$(printf '%064d' 0 | tr '0' c)" \
  submit_evidence_derived_test_declarations "$(printf '%064d' 0 | tr '0' d)"
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/capability.log"
assert_fails 'nextStageReady' run_release advance test-game --until closed-testing
jq -e '
  .status == "complete" and .operation == "update_play_listing" and
  .recovered == true and .commit.recoveredFromLiveListing == true and
  (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' "$listing_attempt_two" >/dev/null ||
  fail 'interrupted listing apply was not recovered from exact live desired state'
[[ "$(stat -c %a -- "$listing_attempt_two")" == 400 ]] ||
  fail 'recovered listing journal was not sealed read-only'
if grep -Eq '^google play listing sync .* --commit ' "$fixture/.gf/gf-calls.log"; then
  fail 'live-recovered listing repeated a durable Play mutation'
fi
[[ ! -s "$fixture/.gf/capability.log" ]] ||
  fail 'live-recovered listing minted an unnecessary mutation capability'
touch "$fixture/.gf/listing-ready"

closed_plan="$(run_release plan test-game --track closed)"
jq -e --arg sha "$artifact_sha" '
  .mode == "promote" and .track == "alpha" and .sourceTrack == "internal" and
  .artifact == null and .artifactSha256 == $sha and
  .testerGroup == "factory-testers@example.com"
' <<<"$closed_plan" >/dev/null
closed_plan_file="$(jq -r .plan <<<"$closed_plan")"
tampered_closed_plan="$(mktemp "$(dirname "$closed_plan_file")/.tampered-closed.XXXXXXXX.json")"
jq '.testerGroup = "other-testers@example.com"' "$closed_plan_file" > "$tampered_closed_plan"
if run_release apply "$tampered_closed_plan" >/dev/null 2>&1; then
  echo 'apply unexpectedly accepted an unapproved closed-test group' >&2
  exit 1
fi
rm -f -- "$tampered_closed_plan"
closed_plan_sha="$(sha256sum "$closed_plan_file" | awk '{print $1}')"
closed_result_file="$fixture/.gf/releases/test-game/7/results/closed-$artifact_sha.json"
write_interrupted_apply_journal "$closed_result_file" test-game 7 "$closed_plan_file" \
  assign_configured_tester_group "$closed_plan_sha" start_closed_test "$closed_plan_sha"
: > "$fixture/.gf/capability.log"
: > "$fixture/.gf/gf-calls.log"
export GF_RELEASE_TEST_PLAY_PARTIAL=bundle-only
closed_result="$(run_release apply "$closed_plan_file")"
unset GF_RELEASE_TEST_PLAY_PARTIAL
jq -e '
  .status == "complete" and
  .testerCommit.recoveredFromLiveTesterGroup == true and
  .testerCommit.alreadySynchronized == true
' <<<"$closed_result" >/dev/null
if grep -Eq '^google play (testers sync|promote) .* --validate-only' \
  "$fixture/.gf/gf-calls.log"; then
  fail 'closed apply repeated a committed change in a separate validate-only edit'
fi
if grep -Eq '^google play testers sync .* --commit ' "$fixture/.gf/gf-calls.log"; then
  fail 'closed apply repeated an already synchronized tester-group mutation'
fi
jq -s -e '
  ([.[] | .action] | sort) == ["start_closed_test"] and
  all(.[]; .capabilitySha256 != ("f" * 64))
' "$fixture/.gf/capability.log" >/dev/null ||
  fail 'partial closed apply did not rotate authority and retry only the missing promotion'
jq -e '
  .status == "complete" and (has("capabilitySha256") | not) and
  (has("allowedActions") | not) and (has("actionBindings") | not)
' "$closed_result_file" >/dev/null ||
  fail 'completed closed result retained mutation authority'
[[ "$(stat -c %a -- "$closed_result_file")" == 400 ]] ||
  fail 'completed closed result was not sealed read-only'
closed_state="$(run_release status test-game --json)"
jq -e '
  .state == "CLOSED_TEST_STARTED" and .humanAssist == [] and
  .external.closedTrack.status == "completed" and
  .external.closedTrack.testerGroup == "factory-testers@example.com" and
  (.externalWait | contains("external waits"))
' <<<"$closed_state" >/dev/null

assert_fails 'requires --closed-test-update' run_release supersede test-game
reconcile_backup="$fixture/.gf/reconcile-state.backup.json"
cp -- "$fixture_state" "$reconcile_backup"
jq '.state="CANDIDATE_QUALIFIED" | .external.appStatus="draft" |
  .external.internalTrack.status="pending" | .external.closedTrack.status="pending" |
  del(.external.generatedApks,.external.consoleReadiness) | .externalWait=null' \
  "$fixture_state" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
reconcile_before="$(sha256sum "$fixture_state" | awk '{print $1}')"
GF_RELEASE_TEST_PLAY_PARTIAL=bundle-only
assert_fails 'delivery readback does not prove' run_release reconcile-delivery test-game
unset GF_RELEASE_TEST_PLAY_PARTIAL
[[ "$(sha256sum "$fixture_state" | awk '{print $1}')" == "$reconcile_before" ]] ||
  fail 'failed delivery reconciliation changed canonical state'
GF_RELEASE_TEST_TESTERS_PARTIAL=1
assert_fails 'delivery readback does not prove' run_release reconcile-delivery test-game
unset GF_RELEASE_TEST_TESTERS_PARTIAL
: > "$fixture/.gf/gf-calls.log"
reconciled="$(run_release reconcile-delivery test-game)"
jq -e '.changed and .state=="CLOSED_TEST_STARTED" and .versionCode==7' \
  <<<"$reconciled" >/dev/null || fail 'qualified delivery was not reconciled'
[[ "$(wc -l < "$fixture/.gf/gf-calls.log")" == 2 ]] ||
  fail 'delivery reconciliation did more than exact Play and tester readback'
if grep -Eq 'publish|promote|sync|build|check' "$fixture/.gf/gf-calls.log"; then
  fail 'delivery reconciliation invoked a mutation or qualification'
fi
reconcile_sha="$(sha256sum "$fixture_state" | awk '{print $1}')"
: > "$fixture/.gf/gf-calls.log"
jq -e '.changed==false' <<<"$(run_release reconcile-delivery test-game)" >/dev/null ||
  fail 'completed reconciliation was not idempotent'
[[ ! -s "$fixture/.gf/gf-calls.log" &&
  "$(sha256sum "$fixture_state" | awk '{print $1}')" == "$reconcile_sha" ]] ||
  fail 'completed reconciliation repeated external reads or changed evidence'
run_release status test-game --json >/dev/null
reconcile_receipt="$fixture/$(jq -r .external.deliveryReadback.path "$fixture_state")"
mv -f -- "$reconcile_backup" "$fixture_state"
rm -f -- "$reconcile_receipt"
git -C "$fixture" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: retain delivered closed-test state'
closed_update_state_backup="$fixture/.gf/closed-update-state.backup.json"
closed_update_pubspec_backup="$fixture/.gf/closed-update-pubspec.backup.yaml"
cp -- "$fixture_state" "$closed_update_state_backup"
cp -- "$fixture/games/test-game/pubspec.yaml" "$closed_update_pubspec_backup"
: > "$fixture/.gf/gf-calls.log"
: > "$fixture/.gf/knowledge-calls.log"
GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST=1
assert_fails 'knowledge must be VALID_CURRENT before release work; found CHANGED' \
  run_release supersede test-game \
    --closed-test-update 'tester reported restart-state regression' \
    --change-class defect-presentation \
    --facets platform-lifecycle-save,product-source
unset GF_RELEASE_TEST_KNOWLEDGE_CHANGE_AFTER_FIRST
[[ ! -e "$fixture/games/test-game/docs/releases/1.2.4" &&
  "$(cmp -s "$fixture_state" "$closed_update_state_backup"; echo $?)" == 0 &&
  "$(cmp -s "$fixture/games/test-game/pubspec.yaml" \
    "$closed_update_pubspec_backup"; echo $?)" == 0 ]] ||
  fail 'knowledge changed during supersession but successor state was mutated'
[[ "$(sed -n '1p' "$fixture/.gf/knowledge-calls.log")" == 'test-game VALID_CURRENT' &&
  "$(sed -n '2p' "$fixture/.gf/knowledge-calls.log")" == 'test-game CHANGED' &&
  ! -s "$fixture/.gf/gf-calls.log" ]] ||
  fail 'release supersede did not stop before Play inspection when knowledge changed'
closed_update="$(run_release supersede test-game \
  --closed-test-update 'tester reported restart-state regression' \
  --change-class defect-presentation \
  --facets platform-lifecycle-save,product-source)"
jq -e '
  .changed == true and .classification == "AUTO_PENDING" and
  .previousVersion == {versionName:"1.2.3",versionCode:7} and
  .successor == {
    versionName:"1.2.4",versionCode:8,state:"PROTOTYPE_ACCEPTED",
    stateFile:"games/test-game/docs/releases/1.2.4/release-state.json"}
' <<<"$closed_update" >/dev/null ||
  fail 'closed-test feedback did not create the expected monotonic successor'
closed_update_successor="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '
  .state == "PROTOTYPE_ACCEPTED" and .automationContract.active == true and
  .candidate == null and .evidence.candidateReview == null and
  .external.supersededFrom.state == "CLOSED_TEST_STARTED" and
  .external.supersededFrom.reason ==
    "closed-test feedback update: tester reported restart-state regression" and
  .external.internalTrack == {name:"internal",status:"pending",versionCode:8} and
  .external.closedTrack == {name:"alpha",status:"pending",versionCode:8}
' "$closed_update_successor" >/dev/null ||
  fail 'closed-test feedback successor did not preserve the exact active contract and reset candidate tracks'
# An identical retry reuses its version before consulting Play again.
mkdir -p "$fixture/games/test-game/docs/evidence/workflow/retry-proof"
printf '{"kind":"verification"}\n' > "$fixture/games/test-game/docs/evidence/workflow/retry-proof/check.json"
: > "$fixture/.gf/gf-calls.log"
retry_update="$(run_release supersede test-game \
  --closed-test-update 'tester reported restart-state regression' \
  --change-class defect-presentation \
  --facets platform-lifecycle-save,product-source)"
jq -e '.changed == false and .successor.versionName == "1.2.4" and
  .successor.versionCode == 8' <<<"$retry_update" >/dev/null ||
  fail 'identical update allocated another version'
[[ ! -s "$fixture/.gf/gf-calls.log" ]] || fail 'identical allocation retry accessed Play'
rm -r "$fixture/games/test-game/docs/evidence/workflow/retry-proof"
rm -rf -- "$(dirname "$closed_update_successor")"
mv -f -- "$closed_update_state_backup" "$fixture_state"
mv -f -- "$closed_update_pubspec_backup" "$fixture/games/test-game/pubspec.yaml"

# Explicit owner authority skips a repeated physical review, while preserving
# the original observed evidence and requiring current delta/candidate proof.
for waiver_timing in initial after-allocation; do
waiver_pubspec="$fixture/.gf/waiver-pubspec.yaml"
cp "$fixture/games/test-game/pubspec.yaml" "$waiver_pubspec"
if [[ "$waiver_timing" == after-allocation ]]; then
  run_release supersede test-game \
    --closed-test-update 'publish the reviewed new design' \
    --change-class defect-presentation --facets presentation-assets,material-experience >/dev/null
fi
waived_update="$(run_release supersede test-game \
  --closed-test-update 'publish the reviewed new design' \
  --change-class defect-presentation --facets presentation-assets,material-experience \
  --device-review-waiver 'Already tested; publish this revision without another physical device review.')"
waived_state="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '.successor.state == "PROTOTYPE_ACCEPTED"' <<<"$waived_update" >/dev/null
jq -e '.automationContract.active == true and .candidate == null and
  .evidence.closedTestUpdateReview == null and
  .external.closedTestUpdate.deviceReviewWaiver.playerExperience == "unknown" and
  .external.closedTestUpdate.deviceReviewWaiver.authorizedByRole == "product_owner"' \
  "$waived_state" >/dev/null
run_release status test-game --json >/dev/null
waived_retry="$(run_release supersede test-game \
  --closed-test-update 'publish the reviewed new design' \
  --change-class defect-presentation --facets presentation-assets,material-experience \
  --device-review-waiver 'Already tested; publish this revision without another physical device review.')"
jq -e '.changed == false and .successor.versionCode == 8' <<<"$waived_retry" >/dev/null
printf 'changed after authorization\n' > "$fixture/games/test-game/lib/waiver-drift.dart"
assert_fails 'closed-test update baseline is malformed' run_release status test-game --json
rm "$fixture/games/test-game/lib/waiver-drift.dart"
rm -r "$(dirname "$waived_state")"
mv "$waiver_pubspec" "$fixture/games/test-game/pubspec.yaml"

done

assert_fails 'requires a reason, --change-class, and --facets' \
  run_release supersede test-game \
  --closed-test-update 'unclassified closed-test observation'
material_pubspec_backup="$fixture/.gf/material-update-pubspec.backup.yaml"
cp -- "$fixture/games/test-game/pubspec.yaml" "$material_pubspec_backup"
material_update="$(run_release supersede test-game \
  --closed-test-update 'minor timing change alters the reviewed control feel' \
  --change-class minor-mechanic \
  --facets controls,material-experience,product-source)"
material_state="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '
  .classification == "AUTO_PENDING" and
  .successor.state == "DESIGN_APPROVED" and
  (.action | contains("new owner GO disposition"))
' <<<"$material_update" >/dev/null ||
  fail 'material-experience update did not route through renewed Android acceptance'
jq -e --argjson oldDesign "$(jq -c .evidence.designDecision "$fixture_state")" '
  .state == "DESIGN_APPROVED" and .automationContract.active == false and
  .evidence.designDecision == $oldDesign and
  .evidence.prototypeReview == null and
  .evidence.prototypeDisposition == null and
  .evidence.candidateReview == null and
  .evidence.closedTestUpdateReview == null and
  .external.closedTestUpdate.changeClass == "minor-mechanic" and
  .external.closedTestUpdate.facets ==
    ["controls","material-experience","product-source"] and
  .external.playAppId == "123456789" and
  .automationContract.testerGroup == "factory-testers@example.com" and
  (.external | has("internalTrack") | not) and
  (.external | has("closedTrack") | not)
' "$material_state" >/dev/null ||
  fail 'material-experience successor did not preserve design/app facts and clear stale acceptance'
jq -e '.state == "DESIGN_APPROVED" and .automationContract.active == false' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'material-experience successor is not canonically valid at DESIGN_APPROVED'
git -C "$fixture" add games/test-game/pubspec.yaml \
  games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: open material-experience successor'
material_commit="$(git -C "$fixture" rev-parse HEAD)"
material_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
material_source="$(fixture_review_digest test-game)"
material_brief_relative='games/test-game/docs/design/brief.md'
material_brief_sha="$(sha256sum "$fixture/$material_brief_relative" | awk '{print $1}')"
material_loop_relative='games/test-game/lib/reviewed-loop.dart'
material_loop_sha="$(sha256sum "$fixture/$material_loop_relative" | awk '{print $1}')"
material_review="$fixture/.gf/material-prototype-review.json"
jq -n --arg commit "$material_commit" --arg tree "$material_tree" \
  --arg source "$material_source" --arg brief "$material_brief_relative" \
  --arg briefSha "$material_brief_sha" --arg loop "$material_loop_relative" \
  --arg loopSha "$material_loop_sha" --arg reviewedOn "$(date -u +%Y-%m-%d)" '
    {"$schema":"../../../../../../../schemas/release-review-receipt.schema.json",
     schemaVersion:1,kind:"prototype-independent-review",game:"test-game",
     versionName:"1.2.4",versionCode:8,reviewedOn:$reviewedOn,
     reviewer:{identity:"fixture-material-reviewer",role:"independent_agent_reviewer",
       independence:"separate reviewer of the renewed material experience"},
     provenance:"native",result:"PASS",
     binding:{brief:{path:$brief,sha256:$briefSha},contractSha256:null,
       source:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},artifact:null},
     checks:["spec","lifecycle","accessibility","placeholders","capabilities","fallbacks"] |
       map({id:.,result:"PASS",detail:(. + " passed for renewed prototype")}),
     evidence:[{path:$brief,sha256:$briefSha},{path:$loop,sha256:$loopSha}]}
  ' > "$material_review"
material_review_result="$(run_release review-record test-game --evidence "$material_review")"
jq -e '.recorded == true and .state == "PROTOTYPE_READY"' \
  <<<"$material_review_result" >/dev/null ||
  fail 'material-experience successor could not enter the renewed disposition state'
jq -e '
  .state == "PROTOTYPE_READY" and .automationContract.active == false and
  .evidence.prototypeReview != null and .evidence.prototypeDisposition == null
' <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'material-experience successor did not await a new Android owner disposition'
rm -rf -- "$(dirname "$material_state")"
mv -f -- "$material_pubspec_backup" "$fixture/games/test-game/pubspec.yaml"
git -C "$fixture" add -A games/test-game
git -C "$fixture" commit -qm 'test: restore delivered baseline after material route'

closed_complete_state_backup="$fixture/.gf/closed-complete-state.backup.json"
closed_complete_pubspec_backup="$fixture/.gf/closed-complete-pubspec.backup.yaml"
cp -- "$fixture_state" "$closed_complete_state_backup"
cp -- "$fixture/games/test-game/pubspec.yaml" "$closed_complete_pubspec_backup"
jq '.state = "CLOSED_TEST_COMPLETE"' "$closed_complete_state_backup" > "$fixture_state.tmp"
mv -f -- "$fixture_state.tmp" "$fixture_state"
git -C "$fixture" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: mark delivered closed-test baseline complete'
jq -e '.state == "CLOSED_TEST_COMPLETE"' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'closed-test complete fixture is not canonically delivered'
complete_successor="$(run_release supersede test-game \
  --closed-test-update 'follow-up defect reported after observation completed' \
  --change-class defect-presentation --facets product-source)"
complete_state="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '.previousVersion == {versionName:"1.2.3",versionCode:7} and
  .successor.state == "PROTOTYPE_ACCEPTED"' <<<"$complete_successor" >/dev/null ||
  fail 'CLOSED_TEST_COMPLETE did not create a bounded successor'
jq -e '.external.supersededFrom.state == "CLOSED_TEST_COMPLETE" and
  .external.closedTestUpdate.changeClass == "defect-presentation"' \
  "$complete_state" >/dev/null ||
  fail 'completed closed-test successor lost its actual predecessor state'
rm -rf -- "$(dirname "$complete_state")"
mv -f -- "$closed_complete_state_backup" "$fixture_state"
mv -f -- "$closed_complete_pubspec_backup" "$fixture/games/test-game/pubspec.yaml"
git -C "$fixture" add games/test-game/pubspec.yaml \
  games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: restore started closed-test baseline'

assert_fails 'requires a nonempty single-line reason' \
  run_release supersede test-game --core-mechanic-change $'replace loop\nwithout approval'
core_change_state_sha="$(sha256sum "$fixture_state" | awk '{print $1}')"
core_change_bootstrap="$(jq -c .external.playBootstrap "$fixture_state")"
core_change_pubspec_backup="$fixture/.gf/core-change-pubspec.backup.yaml"
core_change_manifest_backup="$fixture/.gf/core-change-game.backup.yaml"
cp -- "$fixture/games/test-game/pubspec.yaml" "$core_change_pubspec_backup"
cp -- "$fixture/games/test-game/game.yaml" "$core_change_manifest_backup"
core_pre_supersede_head="$(git -C "$fixture" rev-parse HEAD)"
core_delivered_candidate_commit="$(jq -r .candidate.gitCommit "$fixture_state")"
[[ "$core_pre_supersede_head" != "$core_delivered_candidate_commit" ]] ||
  fail 'core successor fixture did not advance beyond its delivered candidate baseline'
: > "$fixture/.gf/gf-calls.log"
core_change="$(run_release supersede test-game \
  --core-mechanic-change 'replace reflex loop with deliberate route planning')"
jq -e '
  .changed == true and .classification == "HUMAN_DECISION" and
  .previousVersion == {versionName:"1.2.3",versionCode:7} and
  .successor == {
    versionName:"1.2.4",versionCode:8,state:"DESIGN_PENDING",
    stateFile:"games/test-game/docs/releases/1.2.4/release-state.json"} and
  (.action | contains("new exact core-design decision"))
' <<<"$core_change" >/dev/null ||
  fail 'core-mechanic change did not return an exact renewed-decision contract'
core_change_successor="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e --argjson bootstrap "$core_change_bootstrap" \
  --arg candidateCommit "$core_delivered_candidate_commit" '
  .state == "DESIGN_PENDING" and .versionName == "1.2.4" and
  .versionCode == 8 and .automationContract.active == false and
  .currentHumanDecision == null and .humanAssist == [] and
  .externalWait == null and .candidate == null and
  all(.evidence[]; . == null) and
  .automationContract.testerGroup == "factory-testers@example.com" and
  .external.appStatus == "published" and
  .external.playAppId == "123456789" and
  (.external.playDeveloperId | test("^[0-9]{19}$")) and
  .external.playAppSigningStatus == "active" and
  (.external.playAppSigningCertificateSha256 | test("^([0-9A-F]{2}:){31}[0-9A-F]{2}$")) and
  .external.playBootstrap == $bootstrap and
  (.external | has("internalTrack") | not) and
  (.external | has("closedTrack") | not) and
  (.external | has("generatedApks") | not) and
  (.external | has("consoleReadiness") | not) and
  (.external | has("lastVerified") | not) and
  .external.supersededFrom.state == "CLOSED_TEST_STARTED" and
  .external.supersededFrom.versionName == "1.2.3" and
  .external.supersededFrom.versionCode == 7 and
  .external.supersededFrom.sourceCommit == $candidateCommit and
  .external.supersededFrom.reason ==
    "core-mechanic change requires renewed design and prototype approval: replace reflex loop with deliberate route planning"
' "$core_change_successor" >/dev/null ||
  fail 'core-mechanic successor retained stale approval, candidate, or Play-track evidence'
grep -Fxq 'publishing_eligible: false' "$fixture/games/test-game/game.yaml" ||
  fail 'core-mechanic successor remained publishing eligible before renewed approval'
jq -e '.state == "DESIGN_PENDING" and .automationContract.active == false' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'core-mechanic successor does not pass canonical release-state validation'
core_change_doctor="$(run_release doctor test-game --profile closed-test || true)"
jq -e '
  any(.checks[]; .name == "play-app-bootstrap" and
    (.status == "PASS" or .status == "AUTO_PENDING") and
    (.detail | contains("Create App") | not)) and
  any(.checks[]; .name == "tester-group" and .status == "PASS")
' <<<"$core_change_doctor" >/dev/null ||
  fail 'core-mechanic successor requested reusable Play app/bootstrap or tester setup again'
[[ "$(sha256sum "$fixture_state" | awk '{print $1}')" == "$core_change_state_sha" ]] ||
  fail 'core-mechanic supersession changed historical closed-test evidence'
[[ "$(grep -c '^google play status test-game$' "$fixture/.gf/gf-calls.log")" == 1 ]] ||
  fail 'core-mechanic supersession did not use exactly one read-only Play inventory query'
if grep -Eq '^google .* --commit( |$)' "$fixture/.gf/gf-calls.log"; then
  fail 'core-mechanic supersession attempted a Play mutation'
fi

git -C "$fixture" add games/test-game/game.yaml games/test-game/pubspec.yaml \
  games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: retain core-mechanic successor'
workflow_goal_id='core-route-0123456789abcdef'
workflow_goal_dir="$fixture/games/test-game/docs/evidence/workflow/$workflow_goal_id"
mkdir -p "$workflow_goal_dir"
workflow_decision_pending="$fixture/.gf/workflow-core-decision.json"
jq -nS --arg goal "$workflow_goal_id" --arg observedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '
  {schemaVersion:1,kind:"workflow-core-design-decision",ownerRole:"game-owner",
   game:"test-game",goalId:$goal,occurrence:1,requestSha256:("b" * 64),
   outcome:"APPROVE",observation:"Deliberate route planning is approved for the focused core revision.",
   facets:["controls","material-experience","player-promise","rules"],
   successCriteriaSha256:("c" * 64),
   proposal:{noteId:"games-factory:test-game:design-brief",
     pointer:"games/test-game/docs/design/brief.md",bodySha256:("a" * 64)},
   checks:[
     {id:"player-promise",result:"APPROVED"},
     {id:"core-rules",result:"APPROVED"},
     {id:"prototype-scope",result:"APPROVED"},
     {id:"success-pivot-kill-criteria",result:"APPROVED"}],
   observedAt:$observedAt}
' > "$workflow_decision_pending"
workflow_decision_sha="$(sha256sum "$workflow_decision_pending" | awk '{print $1}')"
workflow_decision="$workflow_goal_dir/decision-$workflow_decision_sha.json"
mv -f -- "$workflow_decision_pending" "$workflow_decision"
wrong_workflow_goal_id='core-wrong-fedcba9876543210'
wrong_workflow_goal_dir="$fixture/games/test-game/docs/evidence/workflow/$wrong_workflow_goal_id"
mkdir -p "$wrong_workflow_goal_dir"
wrong_workflow_pending="$fixture/.gf/workflow-core-decision-wrong.json"
jq --arg goal "$wrong_workflow_goal_id" \
  '.goalId = $goal | .proposal.bodySha256 = ("d" * 64)' \
  "$workflow_decision" | jq -S . > "$wrong_workflow_pending"
wrong_workflow_sha="$(sha256sum "$wrong_workflow_pending" | awk '{print $1}')"
wrong_workflow_decision="$wrong_workflow_goal_dir/decision-$wrong_workflow_sha.json"
mv -f -- "$wrong_workflow_pending" "$wrong_workflow_decision"
git -C "$fixture" add games/test-game/docs/evidence/workflow
git -C "$fixture" commit -qm 'test: retain goal-scoped core decision evidence'
core_successor_sha_before_import="$(sha256sum "$core_change_successor" | awk '{print $1}')"
assert_fails 'workflow decision no longer matches the current high-level proposal' \
  run_release decision-import test-game --workflow-evidence "$wrong_workflow_decision"
[[ "$(sha256sum "$core_change_successor" | awk '{print $1}')" == \
  "$core_successor_sha_before_import" ]] ||
  fail 'mismatched workflow decision changed the core successor'
workflow_import="$(run_release decision-import test-game \
  --workflow-evidence "$workflow_decision")"
workflow_import_receipt="$fixture/$(jq -r .evidence <<<"$workflow_import")"
jq -e --arg workflow "${workflow_decision#"$fixture/"}" \
  --arg workflowSha "$workflow_decision_sha" '
    .recorded == true and .outcome == "APPROVE" and .state == "DESIGN_APPROVED" and
    .importedWorkflowDecision == {
      goalId:"core-route-0123456789abcdef",evidence:$workflow,
      evidenceSha256:$workflowSha}
  ' <<<"$workflow_import" >/dev/null ||
  fail 'goal-scoped workflow decision was not imported into the core successor'
jq -e --arg workflow "${workflow_decision#"$fixture/"}" \
  --arg workflowSha "$workflow_decision_sha" '
    .kind == "core-design-decision" and .provenance == "native" and
    .recordedVersion == "1.2.4" and .outcome == "APPROVE" and
    any(.evidence[]; .path == $workflow and .sha256 == $workflowSha) and
    ([.checks[].id] | sort) ==
      ["core_mechanic","originality_assets","prototype_scope","success_pivot_kill"]
  ' "$workflow_import_receipt" >/dev/null ||
  fail 'workflow import did not derive the normal successor-bound decision receipt'
jq -e '.state == "DESIGN_APPROVED" and .automationContract.active == false and
  .evidence.designDecision != null' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'imported core decision did not leave a canonically valid DESIGN_APPROVED successor'
grep -Fxq 'publishing_eligible: true' "$fixture/games/test-game/game.yaml" ||
  fail 'imported core approval did not restore publishing eligibility'
rm -rf -- "$(dirname "$core_change_successor")"
rm -rf -- "$workflow_goal_dir" "$wrong_workflow_goal_dir"
mv -f -- "$core_change_pubspec_backup" "$fixture/games/test-game/pubspec.yaml"
mv -f -- "$core_change_manifest_backup" "$fixture/games/test-game/game.yaml"
git -C "$fixture" add -A games/test-game
git -C "$fixture" commit -qm 'test: restore delivered baseline after core route'

closed_started_state_backup="$fixture/.gf/closed-test-started-state.json"
cp -- "$fixture_state" "$closed_started_state_backup"
closed_started_state_sha="$(sha256sum "$closed_started_state_backup" | awk '{print $1}')"
assert_closed_started_state_rejected() {
  local label="$1" mutation="$2" output status restored_sha
  jq "$mutation" "$closed_started_state_backup" > "$fixture_state.tmp"
  mv -f -- "$fixture_state.tmp" "$fixture_state"
  : > "$fixture/.gf/gf-calls.log"
  set +e
  output="$(run_release status test-game --json 2>&1)"
  status=$?
  set -e
  cp -- "$closed_started_state_backup" "$fixture_state"
  restored_sha="$(sha256sum "$fixture_state" | awk '{print $1}')"
  [[ "$restored_sha" == "$closed_started_state_sha" ]] ||
    fail "$label did not restore the valid CLOSED_TEST_STARTED fixture"
  ((status != 0)) || fail "$label unexpectedly passed release-state validation"
  [[ ! -s "$fixture/.gf/gf-calls.log" ]] ||
    fail "$label reached Google or another delegated command"
  [[ -n "$output" ]] || fail "$label failed without a diagnostic"
}

assert_closed_started_state_rejected 'null candidate' '.candidate = null'
assert_closed_started_state_rejected 'nonreproducible candidate' \
  '.candidate.reproducible = false'
assert_closed_started_state_rejected 'candidate missing runtime evidence field' \
  'del(.candidate.runtimeScenarioSha256)'
assert_closed_started_state_rejected 'contract missing tester group despite configured global fallback' \
  '.automationContract.testerGroup = null'
assert_closed_started_state_rejected 'internal track name drift' \
  '.external.internalTrack.name = "beta"'
assert_closed_started_state_rejected 'internal track status drift' \
  '.external.internalTrack.status = "draft"'
assert_closed_started_state_rejected 'internal track version drift' \
  '.external.internalTrack.versionCode += 1'
assert_closed_started_state_rejected 'closed track name drift' \
  '.external.closedTrack.name = "beta"'
assert_closed_started_state_rejected 'closed track status drift' \
  '.external.closedTrack.status = "draft"'
assert_closed_started_state_rejected 'closed track version drift' \
  '.external.closedTrack.versionCode += 1'
assert_closed_started_state_rejected 'closed track tester-group drift' \
  '.external.closedTrack.testerGroup = "other-testers@example.com"'
assert_closed_started_state_rejected 'Play-generated APK status drift' \
  '.external.generatedApks.status = "pending"'
assert_closed_started_state_rejected 'Play-generated APK runtime-status drift' \
  '.external.generatedApks.runtimeStatus = "failed"'
assert_closed_started_state_rejected 'Play-generated APK version drift' \
  '.external.generatedApks.versionCode += 1'
assert_closed_started_state_rejected 'Play-generated APK source-AAB drift' \
  '.external.generatedApks.sourceAabSha256 = ("0" * 64)'
assert_closed_started_state_rejected 'Console readiness status drift' \
  '.external.consoleReadiness.status = "pending"'
assert_closed_started_state_rejected 'Console readiness evidence-hash drift' \
  '.external.consoleReadiness.evidenceSha256 = ("0" * 64)'
assert_closed_started_state_rejected 'missing external wait' '.externalWait = null'

idempotent_result="$(run_release apply "$closed_plan_file")"
jq -e '.status == "complete"' <<<"$idempotent_result" >/dev/null
cp "$aab_runtime_evidence/receipt.json" "$aab_runtime_evidence/receipt.json.saved"
jq '.scenarioCompleted = false' "$aab_runtime_evidence/receipt.json.saved" > \
  "$aab_runtime_evidence/receipt.json"
if run_release apply "$plan_file" >/dev/null 2>&1; then
  echo 'completed-result replay unexpectedly accepted stale runtime evidence' >&2
  exit 1
fi
mv -f -- "$aab_runtime_evidence/receipt.json.saved" "$aab_runtime_evidence/receipt.json"
idempotent_internal_result="$(run_release apply "$plan_file")"
jq -e '.status == "complete"' <<<"$idempotent_internal_result" >/dev/null
jq -e '.state == "CLOSED_TEST_STARTED"' \
  <<<"$(run_release status test-game --json)" >/dev/null

doctor="$(GF_RELEASE_TEST_LISTING_STDERR=1 \
  run_release_with_external_doctor doctor test-game --profile closed-test)"
jq -e '.ready == true and .technicalReady == true and
  .assistanceRequired == false and .automationPending == false and
  any(.checks[]; .name == "play-listing-sync" and .status == "PASS") and
  any(.checks[]; .name == "tester-group-live" and .status == "PASS")' \
  <<<"$doctor" >/dev/null

# A bounded successor may edit a file that the accepted prototype receipt bound
# byte-for-byte. The predecessor acceptance remains immutable; a typed delta
# review binds every changed product file before the full candidate review.
delivered_candidate_commit="$(jq -r .candidate.gitCommit "$fixture_state")"
delivered_candidate_source="$(jq -r .candidate.sourceSha256 "$fixture_state")"
delivered_candidate_tree="$(git -C "$fixture" rev-parse "$delivered_candidate_commit^{tree}")"
bounded_knowledge_body='eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee'
bounded_brief="$fixture/games/test-game/docs/design/brief.md"
sed \
  -e "s/^gf_source_content_sha256: .*/gf_source_content_sha256: $bounded_knowledge_body/" \
  -e "s/^gf_sync_base_sha256: .*/gf_sync_base_sha256: $bounded_knowledge_body/" \
  "$bounded_brief" > "$bounded_brief.tmp"
mv -f -- "$bounded_brief.tmp" "$bounded_brief"
GF_RELEASE_TEST_KNOWLEDGE_BODY_SHA="$bounded_knowledge_body"
printf '%s\n' 'const restartRegressionFixed = true;' >> \
  "$fixture/games/test-game/lib/reviewed-loop.dart"
git -C "$fixture" add games/test-game/docs/design/brief.md \
  games/test-game/lib/reviewed-loop.dart
git -C "$fixture" commit -qm 'fix: preserve restart state before release allocation'
bounded_product_revision_commit="$(git -C "$fixture" rev-parse HEAD)"
[[ "$bounded_product_revision_commit" != "$delivered_candidate_commit" ]] ||
  fail 'bounded product revision did not advance beyond the delivered candidate'
: > "$fixture/.gf/gf-calls.log"
bounded_update="$(run_release supersede test-game \
  --closed-test-update 'tester reported restart-state regression' \
  --change-class defect-presentation \
  --facets platform-lifecycle-save,product-source)"
bounded_state="$fixture/games/test-game/docs/releases/1.2.4/release-state.json"
jq -e '
  .classification == "AUTO_PENDING" and
  .successor.state == "PROTOTYPE_ACCEPTED"
' <<<"$bounded_update" >/dev/null ||
  fail 'bounded update did not create the expected accepted successor'
jq -e --arg candidateCommit "$delivered_candidate_commit" \
  --arg candidateTree "$delivered_candidate_tree" \
  --arg candidateSource "$delivered_candidate_source" \
  --arg revisionCommit "$bounded_product_revision_commit" '
  .evidence.closedTestUpdateReview == null and
  .external.closedTestUpdate.schemaVersion == 1 and
  .external.closedTestUpdate.changeClass == "defect-presentation" and
  .external.closedTestUpdate.facets ==
    ["platform-lifecycle-save","product-source"] and
  .external.closedTestUpdate.baseline.state == null and
  (.external.closedTestUpdate.baseline.stateSha256 | test("^[0-9a-f]{64}$")) and
  .external.supersededFrom.sourceCommit == $candidateCommit and
  .external.closedTestUpdate.baseline.gitCommit == $candidateCommit and
  .external.closedTestUpdate.baseline.gitTree == $candidateTree and
  .external.closedTestUpdate.baseline.sourceSha256 == $candidateSource and
  .external.closedTestUpdate.baseline.gitCommit != $revisionCommit and
  .external.closedTestUpdate.baseline.productEvidence ==
    (.evidence | {designDecision,prototypeReview,prototypeDisposition})
' "$bounded_state" >/dev/null ||
  fail 'bounded update lacks its exact predecessor/product-evidence baseline'
jq -e '.state == "PROTOTYPE_ACCEPTED"' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'fresh bounded successor is not canonically resumable'
git -C "$fixture" add games/test-game/pubspec.yaml \
  games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: open bounded closed-test successor'

bounded_verification_relative='games/test-game/docs/releases/1.2.4/targeted-verification.txt'
printf '%s\n' \
  'Restart-state regression test, lifecycle probe, and unchanged-loop comparison passed.' \
  > "$fixture/$bounded_verification_relative"
git -C "$fixture" add "$bounded_verification_relative"
git -C "$fixture" commit -qm 'test: retain bounded update verification'
bounded_review_commit="$(git -C "$fixture" rev-parse HEAD)"
bounded_review_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
bounded_review_source="$(fixture_review_digest test-game)"
bounded_baseline_commit="$(jq -r \
  .external.closedTestUpdate.baseline.gitCommit "$bounded_state")"
bounded_baseline_sha="$(jq -cS .external.closedTestUpdate.baseline "$bounded_state" |
  sha256sum | awk '{print $1}')"
bounded_contract_sha="$(jq -Sc .automationContract "$bounded_state" |
  sha256sum | awk '{print $1}')"
bounded_old_pubspec_sha="$(git -C "$fixture" show \
  "$bounded_baseline_commit:games/test-game/pubspec.yaml" | sha256sum | awk '{print $1}')"
bounded_new_pubspec_sha="$(sha256sum "$fixture/games/test-game/pubspec.yaml" |
  awk '{print $1}')"
bounded_old_loop_sha="$(git -C "$fixture" show \
  "$bounded_baseline_commit:games/test-game/lib/reviewed-loop.dart" |
  sha256sum | awk '{print $1}')"
bounded_new_loop_sha="$(sha256sum \
  "$fixture/games/test-game/lib/reviewed-loop.dart" | awk '{print $1}')"
bounded_old_brief_sha="$(git -C "$fixture" show \
  "$bounded_baseline_commit:games/test-game/docs/design/brief.md" |
  sha256sum | awk '{print $1}')"
bounded_new_brief_sha="$(sha256sum "$bounded_brief" | awk '{print $1}')"
bounded_verification_sha="$(sha256sum "$fixture/$bounded_verification_relative" |
  awk '{print $1}')"
bounded_review="$fixture/.gf/closed-test-update-review.json"
jq -n --arg baseline "$bounded_baseline_sha" \
  --arg contract "$bounded_contract_sha" --arg commit "$bounded_review_commit" \
  --arg tree "$bounded_review_tree" --arg source "$bounded_review_source" \
  --arg oldPubspec "$bounded_old_pubspec_sha" --arg newPubspec "$bounded_new_pubspec_sha" \
  --arg oldLoop "$bounded_old_loop_sha" --arg newLoop "$bounded_new_loop_sha" \
  --arg oldBrief "$bounded_old_brief_sha" --arg newBrief "$bounded_new_brief_sha" \
  --arg verification "$bounded_verification_relative" \
  --arg verificationSha "$bounded_verification_sha" \
  --arg reviewedOn "$(date -u +%Y-%m-%d)" '
    {"$schema":"../../../../../../../schemas/closed-test-update-review.schema.json",
     schemaVersion:1,kind:"closed-test-update-review",game:"test-game",
     versionName:"1.2.4",versionCode:8,changeClass:"defect-presentation",
     facets:["platform-lifecycle-save","product-source"],
     reason:"tester reported restart-state regression",reviewedOn:$reviewedOn,
     reviewer:{identity:"fixture-delta-agent",role:"independent_agent_reviewer",
       independence:"separate fixture reviewer of the bounded implementation delta"},
     provenance:"native",result:"PASS",
     binding:{baselineSha256:$baseline,contractSha256:$contract,
       currentSource:{gitCommit:$commit,gitTree:$tree,sourceSha256:$source},
       changedFiles:[
         {path:"games/test-game/docs/design/brief.md",
          beforeSha256:$oldBrief,afterSha256:$newBrief},
         {path:"games/test-game/lib/reviewed-loop.dart",
          beforeSha256:$oldLoop,afterSha256:$newLoop},
         {path:"games/test-game/pubspec.yaml",
          beforeSha256:$oldPubspec,afterSha256:$newPubspec}]},
     checks:["scope_preserves_core_promise","targeted_regression","lifecycle",
       "accessibility","capabilities","fallbacks"] |
       map({id:.,result:"PASS",detail:(. + " passed for the bounded restart fix")}),
     evidence:[{path:$verification,sha256:$verificationSha}]}
  ' > "$bounded_review"
bounded_review_missing_file="$fixture/.gf/closed-test-update-review-missing-file.json"
jq '.binding.changedFiles |= map(select(.path != "games/test-game/pubspec.yaml"))' \
  "$bounded_review" > "$bounded_review_missing_file"
assert_fails 'does not bind the exact predecessor, changed files' \
  run_release review-record test-game --evidence "$bounded_review_missing_file"
bounded_review_result="$(run_release review-record test-game --evidence "$bounded_review")"
jq -e '
  .recorded == true and .kind == "closed-test-update-review" and
  .state == "PROTOTYPE_ACCEPTED"
' <<<"$bounded_review_result" >/dev/null ||
  fail 'targeted closed-test update review was not retained'
jq -e '.state == "PROTOTYPE_ACCEPTED" and
  .evidence.closedTestUpdateReview != null' \
  <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'bounded successor did not become canonically valid after its targeted review'
git -C "$fixture" add games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: retain targeted closed-test update review'

# A current independent replacement must be accepted even when its old pointer
# has become stale after recording workflow paperwork.
replacement_note='games/test-game/docs/evidence/workflow/rebound-verification.json'
mkdir -p "$(dirname "$fixture/$replacement_note")"
printf '%s\n' '{"kind":"retained-verification"}' > "$fixture/$replacement_note"
git -C "$fixture" add "$replacement_note"
git -C "$fixture" commit -qm 'test: retain workflow verification after delta review'
assert_fails 'closed-test update review is malformed' run_release status test-game --json
replacement_review="$fixture/.gf/replacement-delta-review.json"
jq --arg commit "$(git -C "$fixture" rev-parse HEAD)" \
  --arg tree "$(git -C "$fixture" rev-parse 'HEAD^{tree}')" \
  --arg source "$(fixture_review_digest test-game)" --arg note "$replacement_note" \
  --arg sha "$(sha256sum "$fixture/$replacement_note" | awk '{print $1}')" '
  .binding.currentSource={gitCommit:$commit,gitTree:$tree,sourceSha256:$source} |
  .binding.changedFiles += [{path:$note,beforeSha256:null,afterSha256:$sha}]
' "$bounded_review" > "$replacement_review"
assert_fails 'does not bind the exact predecessor, changed files' \
  run_release review-record test-game --evidence "$bounded_review_missing_file"
run_release review-record test-game --evidence "$replacement_review" >/dev/null
run_release status test-game --json >/dev/null
git -C "$fixture" add games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: retain independently rebound delta review'

bounded_candidate_commit="$(git -C "$fixture" rev-parse HEAD)"
bounded_candidate_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
bounded_candidate_source="$(fixture_review_digest test-game)"
predecessor_candidate="$fixture/$(jq -r .evidence.candidateReview.path "$fixture_state")"
bounded_candidate_review="$fixture/.gf/bounded-candidate-review.json"
jq --arg commit "$bounded_candidate_commit" --arg tree "$bounded_candidate_tree" \
  --arg source "$bounded_candidate_source" --arg contract "$bounded_contract_sha" \
  --arg reviewedOn "$(date -u +%Y-%m-%d)" '
    .versionName = "1.2.4" | .versionCode = 8 | .reviewedOn = $reviewedOn |
    .binding.contractSha256 = $contract |
    .binding.source = {gitCommit:$commit,gitTree:$tree,sourceSha256:$source} |
    .binding.artifact = null
  ' "$predecessor_candidate" > "$bounded_candidate_review"
bounded_candidate_result="$(run_release review-record test-game \
  --evidence "$bounded_candidate_review")"
jq -e '.recorded == true and .state == "MVP_FROZEN"' \
  <<<"$bounded_candidate_result" >/dev/null ||
  fail 'bounded update did not reach candidate-ready MVP_FROZEN'
jq -e --argjson bootstrap "$core_change_bootstrap" '
  .state == "MVP_FROZEN" and .evidence.closedTestUpdateReview != null and
  .evidence.candidateReview != null and
  .automationContract.testerGroup == "factory-testers@example.com" and
  .external.playBootstrap == $bootstrap and
  .external.playAppSigningStatus == "active" and
  (.external | has("consoleReadiness") | not)
' <<<"$(run_release status test-game --json)" >/dev/null ||
  fail 'candidate-ready update failed to reuse unrelated app/signer/tester evidence'
if grep -Eq '^google .* --commit( |$)' "$fixture/.gf/gf-calls.log"; then
  fail 'bounded update review performed an external Play mutation'
fi
git -C "$fixture" add games/test-game/docs/releases/1.2.4
git -C "$fixture" commit -qm 'test: retain bounded successor candidate handoff'

printf 'dirty\n' >> "$fixture/games/test-game/pubspec.yaml"
if run_release snapshot test-game >/dev/null 2>&1; then
  echo 'snapshot unexpectedly accepted dirty source' >&2
  exit 1
fi
if GF_RELEASE_TEST_INSPECTION_JSON="$inspection" run_release plan test-game \
    --track internal --artifact "$artifact" >/dev/null 2>&1; then
  echo 'plan unexpectedly accepted dirty source' >&2
  exit 1
fi

jq '.automationContract.productProfile.appName = "Drifted Game"' \
  "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" > \
  "$fixture/games/test-game/docs/releases/1.2.3/release-state.json.tmp"
mv -f -- "$fixture/games/test-game/docs/releases/1.2.3/release-state.json.tmp" \
  "$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
if run_release authorize test-game start_closed_test >/dev/null 2>&1; then
  echo 'authorization unexpectedly accepted product-contract drift' >&2
  exit 1
fi

echo 'gf-release tests passed'
