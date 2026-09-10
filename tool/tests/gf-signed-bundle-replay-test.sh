#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/games-factory-signed-bundle-test.XXXXXXXX)"
fixture="$test_root/repo"
fake_bin="$test_root/bin"
runner_log="$test_root/runner.log"
signer_log="$test_root/signer.log"
secret_log="$test_root/secret.log"
authority_log="$test_root/authority.log"

cleanup() {
  local status=$?
  if [[ "$test_root" == /tmp/games-factory-signed-bundle-test.* && -d "$test_root" ]]; then
    rm -rf -- "$test_root"
  fi
  return "$status"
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
  grep -Fq "$expected" <<< "$output" ||
    fail "failure did not contain '$expected': $output"
}

mkdir -p "$fixture/tool" "$fixture/config" "$fixture/games/test-game/android/app/src/main" \
  "$fixture/games/test-game/lib" "$fake_bin"
cp -- "$source_root/tool/gf" "$fixture/tool/gf"
cp -- "$source_root/config/android-release-policy.json" "$fixture/config/android-release-policy.json"
cp -- "$source_root/.bundletool-version" "$fixture/.bundletool-version"
chmod +x "$fixture/tool/gf"

cat > "$fixture/tool/gf-release" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_FAST_AUTHORITY_LOG"
if [[ "$#" == 3 && "$1" == authorize && "$2" == test-game &&
  "$3" == build_sign_and_qualify_candidate ]]; then
  :
elif [[ "$#" == 6 && "$1" == validate-build-receipt && "$2" == test-game &&
  "$3" == --receipt && "$5" == --artifact ]]; then
  [[ -f "$4" && -f "$6" &&
    "$(jq -r .artifactSha256 "$4")" == "$(sha256sum "$6" | awk '{print $1}')" ]] ||
    exit 3
elif [[ "$#" == 5 && "$1" == authorize && "$2" == test-game &&
  "$3" == upload_internal && "$4" == --plan && -r "$5" ]]; then
  :
else
  exit 2
fi
jq -n '{authorized:true}'
EOF

cat > "$fixture/tool/gf-k8s" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_FAST_RUNNER_LOG"
echo 'retained replay must not dispatch a runner build' >&2
exit 90
EOF

cat > "$fixture/tool/gf-signer" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  prepare-request)
    printf 'prepare-request %s\n' "$*" >> "$GF_FAST_SIGNER_LOG"
    [[ "$#" == 6 && "$2" == test-game && "$3" == --unsigned &&
      "$4" == "$GF_FAST_UNSIGNED" && "$5" == --output &&
      "$6" == "$GF_FAST_SIGNED" ]]
    jq -n --arg request "$GF_FAST_REQUEST" '{valid:true,request:$request}'
    ;;
  sign)
    printf 'sign-replay %s\n' "$*" >> "$GF_FAST_SIGNER_LOG"
    [[ "$#" == 4 && "$2" == test-game && "$3" == --request &&
      "$4" == "$GF_FAST_REQUEST" ]]
    if [[ ! -f "$GF_FAST_SIGNED" || ! -f "$GF_FAST_SIGNING_RECEIPT" ||
      ! -f "$GF_FAST_TRANSFER" ]]; then
      printf '%s\n' 'secret-backed-signing-attempt' >> "$GF_FAST_SECRET_LOG"
      exit 91
    fi
    jq -n --arg artifact "$GF_FAST_SIGNED" --arg sha256 "$GF_FAST_SIGNED_SHA" \
      --arg request "$GF_FAST_REQUEST" --arg requestSha "$GF_FAST_REQUEST_SHA" \
      --arg receipt "$GF_FAST_SIGNING_RECEIPT" --arg receiptSha "$GF_FAST_SIGNING_RECEIPT_SHA" '
        {signed:true,replayed:true,artifact:$artifact,package:"com.polarthread.testgame",
         sha256:$sha256,uploadCertificateSha256:$ENV.GF_FAST_CERTIFICATE,
         signingRequest:$request,signingRequestSha256:$requestSha,
         signingReceipt:$receipt,signingReceiptSha256:$receiptSha,
         signedPayloadMatchedUnsignedArtifact:true,
         productionCredentialPersistedOnHost:false,kubernetesSecretCreated:false}'
    ;;
  *) exit 92 ;;
esac
EOF
chmod +x "$fixture/tool/gf-release" "$fixture/tool/gf-k8s" "$fixture/tool/gf-signer"

cat > "$fake_bin/bundletool" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  version)
    cat "$GF_FAST_FIXTURE/.bundletool-version"
    ;;
  dump)
    case "${2:-}" in
      manifest)
        cat <<'MANIFEST'
<manifest package="com.polarthread.testgame" android:versionName="1.2.3" android:versionCode="7" android:compileSdkVersion="36">
  <uses-sdk android:minSdkVersion="23" android:targetSdkVersion="36" />
  <application android:debuggable="false" />
</manifest>
MANIFEST
        ;;
      config)
        printf '%s\n' '{"optimizations":{"uncompressNativeLibraries":{"alignment":"PAGE_ALIGNMENT_16K"}}}'
        ;;
      *) exit 93 ;;
    esac
    ;;
  *) exit 94 ;;
esac
EOF

cat > "$fake_bin/keytool" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
artifact="${*: -1}"
if [[ "$artifact" == *app-release-unsigned.aab ]]; then
  printf '%s\n' 'Not a signed jar file'
else
  printf '%s\n' \
    'Owner: CN=Test Game Android Upload,O=Polar Thread' \
    "SHA256: $GF_FAST_CERTIFICATE"
fi
EOF

cat > "$fake_bin/readelf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' '  LOAD 0x000000 0x000000 0x000000 0x000100 0x000100 R E 0x4000'
EOF
chmod +x "$fake_bin/bundletool" "$fake_bin/keytool" "$fake_bin/readelf"

certificate='11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11:11'
cat > "$fixture/games/test-game/game.yaml" <<EOF
id: test-game
android_application_id: com.polarthread.testgame
play_console_app_id: "123456789"
play_app_name: Test Game
capability_profile: local_only_no_sdk
release_signing_configured: true
android_upload_keystore_ref: op://test/vault/upload-keystore
android_upload_store_password_ref: op://test/vault/store-password
android_upload_key_password_ref: op://test/vault/key-password
android_upload_key_alias_ref: op://test/vault/key-alias
android_upload_certificate_ref: op://test/vault/upload-certificate
android_upload_certificate_sha256: $certificate
EOF
cat > "$fixture/games/test-game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
dependencies:
  flutter:
    sdk: flutter
EOF
cat > "$fixture/games/test-game/android/app/build.gradle.kts" <<'EOF'
android {
    namespace = "com.polarthread.testgame"
    defaultConfig { applicationId = "com.polarthread.testgame" }
    val unsignedRelease = providers.gradleProperty("gfUnsignedRelease")
    buildTypes { release { signingConfig = null } }
}
EOF
cat > "$fixture/games/test-game/android/app/src/main/AndroidManifest.xml" <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <application android:label="Test Game" />
</manifest>
EOF
printf '%s\n' 'void main() {}' > "$fixture/games/test-game/lib/main.dart"
mkdir -p "$fixture/games/test-game/docs/releases/1.2.3"
cat > "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" <<'EOF'
{
  "schemaVersion": 1,
  "game": "test-game",
  "versionName": "1.2.3",
  "versionCode": 7,
  "state": "MVP_FROZEN",
  "automationContract": {
    "active": true,
    "package": "com.polarthread.testgame",
    "capabilityProfile": "local_only_no_sdk",
    "allowedActions": ["build_sign_and_qualify_candidate"]
  }
}
EOF

git -C "$fixture" init -q
git -C "$fixture" config user.email test@example.com
git -C "$fixture" config user.name 'Signed Replay Test'
git -C "$fixture" add .
git -C "$fixture" commit -qm 'test: signed replay fixture'
commit="$(git -C "$fixture" rev-parse HEAD)"
tree="$(git -C "$fixture" rev-parse 'HEAD^{tree}')"
source_sha="$(printf '%s' 'retained deterministic source' | sha256sum | awk '{print $1}')"
contract_sha="$(jq -S -c .automationContract \
  "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" |
  sha256sum | awk '{print $1}')"
snapshot_dir="$fixture/.gf/releases/test-game/7/snapshots/$commit"
artifact_dir="$fixture/.gf/artifacts/test-game/$source_sha/android-bundle"
mkdir -p "$snapshot_dir" "$artifact_dir"
printf '%s\n' 'retained source archive' > "$snapshot_dir/source.tar"
archive_sha="$(sha256sum "$snapshot_dir/source.tar" | awk '{print $1}')"
jq -S -n --arg game test-game --arg package com.polarthread.testgame \
  --arg commit "$commit" --arg tree "$tree" --arg archive "$snapshot_dir/source.tar" \
  --arg archiveSha "$archive_sha" --arg contract "$contract_sha" --arg source "$source_sha" '
    {schemaVersion:1,game:$game,package:$package,versionName:"1.2.3",versionCode:7,
     gitCommit:$commit,gitTree:$tree,clean:true,sourceArchive:$archive,
     sourceArchiveSha256:$archiveSha,contractSha256:$contract,
     buildSourceSha256:$source,createdAt:"2026-09-01T00:00:00Z"}' \
  > "$snapshot_dir/manifest.json"
mkdir -p "$fixture/.gf/releases/test-game/7"
printf '%s\n' "$snapshot_dir/manifest.json" > "$fixture/.gf/releases/test-game/7/current-snapshot"

payload_dir="$test_root/payload"
mkdir -p "$payload_dir/base/lib/arm64-v8a" "$payload_dir/base/lib/x86_64"
printf '%s\n' 'arm64 fixture' > "$payload_dir/base/lib/arm64-v8a/libgame.so"
printf '%s\n' 'x86_64 fixture' > "$payload_dir/base/lib/x86_64/libgame.so"
(cd "$payload_dir" && zip -qr "$artifact_dir/app-release-unsigned.aab" base)
cp -- "$artifact_dir/app-release-unsigned.aab" "$artifact_dir/app-release.aab"
unsigned="$artifact_dir/app-release-unsigned.aab"
signed="$artifact_dir/app-release.aab"
unsigned_sha="$(sha256sum "$unsigned" | awk '{print $1}')"
signed_sha="$(sha256sum "$signed" | awk '{print $1}')"
printf '%s  %s\n' "$unsigned_sha" "${unsigned#"$fixture"/}" > "$unsigned.sha256"
printf '%s  %s\n' "$signed_sha" "${signed#"$fixture"/}" > "$signed.sha256"
sidecar_sha="$(sha256sum "$unsigned.sha256" | awk '{print $1}')"
snapshot="$snapshot_dir/manifest.json"
snapshot_sha="$(sha256sum "$snapshot" | awk '{print $1}')"

request_temp="$test_root/request.json"
jq -S -n --arg state "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" \
  --arg snapshot "$snapshot" --arg snapshotSha "$snapshot_sha" --arg commit "$commit" \
  --arg tree "$tree" --arg source "$source_sha" --arg unsigned "$unsigned" \
  --arg unsignedSha "$unsigned_sha" --arg sidecar "$unsigned.sha256" \
  --arg sidecarSha "$sidecar_sha" --arg output "$signed" --arg contract "$contract_sha" '
    {"$schema":"../../../../../schemas/android-signing-request.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-request",game:"test-game",
     package:"com.polarthread.testgame",versionName:"1.2.3",versionCode:7,
     capabilityProfile:"local_only_no_sdk",contractSha256:$contract,releaseState:$state,
     snapshotManifest:$snapshot,snapshotManifestSha256:$snapshotSha,gitCommit:$commit,
     gitTree:$tree,buildSourceSha256:$source,unsignedArtifact:$unsigned,
     unsignedArtifactSha256:$unsignedSha,unsignedChecksumSidecar:$sidecar,
     unsignedChecksumSidecarSha256:$sidecarSha,outputArtifact:$output}' > "$request_temp"
request_sha="$(sha256sum "$request_temp" | awk '{print $1}')"
request_dir="$fixture/.gf/releases/test-game/7/signing-requests"
mkdir -p "$request_dir"
request="$request_dir/$request_sha.json"
mv -f -- "$request_temp" "$request"
chmod 0444 "$request"

transfer="$signed.signer-transfer.json"
jq -S -n --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg signed "$signed" --arg signedSha "$signed_sha" '
    {"$schema":"../../../../../schemas/android-signer-transfer.schema.json",
     schemaVersion:1,kind:"games-factory-isolated-signer-transfer",
     signingRequest:$request,signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     signedArtifact:$signed,signedArtifactSha256:$signedSha,
     namespace:"games-factory-release",job:"games-factory-signer",container:"signer",
     pod:"games-factory-signer-retained-test",transferredAt:"2026-09-01T00:00:00Z"}' \
  > "$transfer"
transfer_sha="$(sha256sum "$transfer" | awk '{print $1}')"

signing_receipt_temp="$test_root/signing-receipt.json"
jq -S -n --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg signed "$signed" --arg signedSha "$signed_sha" --arg transfer "$transfer" \
  --arg transferSha "$transfer_sha" --arg snapshot "$snapshot" --arg snapshotSha "$snapshot_sha" \
  --arg commit "$commit" --arg tree "$tree" --arg source "$source_sha" \
  --arg contract "$contract_sha" --arg certificate "$certificate" \
  --arg sidecarSha "$sidecar_sha" '
    {"$schema":"../../../../../schemas/android-signing-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-android-signing-result",game:"test-game",
     package:"com.polarthread.testgame",versionName:"1.2.3",versionCode:7,
     capabilityProfile:"local_only_no_sdk",contractSha256:$contract,
     snapshotManifest:$snapshot,snapshotManifestSha256:$snapshotSha,
     gitCommit:$commit,gitTree:$tree,buildSourceSha256:$source,
     signingRequest:$request,signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned,unsignedArtifactSha256:$unsignedSha,
     unsignedChecksumSidecarSha256:$sidecarSha,signerTransfer:$transfer,
     signerTransferSha256:$transferSha,signedArtifact:$signed,
     signedArtifactSha256:$signedSha,uploadCertificateSha256:$certificate,
     verifiedAt:"2026-09-01T00:00:00Z",
     verification:{requestContentAddressed:true,contractMatched:true,snapshotMatched:true,
       runnerChecksumMatched:true,isolatedSignerTransferMatched:true,
       signedPayloadMatchedUnsignedArtifact:true,uploadCertificateMatched:true,
       productionCredentialPersistedOnHost:false,kubernetesSecretCreated:false}}' \
  > "$signing_receipt_temp"
signing_receipt_sha="$(sha256sum "$signing_receipt_temp" | awk '{print $1}')"
signing_receipt_dir="$fixture/.gf/releases/test-game/7/signing-receipts"
mkdir -p "$signing_receipt_dir"
signing_receipt="$signing_receipt_dir/$signing_receipt_sha.json"
mv -f -- "$signing_receipt_temp" "$signing_receipt"
jq -S -n --arg receipt "$signing_receipt" --arg sha "$signing_receipt_sha" \
  '{receipt:$receipt,receiptSha256:$sha}' > "$signed.signing-receipt"

export GF_FAST_FIXTURE="$fixture"
export GF_FAST_RUNNER_LOG="$runner_log"
export GF_FAST_SIGNER_LOG="$signer_log"
export GF_FAST_SECRET_LOG="$secret_log"
export GF_FAST_AUTHORITY_LOG="$authority_log"
export GF_FAST_UNSIGNED="$unsigned"
export GF_FAST_SIGNED="$signed"
export GF_FAST_SIGNED_SHA="$signed_sha"
export GF_FAST_REQUEST="$request"
export GF_FAST_REQUEST_SHA="$request_sha"
export GF_FAST_TRANSFER="$transfer"
export GF_FAST_SIGNING_RECEIPT="$signing_receipt"
export GF_FAST_SIGNING_RECEIPT_SHA="$signing_receipt_sha"
export GF_FAST_CERTIFICATE="$certificate"
export PATH="$fake_bin:$PATH"

upload_plan="$fixture/.gf/upload-plan.json"
printf '{"fixture":true}\n' > "$upload_plan"
: > "$authority_log"
GF_RELEASE_PLAN="$upload_plan" "$fixture/tool/gf" release-check test-game
[[ "$(<"$authority_log")" == \
  "authorize test-game upload_internal --plan $upload_plan" ]] ||
  fail "plan-bound release check requested build/signing authority"
: > "$authority_log"
"$fixture/tool/gf" release-check test-game
[[ "$(<"$authority_log")" == \
  'authorize test-game build_sign_and_qualify_candidate' ]] ||
  fail "ordinary release check did not retain build/signing authority"

inventory="$("$fixture/tool/gf" capability-inventory test-game)"
inventory_sha="$(jq -r .sha256 <<< "$inventory")"
policy_sha="$(sha256sum "$fixture/config/android-release-policy.json" | awk '{print $1}')"
build_receipt="$signed.receipt.json"
jq -S -n --arg source "$source_sha" --arg commit "$commit" --arg tree "$tree" \
  --arg artifact "$signed" --arg artifactSha "$signed_sha" --arg snapshot "$snapshot" \
  --arg snapshotSha "$snapshot_sha" --arg contract "$contract_sha" --arg unsigned "$unsigned" \
  --arg unsignedSha "$unsigned_sha" --arg sidecarSha "$sidecar_sha" --arg request "$request" \
  --arg requestSha "$request_sha" --arg signingReceipt "$signing_receipt" \
  --arg signingReceiptSha "$signing_receipt_sha" --arg transfer "$transfer" \
  --arg transferSha "$transfer_sha" --arg certificate "$certificate" \
  --arg policySha "$policy_sha" --arg inventorySha "$inventory_sha" '
    {"$schema":"../../../../../schemas/android-release-build-receipt.schema.json",
     schemaVersion:1,kind:"games-factory-inspected-android-release-build",
     game:"test-game",sourceSha256:$source,gitCommit:$commit,gitTree:$tree,
     artifact:$artifact,artifactSha256:$artifactSha,snapshotManifest:$snapshot,
     snapshotManifestSha256:$snapshotSha,contractSha256:$contract,unsignedArtifact:$unsigned,
     unsignedArtifactSha256:$unsignedSha,unsignedChecksumSidecarSha256:$sidecarSha,
     signingRequest:$request,signingRequestSha256:$requestSha,signingReceipt:$signingReceipt,
     signingReceiptSha256:$signingReceiptSha,signerTransfer:$transfer,
     signerTransferSha256:$transferSha,package:"com.polarthread.testgame",
     versionName:"1.2.3",versionCode:7,uploadCertificateSha256:$certificate,targetSdk:36,
     abis:["arm64-v8a","x86_64"],releasePolicy:{schemaVersion:1,reviewedOn:"2026-09-01",
       sha256:$policySha,minimumTargetSdk:36},capabilityProfile:"local_only_no_sdk",
     capabilityInventorySha256:$inventorySha,releasePermissions:[],
     pageAlignment:"PAGE_ALIGNMENT_16K",elfLoadAlignment16K:true,debuggable:false,
     builtAt:"2026-09-01T00:00:00Z"}' > "$build_receipt"

: > "$runner_log"
: > "$signer_log"
: > "$secret_log"
replay_output="$("$fixture/tool/gf" build test-game android-bundle)"
grep -Fq 'signed candidate: reused immutable artifact' <<< "$replay_output" ||
  fail "complete retained chain was not replayed"
[[ ! -s "$runner_log" ]] || fail "complete retained replay dispatched a runner build"
[[ ! -s "$secret_log" ]] || fail "complete retained replay used secret-backed signer work"
[[ ! -s "$signer_log" ]] || fail "complete retained replay contacted the signer"

mv -f -- "$unsigned.sha256" "$unsigned.sha256.saved"
: > "$runner_log"
: > "$signer_log"
: > "$secret_log"
assert_fails 'retained unsigned runner evidence is incomplete or unsafe' \
  "$fixture/tool/gf" build test-game android-bundle
[[ ! -s "$runner_log" && ! -s "$secret_log" && ! -s "$signer_log" ]] ||
  fail "partial retained chain reached runner or signer work"
mv -f -- "$unsigned.sha256.saved" "$unsigned.sha256"

cp -- "$build_receipt" "$build_receipt.saved"
jq '.artifactSha256 = ("f" * 64)' "$build_receipt.saved" > "$build_receipt"
: > "$runner_log"
: > "$signer_log"
: > "$secret_log"
assert_fails 'existing signed candidate receipt conflicts with the current deterministic source' \
  "$fixture/tool/gf" build test-game android-bundle
[[ ! -s "$runner_log" && ! -s "$secret_log" ]] ||
  fail "mismatched retained chain reached runner or secret-backed signer work"
[[ ! -s "$signer_log" ]] ||
  fail "mismatched retained chain contacted the signer"

echo 'PASS: retained signed-bundle chain reuses local proof without runner/signer work and fails closed on drift'
