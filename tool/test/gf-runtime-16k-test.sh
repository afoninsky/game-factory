#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-runtime-16k-test.XXXXXXXX)"
fixture="$test_root/repo"
test_sentinel="$test_root/.gf-release-tools-test-sentinel"
trap 'rm -rf -- "$test_root"' EXIT

install -m 0600 /dev/null "$test_sentinel"
printf '%s\n' 'games-factory-release-tools-test:v1' > "$test_sentinel"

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

mkdir -p "$fixture/config" "$fixture/tool" "$fixture/tools/k8s" \
  "$fixture/games/test-game/docs/releases/1.2.3"
cp "$repo_root/config/runtime-16k.json" "$fixture/config/"
cp "$repo_root/config/runtime-16k-scenarios.json" "$fixture/config/"
cp "$repo_root/config/release-automation.json" "$fixture/config/"
cp "$repo_root/config/android-release-policy.json" "$fixture/config/"
cp "$repo_root/tool/gf-runtime-16k" "$fixture/tool/"
cp "$repo_root/tool/gf-release" "$fixture/tool/"
cp "$repo_root/tool/gf-review-digest.py" "$fixture/tool/"
cp "$repo_root/tool/gf-content-rating" "$fixture/tool/"
cp -a "$repo_root/tools/k8s/runtime-16k" "$fixture/tools/k8s/"
chmod 0755 "$fixture/tool/gf-runtime-16k" "$fixture/tool/gf-release" \
  "$fixture/tool/gf-content-rating"
for fake_tool in gf gf-k8s; do
  printf '%s\n' '#!/usr/bin/env bash' 'exit 2' > "$fixture/tool/$fake_tool"
  chmod 0755 "$fixture/tool/$fake_tool"
done
scenario_test_version="${GF_TEST_RUNTIME_SCENARIO_VERSION:-1}"
jq --argjson scenarioVersion "$scenario_test_version" '.scenarios = {
  "test-game": {
    version: $scenarioVersion,
    coverage: "launch-play-result-replay",
    steps: [
      {id: "launch-ready", phase: "launch", action: "assert-semantic",
       value: "Test game ready", timeoutSeconds: 10},
      {id: "start-play", phase: "play", action: "tap-semantic",
       value: "Start game", waitFor: "Playing", timeoutSeconds: 10},
      {id: "finish-play", phase: "result", action: "tap-normalized",
       xPermille: 500, yPermille: 500, waitFor: "Result ready", timeoutSeconds: 10},
      {id: "replay", phase: "replay", action: "tap-semantic",
       value: "Replay game", waitFor: "Playing again", timeoutSeconds: 10}
    ]
  }
}' "$fixture/config/runtime-16k-scenarios.json" \
  > "$test_root/scenarios.json"
mv -f -- "$test_root/scenarios.json" "$fixture/config/runtime-16k-scenarios.json"

cat > "$fixture/games/test-game/game.yaml" <<'YAML'
id: test-game
publishing_eligible: true
android_application_id: com.example.testgame
play_app_name: Test Game
play_support_email: play@example.com
capability_profile: local_only_no_sdk
android_upload_certificate_sha256: AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA
android_app_signing_classical_certificate_sha256: AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA
play_console_app_id: "12345"
debug_smoke_semantics: Test game ready
YAML
printf 'name: test_game\nversion: 1.2.3+7\n' \
  > "$fixture/games/test-game/pubspec.yaml"
jq -n '
  {schemaVersion:2,game:"test-game",versionName:"1.2.3",versionCode:7,
   automationContract:{package:"com.example.testgame",capabilityProfile:"local_only_no_sdk"}}
' > "$fixture/games/test-game/docs/releases/1.2.3/release-state.json"

git -C "$fixture" init -q
git -C "$fixture" config user.email test@example.com
git -C "$fixture" config user.name Test
git -C "$fixture" add config tool tools games
git -C "$fixture" commit -qm 'test: runtime fixture'

source_sha="$(printf 'a%.0s' {1..64})"
artifact_dir="$fixture/.gf/artifacts/test-game/$source_sha/android-bundle"
artifact="$artifact_dir/app-release.aab"
mkdir -p "$artifact_dir"
printf 'signed AAB fixture\n' > "$artifact"
artifact_sha="$(sha256sum "$artifact" | awk '{print $1}')"
artifact_relative="${artifact#"$fixture/"}"
printf '%s  %s\n' "$artifact_sha" "$artifact_relative" > "$artifact.sha256"
certificate='AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA'
git_commit="$(git -C "$fixture" rev-parse HEAD)"
git_tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
state_file="$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
contract_sha="$(jq -Sc .automationContract "$state_file" | sha256sum | awk '{print $1}')"
policy_sha="$(sha256sum "$fixture/config/android-release-policy.json" | awk '{print $1}')"
built_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
snapshot_root="$fixture/.gf/releases/test-game/7/snapshots/$git_commit"
mkdir -p "$snapshot_root"
source_archive="$snapshot_root/source.tar"
printf 'immutable source archive fixture\n' > "$source_archive"
source_archive_sha="$(sha256sum "$source_archive" | awk '{print $1}')"
snapshot="$snapshot_root/manifest.json"
jq -n --arg commit "$git_commit" --arg tree "$git_tree" --arg source "$source_sha" \
  --arg contract "$contract_sha" --arg archive "$source_archive" \
  --arg archiveSha "$source_archive_sha" '
    {schemaVersion:1,game:"test-game",versionCode:7,gitCommit:$commit,gitTree:$tree,
     clean:true,contractSha256:$contract,buildSourceSha256:$source,
     sourceArchive:$archive,sourceArchiveSha256:$archiveSha}
  ' > "$snapshot"
snapshot_sha="$(sha256sum "$snapshot" | awk '{print $1}')"

unsigned="$artifact_dir/app-release-unsigned.aab"
printf 'unsigned AAB fixture\n' > "$unsigned"
unsigned_sha="$(sha256sum "$unsigned" | awk '{print $1}')"
unsigned_relative="${unsigned#"$fixture/"}"
printf '%s  %s\n' "$unsigned_sha" "$unsigned_relative" > "$unsigned.sha256"
unsigned_sidecar_sha="$(sha256sum "$unsigned.sha256" | awk '{print $1}')"

signing_root="$fixture/.gf/releases/test-game/7"
mkdir -p "$signing_root/signing-requests" "$signing_root/signing-receipts"
request_tmp="$signing_root/signing-request.pending.json"
jq -n --arg state "$state_file" --arg snapshot "$snapshot" --arg snapshotSha "$snapshot_sha" \
  --arg commit "$git_commit" --arg tree "$git_tree" --arg source "$source_sha" \
  --arg contract "$contract_sha" --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecar "$unsigned.sha256" --arg sidecarSha "$unsigned_sidecar_sha" \
  --arg artifact "$artifact" '
    {"$schema":"../../../../../schemas/android-signing-request.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-request",game:"test-game",
     package:"com.example.testgame",versionName:"1.2.3",versionCode:7,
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
  --arg artifact "$artifact" --arg artifactSha "$artifact_sha" --arg at "$built_at" '
    {"$schema":"../../../../../schemas/android-signer-transfer.schema.json",
     schemaVersion:1,kind:"games-factory-isolated-signer-transfer",
     signingRequest:$request,signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     signedArtifact:$artifact,signedArtifactSha256:$artifactSha,
     namespace:"games-factory-release",job:"games-factory-signer",container:"signer",
     pod:"games-factory-signer-fixture",transferredAt:$at}
  ' > "$transfer"
transfer_sha="$(sha256sum "$transfer" | awk '{print $1}')"

signing_receipt_tmp="$signing_root/signing-receipt.pending.json"
jq -n --arg snapshot "$snapshot" --arg snapshotSha "$snapshot_sha" \
  --arg commit "$git_commit" --arg tree "$git_tree" --arg source "$source_sha" \
  --arg contract "$contract_sha" --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecarSha "$unsigned_sidecar_sha" --arg transfer "$transfer" \
  --arg transferSha "$transfer_sha" --arg artifact "$artifact" \
  --arg artifactSha "$artifact_sha" --arg certificate "$certificate" --arg at "$built_at" '
    {"$schema":"../../../../../schemas/android-signing-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-result",game:"test-game",
     package:"com.example.testgame",versionName:"1.2.3",versionCode:7,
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

jq -n --arg artifact "$artifact" --arg sha "$artifact_sha" --arg cert "$certificate" \
  --arg source "$source_sha" --arg commit "$git_commit" --arg tree "$git_tree" \
  --arg snapshot "$snapshot" --arg snapshotSha "$snapshot_sha" --arg contract "$contract_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecarSha "$unsigned_sidecar_sha" --arg request "$request" \
  --arg requestSha "$request_sha" --arg signingReceipt "$signing_receipt" \
  --arg signingReceiptSha "$signing_receipt_sha" --arg transfer "$transfer" \
  --arg transferSha "$transfer_sha" --arg policySha "$policy_sha" --arg builtAt "$built_at" '
    {"$schema":"../../../../../schemas/android-release-build-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-inspected-android-release-build",
     game:"test-game",sourceSha256:$source,gitCommit:$commit,gitTree:$tree,
     artifact:$artifact,artifactSha256:$sha,snapshotManifest:$snapshot,
     snapshotManifestSha256:$snapshotSha,contractSha256:$contract,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     unsignedChecksumSidecarSha256:$sidecarSha,signingRequest:$request,
     signingRequestSha256:$requestSha,signingReceipt:$signingReceipt,
     signingReceiptSha256:$signingReceiptSha,signerTransfer:$transfer,
     signerTransferSha256:$transferSha,package:"com.example.testgame",
     versionName:"1.2.3",versionCode:7,uploadCertificateSha256:$cert,
     targetSdk:36,abis:["arm64-v8a","x86_64"],
     releasePolicy:{schemaVersion:1,reviewedOn:"2026-09-01",sha256:$policySha,
       minimumTargetSdk:36},capabilityProfile:"local_only_no_sdk",
     capabilityInventorySha256:("c" * 64),releasePermissions:[],
     pageAlignment:"PAGE_ALIGNMENT_16K",elfLoadAlignment16K:true,debuggable:false,
     builtAt:$builtAt}
  ' > "$artifact.receipt.json"
inspection="$test_root/inspection.json"
jq -n --arg sha "$artifact_sha" --arg cert "$certificate" --arg policySha "$policy_sha" '
  {artifact: "fixture", sha256: $sha, package: "com.example.testgame",
   versionName: "1.2.3", versionCode: 7, compileSdk: 36, minSdk: 24,
   targetSdk: 36, abis: ["arm64-v8a", "x86_64"],
   releasePolicy:{schemaVersion:1,reviewedOn:"2026-09-01",sha256:$policySha,
     minimumTargetSdk:36},capabilityProfile:"local_only_no_sdk",
   capabilityInventory:{sha256:("c" * 64)},releasePermissions:[],
   pageAlignment: "PAGE_ALIGNMENT_16K", elfLoadAlignment16K: true,
   uploadCertificateSha256: $cert, uploadCertificateOwner: "CN=Test",
   debuggable: false}
' > "$inspection"

play_apk_dir="$fixture/.gf/play/test-game/7/internal"
play_apk="$play_apk_dir/universal.apk"
mkdir -p "$play_apk_dir"
printf 'Play-generated APK fixture\n' > "$play_apk"
play_apk_sha="$(sha256sum "$play_apk" | awk '{print $1}')"
play_apk_relative="${play_apk#"$fixture/"}"
printf '%s  %s\n' "$play_apk_sha" "$play_apk_relative" > "$play_apk.sha256"
jq -n --arg artifact "$play_apk" --arg sha "$play_apk_sha" \
  --arg cert "$certificate" --arg sourceAab "$artifact_sha" '
  {schemaVersion: 1, game: "test-game", artifact: $artifact,
   artifactSha256: $sha, package: "com.example.testgame",
   versionName: "1.2.3", versionCode: 7,
   appSigningCertificateSha256: $cert, sourceAabSha256: $sourceAab,
   playAppId: "12345", track: "internal",
   downloadedAt: "2026-09-01T00:00:00Z"}
' > "$play_apk.receipt.json"
apk_inspection="$test_root/apk-inspection.json"
jq -n --arg sha "$play_apk_sha" --arg cert "$certificate" '
  {sha256: $sha, package: "com.example.testgame", versionName: "1.2.3",
   versionCode: 7, appSigningCertificateSha256: $cert,
   modernSignatureVerified: true, zipalignPage16: true,
   x86_64NativePayload: true}
' > "$apk_inspection"

assert_fails 'test-only runtime overrides require GF_RELEASE_TOOLS_TEST_SENTINEL' \
  env -u GF_RELEASE_TOOLS_TEST_SENTINEL \
  GF_RUNTIME_16K_REPO_ROOT="$fixture" \
  "$fixture/tool/gf-runtime-16k" contract-sha
assert_fails 'unknown runtime test override' \
  env GF_RUNTIME_16K_UNRECOGNIZED=true \
  "$fixture/tool/gf-runtime-16k" contract-sha
assert_fails 'must stay inside the isolated runtime test root' \
  env GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
  GF_RUNTIME_16K_GF_TOOL=/bin/true \
  "$fixture/tool/gf-runtime-16k" contract-sha

runtime() {
  GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
    GF_RUNTIME_16K_REPO_ROOT="$fixture" \
    GF_RUNTIME_16K_TEST_INSPECTION_JSON="$inspection" \
    GF_RUNTIME_16K_TEST_APK_INSPECTION_JSON="$apk_inspection" \
    "$fixture/tool/gf-runtime-16k" "$@"
}

scenario_identity_json="$(runtime scenario test-game)"
jq -e --argjson scenarioVersion "$scenario_test_version" '
  (.sha256 | test("^[0-9a-f]{64}$")) and
  .version == $scenarioVersion and
  .coverage == "launch-play-result-replay" and
  .stepCount == 4
' <<<"$scenario_identity_json" >/dev/null ||
  fail 'runtime scenario identity did not expose the committed scenario contract'
assert_fails 'no committed 16 KB runtime scenario for missing-game' \
  runtime scenario missing-game

test_runtime_apk_output_assignment() (
  local helper_root="$test_root/runtime-apk-helper"
  local extracted="$helper_root/create-runtime-apk.sh"
  local apk=''
  local local_temp=''
  mkdir -p "$helper_root/bin"
  sed -n '/^create_runtime_apk()/,/^}/p' \
    "$fixture/tool/gf-runtime-16k" > "$extracted"
  cat > "$helper_root/bin/bundletool" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == version ]]; then
  printf '1.18.3\n'
  exit 0
fi
[[ "${1:-}" == build-apks ]] || exit 2
output=''
for argument in "$@"; do
  [[ "$argument" == --output=* ]] && output="${argument#--output=}"
done
[[ -n "$output" ]] || exit 2
stage="$(mktemp -d)"
printf 'ephemeral universal APK\n' > "$stage/universal.apk"
(cd "$stage" && zip -q "$output" universal.apk)
rm -rf -- "$stage"
SH
  cat > "$helper_root/bin/keytool" <<'SH'
#!/usr/bin/env bash
exit 0
SH
  cat > "$helper_root/bin/zipalign" <<'SH'
#!/usr/bin/env bash
exit 0
SH
  chmod 0700 "$helper_root/bin/bundletool" "$helper_root/bin/keytool" \
    "$helper_root/bin/zipalign"
  fail() {
    printf 'runtime APK helper error: %s\n' "$*" >&2
    exit 1
  }
  locate_host_zipalign() {
    printf '%s\n' "$helper_root/bin/zipalign"
  }
  contract="$fixture/config/runtime-16k.json"
  GF_RUNTIME_16K_BUNDLETOOL="$helper_root/bin/bundletool"
  GF_RUNTIME_16K_KEYTOOL="$helper_root/bin/keytool"
  source "$extracted"
  create_runtime_apk "$artifact" apk
  [[ -f "$apk" ]] || fail 'generated APK path was not assigned to the caller'
  rm -rf -- "$local_temp"
)

test_runtime_apk_output_assignment

test_apk_package_badging_parser() (
  local helper_root="$test_root/apk-package-parser"
  local extracted="$helper_root/apk-package-parser.sh"
  local badging parsed
  mkdir -p "$helper_root"
  sed -n '/^apk_package_from_badging_line()/,/^}/p' \
    "$fixture/tool/gf-runtime-16k" > "$extracted"
  source "$extracted"
  badging="package: name='com.example.testgame' versionCode='7' versionName='1.2.3' platformBuildVersionName='16' compileSdkVersionCodename='16'"
  parsed="$(apk_package_from_badging_line "$badging")"
  [[ "$parsed" == com.example.testgame ]] ||
    fail "APK package parser captured a trailing badging field: $parsed"
)

test_apk_package_badging_parser

test_runtime_pod_output_assignment() (
  local helper_root="$test_root/runtime-pod-helper"
  local extracted="$helper_root/runtime-pod.sh"
  local pod=''
  mkdir -p "$helper_root"
  sed -n '/^runtime_pod()/,/^}/p' \
    "$fixture/tool/gf-runtime-16k" > "$extracted"
  cat > "$helper_root/kubectl" <<'SH'
#!/usr/bin/env bash
printf 'games-factory-runtime-16k-smoke-fixture\n'
SH
  chmod 0700 "$helper_root/kubectl"
  fail() {
    printf 'runtime Pod helper error: %s\n' "$*" >&2
    exit 1
  }
  kubectl_command="$helper_root/kubectl"
  namespace=games-factory-runtime
  source "$extracted"
  runtime_pod games-factory-runtime-16k-smoke pod
  [[ "$pod" == games-factory-runtime-16k-smoke-fixture ]] ||
    fail 'runtime Pod name was not assigned to the caller'
)

test_runtime_pod_output_assignment

test_runtime_evidence_wait() (
  local helper_root="$test_root/runtime-evidence-wait-helper"
  local extracted="$helper_root/wait-for-runtime-evidence.sh"
  local calls="$helper_root/calls"
  mkdir -p "$helper_root"
  sed -n '/^wait_for_runtime_evidence()/,/^}/p' \
    "$fixture/tool/gf-runtime-16k" > "$extracted"
  cat > "$helper_root/kubectl" <<SH
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$calls"
[[ "\$*" == *'exec games-factory-runtime-16k-smoke-abc123-fixture -- test -f /work/output/ready' ]]
SH
  chmod 0700 "$helper_root/kubectl"
  fail() {
    printf 'runtime evidence wait helper error: %s\n' "$*" >&2
    exit 1
  }
  kubectl_command="$helper_root/kubectl"
  namespace=games-factory-runtime
  source "$extracted"
  wait_for_runtime_evidence games-factory-runtime-16k-smoke-abc123 \
    games-factory-runtime-16k-smoke-abc123-fixture 10
  grep -Fq \
    'exec games-factory-runtime-16k-smoke-abc123-fixture -- test -f /work/output/ready' \
    "$calls" ||
    fail 'runtime evidence readiness was not checked inside the live Pod'
)

test_runtime_evidence_wait

test_runtime_avd_descriptor() (
  local helper_root="$test_root/runtime-avd-helper"
  local extracted="$helper_root/write-runtime-avd.sh"
  local cache_sdk="$helper_root/cache"
  local system_image="$cache_sdk/system-images/android-35/google_apis_ps16k/x86_64"
  local avd_root="$helper_root/avd"
  local output_root="$helper_root/output"
  mkdir -p "$system_image" "$output_root"
  sed -n '/^write_runtime_avd()/,/^}/p' \
    "$fixture/tools/k8s/runtime-16k/smoke.sh" > "$extracted"
  fail() {
    printf 'runtime AVD helper error: %s\n' "$*" >&2
    exit 1
  }
  source "$extracted"
  write_runtime_avd "$system_image"
  [[ -f "$avd_root/gf16k.ini" && -f "$avd_root/gf16k.avd/config.ini" ]] ||
    fail 'runtime AVD descriptor was not created'
  grep -Fxq "path=$avd_root/gf16k.avd" "$avd_root/gf16k.ini" ||
    fail 'runtime AVD path is not deterministic'
  grep -Fxq "image.sysdir.1=$system_image/" \
    "$avd_root/gf16k.avd/config.ini" ||
    fail 'runtime AVD does not bind the verified system image'
  grep -Fxq 'hw.lcd.width=1080' "$avd_root/gf16k.avd/config.ini" &&
    grep -Fxq 'hw.lcd.height=2400' "$avd_root/gf16k.avd/config.ini" &&
    grep -Fxq 'hw.lcd.density=420' "$avd_root/gf16k.avd/config.ini" ||
    fail 'runtime AVD does not expose the pinned Pixel-class viewport'
  grep -Fxq 'acceleration=kvm-required' "$output_root/avd-create.txt" ||
    fail 'runtime AVD evidence does not record mandatory KVM acceleration'
)

test_runtime_avd_descriptor

artifact_output="$(runtime validate-artifact test-game --artifact "$artifact")"
jq -e --arg sha "$artifact_sha" '
  .artifactSha256 == $sha and .package == "com.example.testgame" and
  .semanticMarker == "Test game ready" and .versionCode == 7
' <<<"$artifact_output" >/dev/null || fail "valid artifact was not accepted"

receipt_backup="$test_root/build-receipt.valid.json"
inspection_backup="$test_root/inspection.valid.json"
cp -- "$artifact.receipt.json" "$receipt_backup"
cp -- "$inspection" "$inspection_backup"
jq 'del(.gitTree)' "$receipt_backup" > "$artifact.receipt.json"
printf '{malformed inspection fixture\n' > "$inspection"
assert_fails 'shared full-chain validator' \
  runtime validate-artifact test-game --artifact "$artifact"
[[ ! -d "$fixture/.gf/evidence" ]] ||
  fail 'malformed build receipt created runtime evidence'
cp -- "$receipt_backup" "$artifact.receipt.json"
cp -- "$inspection_backup" "$inspection"

jq '.versionCode = "7"' "$receipt_backup" > "$artifact.receipt.json"
assert_fails 'shared full-chain validator' \
  runtime validate-artifact test-game --artifact "$artifact"
cp -- "$receipt_backup" "$artifact.receipt.json"

signing_receipt_backup="$test_root/signing-receipt.valid.json"
cp -- "$signing_receipt" "$signing_receipt_backup"
jq '.gitTree = ("d" * 40)' "$signing_receipt_backup" > "$signing_receipt"
assert_fails 'shared full-chain validator' \
  runtime validate-artifact test-game --artifact "$artifact"
cp -- "$signing_receipt_backup" "$signing_receipt"

mv -f -- "$artifact.receipt.json" "$test_root/build-receipt.real.json"
ln -s -- "$test_root/build-receipt.real.json" "$artifact.receipt.json"
assert_fails 'receipt is missing or unsafe' \
  runtime validate-artifact test-game --artifact "$artifact"
unlink -- "$artifact.receipt.json"
mv -f -- "$test_root/build-receipt.real.json" "$artifact.receipt.json"

artifact_dir_real="${artifact_dir}-real"
mv -f -- "$artifact_dir" "$artifact_dir_real"
ln -s -- "$(basename "$artifact_dir_real")" "$artifact_dir"
assert_fails 'canonical with no symlinked parent' \
  runtime validate-artifact test-game --artifact "$artifact"
unlink -- "$artifact_dir"
mv -f -- "$artifact_dir_real" "$artifact_dir"

retained_dir="$fixture/.gf/releases/test-game/7/artifacts/$artifact_sha"
mkdir -p "$retained_dir"
retained_artifact="$retained_dir/app-release.aab"
cp -- "$artifact" "$retained_artifact"
retained_relative="${retained_artifact#"$fixture/"}"
printf '%s  %s\n' "$artifact_sha" "$retained_relative" > "$retained_artifact.sha256"
cp -- "$artifact.receipt.json" "$retained_artifact.receipt.json"
retained_output="$(runtime validate-artifact test-game --artifact "$retained_artifact")"
jq -e --arg artifact "$retained_artifact" --arg sha "$artifact_sha" '
  .artifact == $artifact and .artifactSha256 == $sha
' <<<"$retained_output" >/dev/null ||
  fail 'content-equivalent retained release artifact was not accepted'

self_contained_dir="$fixture/.gf/releases/test-game/7/retained-$artifact_sha"
mkdir -p "$self_contained_dir"
self_contained_artifact="$self_contained_dir/app-release.aab"
cp -- "$artifact" "$self_contained_artifact"
self_contained_relative="${self_contained_artifact#"$fixture/"}"
printf '%s  %s\n' "$artifact_sha" "$self_contained_relative" > \
  "$self_contained_artifact.sha256"
cp -- "$artifact.receipt.json" "$self_contained_artifact.receipt.json"
assert_fails 'retention manifest' \
  runtime validate-artifact test-game --artifact "$self_contained_artifact"

cp "$fixture/config/runtime-16k-scenarios.json" "$test_root/valid-scenarios.json"
jq '.scenarios["test-game"].steps = [.scenarios["test-game"].steps[0]]' \
  "$test_root/valid-scenarios.json" > "$fixture/config/runtime-16k-scenarios.json"
assert_fails 'invalid runtime scenario contract' \
  runtime validate-artifact test-game --artifact "$artifact"
cp "$test_root/valid-scenarios.json" "$fixture/config/runtime-16k-scenarios.json"

assert_fails 'run requires' runtime run test-game
assert_fails 'validate-artifact requires' runtime validate-artifact test-game "$artifact"
assert_fails 'run-apk requires' runtime run-apk test-game

printf 'tamper\n' >> "$artifact"
assert_fails 'checksum metadata' runtime validate-artifact test-game --artifact "$artifact"
printf 'signed AAB fixture\n' > "$artifact"

cp "$fixture/games/test-game/game.yaml" "$test_root/game.yaml"
sed -i 's/Test game ready/Test game <unsafe>/' "$fixture/games/test-game/game.yaml"
assert_fails 'safe, single-line runtime marker' \
  runtime validate-artifact test-game --artifact "$artifact"
cp "$test_root/game.yaml" "$fixture/games/test-game/game.yaml"

apk_output="$(runtime validate-apk test-game --artifact "$play_apk")"
jq -e --arg sha "$play_apk_sha" --arg sourceAab "$artifact_sha" '
  .artifactSha256 == $sha and .sourceAabSha256 == $sourceAab and
  .package == "com.example.testgame" and .versionCode == 7
' <<<"$apk_output" >/dev/null || fail "valid Play-generated APK was not accepted"
cp "$play_apk.receipt.json" "$test_root/play-receipt.json"
jq '.track = "closed"' "$test_root/play-receipt.json" > "$play_apk.receipt.json"
assert_fails 'Play delivery receipt' runtime validate-apk test-game --artifact "$play_apk"
cp "$test_root/play-receipt.json" "$play_apk.receipt.json"

contract_sha="$(runtime contract-sha)"
[[ "$contract_sha" =~ ^[0-9a-f]{64}$ ]] ||
  fail "execution contract command returned no SHA-256"
cache_contract_sha="$(sha256sum "$fixture/config/runtime-16k.json" | awk '{print $1}')"
scenario_definition="$(jq -cS '.scenarios["test-game"]' \
  "$fixture/config/runtime-16k-scenarios.json")"
scenario_sha="$(printf '%s' "$scenario_definition" | sha256sum | awk '{print $1}')"
evidence="$fixture/.gf/evidence/test-game/runtime-16k/$artifact_sha/$contract_sha"
mkdir -p "$evidence"
printf 'avd created\n' > "$evidence/avd-create.txt"
printf 'emulator clean\n' > "$evidence/emulator-tail.txt"
printf 'Success\n' > "$evidence/install.txt"
printf 'Status: ok\n' > "$evidence/launch.txt"
printf 'I/TestGame: ready\n' > "$evidence/logcat.txt"
printf 'runtime APK\n' > "$evidence/runtime.apk"
jq -n '{pageSizeBytes: 16384, apiLevel: 35, abi: "x86_64",
  component: "com.example.testgame/.MainActivity", pid: 42,
  foregroundEvidence: "topResumedActivity=com.example.testgame/.MainActivity"}' \
  > "$evidence/runtime.json"
scenario_steps="$test_root/scenario-steps"
mkdir -p "$scenario_steps"
printf '<hierarchy content-desc="Test game ready"/>\n' \
  > "$scenario_steps/01-launch-ready.xml"
printf '<hierarchy content-desc="Playing"/>\n' > "$scenario_steps/02-start-play.xml"
printf '<hierarchy content-desc="Result ready"/>\n' > "$scenario_steps/03-finish-play.xml"
printf '<hierarchy content-desc="Playing again"/>\n' > "$scenario_steps/04-replay.xml"
for step in 01-launch-ready 02-start-play 03-finish-play 04-replay; do
  printf '\211PNG\r\n\032\nscenario fixture %s\n' "$step" > "$scenario_steps/$step.png"
done
tar -cf "$evidence/scenario-steps.tar" -C "$scenario_steps" \
  01-launch-ready.xml 01-launch-ready.png \
  02-start-play.xml 02-start-play.png \
  03-finish-play.xml 03-finish-play.png \
  04-replay.xml 04-replay.png
jq -n --arg game test-game --arg sha "$scenario_sha" \
  --argjson definition "$scenario_definition" \
  --arg ui1 "$(sha256sum "$scenario_steps/01-launch-ready.xml" | awk '{print $1}')" \
  --arg png1 "$(sha256sum "$scenario_steps/01-launch-ready.png" | awk '{print $1}')" \
  --arg ui2 "$(sha256sum "$scenario_steps/02-start-play.xml" | awk '{print $1}')" \
  --arg png2 "$(sha256sum "$scenario_steps/02-start-play.png" | awk '{print $1}')" \
  --arg ui3 "$(sha256sum "$scenario_steps/03-finish-play.xml" | awk '{print $1}')" \
  --arg png3 "$(sha256sum "$scenario_steps/03-finish-play.png" | awk '{print $1}')" \
  --arg ui4 "$(sha256sum "$scenario_steps/04-replay.xml" | awk '{print $1}')" \
  --arg png4 "$(sha256sum "$scenario_steps/04-replay.png" | awk '{print $1}')" '
  {schemaVersion: 1, game: $game, scenarioSha256: $sha,
   scenarioDefinition: $definition, result: "PASS",
   steps: [{index: 1, id: "launch-ready", action: "assert-semantic",
     result: "PASS", observedSemantic: "Test game ready",
     uiFile: "01-launch-ready.xml", uiSha256: $ui1,
     screenshotFile: "01-launch-ready.png", screenshotSha256: $png1},
    {index: 2, id: "start-play", action: "tap-semantic",
     result: "PASS", observedSemantic: "Playing",
     uiFile: "02-start-play.xml", uiSha256: $ui2,
     screenshotFile: "02-start-play.png", screenshotSha256: $png2},
    {index: 3, id: "finish-play", action: "tap-normalized",
     result: "PASS", observedSemantic: "Result ready",
     uiFile: "03-finish-play.xml", uiSha256: $ui3,
     screenshotFile: "03-finish-play.png", screenshotSha256: $png3},
    {index: 4, id: "replay", action: "tap-semantic",
     result: "PASS", observedSemantic: "Playing again",
     uiFile: "04-replay.xml", uiSha256: $ui4,
     screenshotFile: "04-replay.png", screenshotSha256: $png4}]}
' > "$evidence/scenario.json"
printf '\211PNG\r\n\032\nfixture\n' > "$evidence/screenshot.png"
printf '<hierarchy content-desc="Test game ready"/>\n' > "$evidence/window.xml"
printf 'Verification successful\n' > "$evidence/zipalign.txt"

evidence_json="$test_root/evidence.jsonl"
: > "$evidence_json"
for file in avd-create.txt emulator-tail.txt install.txt launch.txt logcat.txt \
  runtime.apk runtime.json scenario.json scenario-steps.tar screenshot.png \
  window.xml zipalign.txt; do
  jq -cn --arg file "$file" \
    --arg sha "$(sha256sum "$evidence/$file" | awk '{print $1}')" \
    '{file: $file, sha256: $sha}' >> "$evidence_json"
done
runtime_apk_sha="$(sha256sum "$evidence/runtime.apk" | awk '{print $1}')"
jq -n \
  --arg aab "$artifact_sha" --arg apk "$runtime_apk_sha" \
  --arg contract "$contract_sha" --arg cacheContract "$cache_contract_sha" \
  --arg scenario "$scenario_sha" --argjson scenarioVersion "$scenario_test_version" \
  --argjson files "$(jq -s . "$evidence_json")" '
  {schemaVersion: 1, result: "PASS", game: "test-game",
   package: "com.example.testgame", versionName: "1.2.3", versionCode: 7,
   sourceKind: "signed-aab-derived-apk", sourceArtifactSha256: $aab,
   sourceAabSha256: $aab,
   aabSha256: $aab, runtimeApkSha256: $apk, contractSha256: $contract,
   cacheContractSha256: $cacheContract, scenarioSha256: $scenario,
   scenarioVersion: $scenarioVersion, scenarioCoverage: "launch-play-result-replay",
   scenarioStepCount: 4, scenarioCompleted: true,
   pageSizeBytes: 16384, zipalignPage16: true, packageForeground: true,
   semanticMarker: "Test game ready", semanticMarkerFound: true,
   fatalMarkerCount: 0, launchComponent: "com.example.testgame/.MainActivity",
   adbCredentialsPersisted: false, cacheVerified: true,
   createdAt: "2026-09-01T00:00:00Z", evidence: $files}
' > "$evidence/receipt.json"

evidence_output="$(runtime validate-evidence "$evidence")"
jq -e --arg aab "$artifact_sha" --arg contract "$contract_sha" '
  .result == "PASS" and .aabSha256 == $aab and
  .contractSha256 == $contract and .pageSizeBytes == 16384
' <<<"$evidence_output" >/dev/null || fail "valid evidence was not accepted"

cp "$evidence/receipt.json" "$test_root/receipt-original.json"
jq '.scenarioVersion += 1' "$test_root/receipt-original.json" > "$evidence/receipt.json"
assert_fails 'invalid retained runtime scenario evidence' runtime validate-evidence "$evidence"
cp "$test_root/receipt-original.json" "$evidence/receipt.json"

cp "$fixture/config/runtime-16k-scenarios.json" "$test_root/scenarios-original.json"
jq '.scenarios["test-game"].steps[0].timeoutSeconds = 11' \
  "$test_root/scenarios-original.json" > "$fixture/config/runtime-16k-scenarios.json"
assert_fails 'different runtime contract' runtime validate-evidence "$evidence"
cp "$test_root/scenarios-original.json" "$fixture/config/runtime-16k-scenarios.json"

printf 'tampered\n' >> "$evidence/window.xml"
assert_fails 'checksum failed: window.xml' runtime validate-evidence "$evidence"

if rg -F 'kubectl run' "$repo_root/tools/k8s/runtime-16k" >/dev/null; then
  fail "runtime workload contains ad-hoc kubectl run"
fi
grep -Fq 'games-factory.openai.com/kvm: "true"' \
  "$repo_root/tools/k8s/runtime-16k/smoke-job.yaml" ||
  fail "smoke Job has no pinned KVM placement policy"
grep -Fq 'devices.kubevirt.io/kvm: "1"' \
  "$repo_root/tools/k8s/runtime-16k/smoke-job.yaml" ||
  fail "smoke Job has no pinned KVM device-plugin request"
for runtime_job in probe-job.yaml smoke-job.yaml; do
  job="$repo_root/tools/k8s/runtime-16k/$runtime_job"
  if grep -Eq 'tolerations:|games-factory\.openai\.com/kvm-runtime' "$job"; then
    fail "$runtime_job contains a KVM worker taint toleration"
  fi
  grep -Fq 'supplementalGroupsPolicy: Strict' "$job" ||
    fail "$runtime_job permits supplemental groups from the runtime image"
  grep -Fq -- '- 993' "$job" ||
    fail "$runtime_job does not use the committed serenity KVM group"
  grep -Fq 'preferredDuringSchedulingIgnoredDuringExecution:' "$job" &&
    grep -Fq -- '- serenity' "$job" ||
    fail "$runtime_job does not prefer the configured KVM worker"
done
if rg -n 'hostPath:|mountPath:[[:space:]]*/dev/kvm' \
  "$repo_root/tools/k8s/runtime-16k/probe-job.yaml" \
  "$repo_root/tools/k8s/runtime-16k/smoke-job.yaml" >/dev/null; then
  fail "runtime Jobs bypass the KVM device plugin"
fi
grep -Fq 'games-factory-runtime-16k-cache-v2' \
  "$repo_root/tools/k8s/runtime-16k/infrastructure.yaml" ||
  fail "runtime workload has no persistent cache"
grep -Fq -- '- ReadWriteMany' \
  "$repo_root/tools/k8s/runtime-16k/infrastructure.yaml" ||
  fail "runtime cache does not support parallel KVM workers"
grep -Fq 'readOnly: true' "$repo_root/tools/k8s/runtime-16k/smoke-job.yaml" ||
  fail "smoke Job does not mount the cache read-only"
if rg -F 'avdmanager' "$repo_root/tools/k8s/runtime-16k/smoke.sh" >/dev/null; then
  fail "runtime smoke depends on mutable SDK package discovery"
fi
grep -Fq -- '-skip-adb-auth -accel on' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime emulator does not fail closed on unavailable KVM acceleration"
grep -Fq -- '-sysdir "$system_image"' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime emulator does not bind the verified system-image directory"
grep -Fq 'shell cmd package path android' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime smoke does not wait for the Android package manager"
grep -Fq 'Broken pipe|Can.t find service: package' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime smoke does not retry transient package-service startup failures"
grep -Fq 'touch "$output_root/ready"' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime Pod does not signal evidence readiness"
grep -Fq 'touch /work/input/evidence-collected' \
  "$repo_root/tool/gf-runtime-16k" ||
  fail "runtime orchestrator does not acknowledge collected evidence"
grep -Fq '"$adb" logcat -d --pid="$pid" -v threadtime' \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime fatal-log policy is not scoped to the verified game process"
grep -Fq "mapfile -t scenario_steps < <(jq -c '.steps[]'" \
  "$repo_root/tools/k8s/runtime-16k/smoke.sh" ||
  fail "runtime scenario steps are exposed to ADB subprocess stdin"

dispatch_output="$("$repo_root/tool/gf" runtime-smoke-16k help)"
grep -Fq 'run-apk <game> --artifact <play-generated-apk>' <<<"$dispatch_output" ||
  fail "gf did not dispatch runtime-smoke-16k help"

echo "gf 16 KB runtime artifact, manifest, evidence, and dispatch tests passed"
