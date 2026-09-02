#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/games-factory-release-tools-test.XXXXXXXX)"
fixture_root="$test_root/repo"
fake_bin="$test_root/bin"
op_state="$test_root/op-state"
kube_state="$test_root/kube-state"
op_log="$test_root/op.log"
kube_log="$test_root/kubectl.log"
authority_log="$test_root/authority.log"
authority_state="$test_root/authority-state"
sentinel="$test_root/.gf-release-tools-test-sentinel"
config="$test_root/google-publishing.conf"
game="test-game"
vault_id="vvvvvvvvvvvvvvvvvvvvvvvvvv"
item_id="iiiiiiiiiiiiiiiiiiiiiiiiii"

cleanup() {
  local status=$?
  if [[ "$test_root" == /tmp/games-factory-release-tools-test.* && -d "$test_root" ]]; then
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
  grep -Fq "$expected" <<<"$output" ||
    fail "failure did not contain '$expected': $output"
}

mkdir -p "$fixture_root/games/$game/docs/releases/1.2.3" "$fixture_root/schemas" \
  "$fake_bin" "$op_state" "$kube_state" "$authority_state"
cp -- "$source_root/schemas/android-signing-request.schema.json" \
  "$source_root/schemas/android-signing-receipt.schema.json" \
  "$source_root/schemas/android-signer-transfer.schema.json" \
  "$source_root/schemas/upload-key-receipt.schema.json" "$fixture_root/schemas/"
install -m 0600 /dev/null "$sentinel"
printf '%s\n' 'games-factory-release-tools-test:v1' > "$sentinel"
: > "$op_log"
: > "$kube_log"
: > "$authority_log"

cat > "$config" <<'EOF'
account_name=Polar Thread
EOF

cat > "$fake_bin/gf-release" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_TEST_AUTHORITY_LOG"
[[ "$#" == 3 && "$1" == authorize && "$2" == test-game &&
  ("$3" == provision_and_back_up_upload_key ||
   "$3" == build_sign_and_qualify_candidate) ]]
if [[ -f "$GF_TEST_AUTHORITY_STATE/revoked" ]]; then
  echo 'release authority revoked by test' >&2
  exit 94
fi
EOF

cat > "$fake_bin/kubectl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_TEST_KUBE_LOG"
case "$*" in
  cluster-info)
    if [[ "${GF_TEST_KUBE_MUTATE_UNSIGNED_ON_CLUSTER_INFO:-0}" == 1 ]]; then
      printf '%s\n' 'mutated after request validation' > "$GF_TEST_UNSIGNED_TO_MUTATE"
    fi
    ;;
  "-n games-factory-release delete job/games-factory-signer --ignore-not-found --wait=true --timeout=60s")
    [[ "${GF_TEST_KUBE_DELETE_FAIL:-0}" != 1 ]] || exit 91
    rm -f -- "$GF_TEST_KUBE_STATE/job" "$GF_TEST_KUBE_STATE/pod"
    ;;
  "-n games-factory-release get job/games-factory-signer -o name")
    [[ ! -f "$GF_TEST_KUBE_STATE/job" ]] ||
      printf '%s\n' 'job.batch/games-factory-signer'
    ;;
  "-n games-factory-release get pods -l job-name=games-factory-signer -o name")
    [[ ! -f "$GF_TEST_KUBE_STATE/pod" ]] ||
      printf '%s\n' 'pod/games-factory-signer-offline-test'
    ;;
  *)
    echo 'offline replay test forbids signer Job creation or exec' >&2
    exit 92
    ;;
esac
EOF

cat > "$fake_bin/op" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$GF_TEST_OP_LOG"
vault_id="vvvvvvvvvvvvvvvvvvvvvvvvvv"
item_id="iiiiiiiiiiiiiiiiiiiiiiiiii"
state="$GF_TEST_OP_STATE"
case "${1:-} ${2:-}" in
  "vault get")
    if [[ " $* " == *" --format=json "* ]]; then
      jq -n --arg id "$vault_id" '{id:$id}'
    else
      printf '%s\n' 'Polar Thread'
    fi
    ;;
  "item list")
    if [[ -f "$state/item.json" ]]; then
      jq '[{id:.id,title:.title}]' "$state/item.json"
    else
      printf '%s\n' '[]'
    fi
    if [[ "${GF_TEST_REVOKE_AUTHORITY_ON_ITEM_LIST:-0}" == 1 ]]; then
      : > "$GF_TEST_AUTHORITY_STATE/revoked"
    fi
    ;;
  "item get")
    [[ "${3:-}" == "$item_id" && -f "$state/item.json" ]]
    cat "$state/item.json"
    if [[ "${GF_TEST_REVOKE_AUTHORITY_ON_ITEM_GET:-0}" == 1 ]]; then
      : > "$GF_TEST_AUTHORITY_STATE/revoked"
    fi
    ;;
  "item create")
    payload="$state/payload.$$"
    jq -S . > "$payload"
    keystore=""
    certificate=""
    for argument in "$@"; do
      case "$argument" in
        upload-keystore\[file\]=*) keystore="${argument#*=}" ;;
        upload-certificate\[file\]=*) certificate="${argument#*=}" ;;
      esac
    done
    [[ -s "$keystore" && -s "$certificate" ]]
    sleep 0.2
    jq -S --arg id "$item_id" '. + {id:$id}' "$payload" > "$state/item.json"
    cp -- "$keystore" "$state/upload-keystore"
    cp -- "$certificate" "$state/upload-certificate"
    rm -f -- "$payload"
    if [[ "${GF_TEST_OP_AMBIGUOUS_CREATE:-0}" == 1 ]]; then
      exit 93
    fi
    jq -n --arg id "$item_id" '{id:$id}'
    ;;
  "read --force"|"read --out-file"|"read --no-newline"|"read op:"*)
    output=""
    no_newline=false
    reference=""
    shift
    while (($# > 0)); do
      case "$1" in
        --force) shift ;;
        --out-file)
          output="$2"
          shift 2
          ;;
        --no-newline)
          no_newline=true
          shift
          ;;
        op://*)
          reference="$1"
          shift
          ;;
        *) shift ;;
      esac
    done
    field="${reference##*/}"
    case "$field" in
      upload-keystore|upload-certificate)
        source="$state/$field"
        [[ -n "$output" ]]
        cp -- "$source" "$output"
        ;;
      *)
        value="$(jq -r --arg field "$field" '.fields[] | select(.id == $field) | .value' "$state/item.json")"
        if [[ -n "$output" ]]; then
          printf '%s' "$value" > "$output"
        elif [[ "$no_newline" == true ]]; then
          printf '%s' "$value"
        else
          printf '%s\n' "$value"
        fi
        ;;
    esac
    ;;
  *) exit 92 ;;
esac
EOF
chmod +x "$fake_bin/gf-release" "$fake_bin/kubectl" "$fake_bin/op"

printf '%s\n' 'fixture-signing-password' > "$test_root/signing-password"
keytool -genkeypair -noprompt -alias test-game-upload -keyalg RSA -keysize 2048 \
  -validity 30 -dname 'CN=Test Game Android Upload,O=Polar Thread' \
  -keystore "$test_root/test-signing.jks" -storetype JKS \
  -storepass:file "$test_root/signing-password" \
  -keypass:file "$test_root/signing-password" >/dev/null 2>&1
keytool -exportcert -rfc -alias test-game-upload -keystore "$test_root/test-signing.jks" \
  -storepass:file "$test_root/signing-password" -file "$test_root/test-signing.pem" >/dev/null
upload_fingerprint="$(openssl x509 -in "$test_root/test-signing.pem" -noout -fingerprint -sha256 |
  sed 's/^sha256 Fingerprint=//; s/^SHA256 Fingerprint=//')"
upload_expires="$(openssl x509 -in "$test_root/test-signing.pem" -noout -enddate | cut -d= -f2-)"

cat > "$fixture_root/games/$game/game.yaml" <<EOF
id: test-game
android_application_id: com.polarthread.testgame
play_console_app_id: "1234567890"
play_app_name: Test Game
capability_profile: local_only_no_sdk
release_signing_configured: true
android_upload_keystore_ref: op://$vault_id/$item_id/upload-keystore
android_upload_store_password_ref: op://$vault_id/$item_id/store-password
android_upload_key_password_ref: op://$vault_id/$item_id/key-password
android_upload_key_alias_ref: op://$vault_id/$item_id/key-alias
android_upload_certificate_ref: op://$vault_id/$item_id/upload-certificate
android_upload_certificate_sha256: $upload_fingerprint
android_upload_certificate_expires: "$upload_expires"
EOF
cat > "$fixture_root/games/$game/pubspec.yaml" <<'EOF'
name: test_game
version: 1.2.3+7
EOF
cat > "$fixture_root/games/$game/docs/releases/1.2.3/release-state.json" <<'EOF'
{
  "schemaVersion": 2,
  "game": "test-game",
  "versionName": "1.2.3",
  "versionCode": 7,
  "state": "MVP_FROZEN",
  "automationContract": {
    "active": true,
    "package": "com.polarthread.testgame",
    "capabilityProfile": "local_only_no_sdk",
    "allowedActions": [
      "provision_and_back_up_upload_key",
      "build_sign_and_qualify_candidate"
    ]
  }
}
EOF
git -C "$fixture_root" init -q
git -C "$fixture_root" config user.email test@example.com
git -C "$fixture_root" config user.name 'Signer Test'
git -C "$fixture_root" add .
git -C "$fixture_root" commit -qm 'test: signer fixture'
commit="$(git -C "$fixture_root" rev-parse HEAD)"
tree="$(git -C "$fixture_root" rev-parse 'HEAD^{tree}')"
contract_sha="$(jq -S -c .automationContract \
  "$fixture_root/games/$game/docs/releases/1.2.3/release-state.json" |
  sha256sum | awk '{print $1}')"
source_sha="$(printf '%s' 'deterministic source fixture' | sha256sum | awk '{print $1}')"
snapshot_dir="$fixture_root/.gf/releases/$game/7/snapshots/$commit"
artifact_dir="$fixture_root/.gf/artifacts/$game/$source_sha/android-bundle"
request_dir="$fixture_root/.gf/releases/$game/7/signing-requests"
mkdir -p "$snapshot_dir" "$artifact_dir" "$request_dir"
printf '%s\n' 'immutable source archive fixture' > "$snapshot_dir/source.tar"
archive_sha="$(sha256sum "$snapshot_dir/source.tar" | awk '{print $1}')"
jq -S -n --arg game "$game" --arg package com.polarthread.testgame \
  --arg commit "$commit" --arg tree "$tree" --arg archive "$snapshot_dir/source.tar" \
  --arg archiveSha "$archive_sha" --arg contract "$contract_sha" --arg source "$source_sha" '
    {schemaVersion:1, game:$game, package:$package, versionName:"1.2.3", versionCode:7,
     gitCommit:$commit, gitTree:$tree, clean:true, sourceArchive:$archive,
     sourceArchiveSha256:$archiveSha, contractSha256:$contract,
     buildSourceSha256:$source, createdAt:"2026-09-01T00:00:00Z"}' \
  > "$snapshot_dir/manifest.json"
printf '%s\n' "$snapshot_dir/manifest.json" > "$fixture_root/.gf/releases/$game/7/current-snapshot"
mkdir -p "$test_root/aab-content"
printf '%s\n' 'bound game payload' > "$test_root/aab-content/payload.txt"
jar --create --file "$artifact_dir/app-release-unsigned.aab" -C "$test_root/aab-content" payload.txt
unsigned="$artifact_dir/app-release-unsigned.aab"
unsigned_sha="$(sha256sum "$unsigned" | awk '{print $1}')"
relative_unsigned="${unsigned#"$fixture_root"/}"
printf '%s  %s\n' "$unsigned_sha" "$relative_unsigned" > "$unsigned.sha256"
sidecar_sha="$(sha256sum "$unsigned.sha256" | awk '{print $1}')"
snapshot_sha="$(sha256sum "$snapshot_dir/manifest.json" | awk '{print $1}')"
output="$artifact_dir/app-release.aab"
request_temp="$test_root/request.json"
jq -S -n --arg game "$game" --arg package com.polarthread.testgame \
  --arg contract "$contract_sha" \
  --arg state "$fixture_root/games/$game/docs/releases/1.2.3/release-state.json" \
  --arg snapshot "$snapshot_dir/manifest.json" --arg snapshotSha "$snapshot_sha" \
  --arg commit "$commit" --arg tree "$tree" --arg source "$source_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg sidecar "$unsigned.sha256" --arg sidecarSha "$sidecar_sha" --arg output "$output" '
    {"$schema":"../../../../../schemas/android-signing-request.schema.json",
     schemaVersion:1, kind:"games-factory-android-signing-request", game:$game,
     package:$package, versionName:"1.2.3", versionCode:7,
     capabilityProfile:"local_only_no_sdk", contractSha256:$contract,
     releaseState:$state, snapshotManifest:$snapshot,
     snapshotManifestSha256:$snapshotSha, gitCommit:$commit, gitTree:$tree,
     buildSourceSha256:$source, unsignedArtifact:$unsigned,
     unsignedArtifactSha256:$unsignedSha, unsignedChecksumSidecar:$sidecar,
     unsignedChecksumSidecarSha256:$sidecarSha, outputArtifact:$output}' > "$request_temp"
request_sha="$(sha256sum "$request_temp" | awk '{print $1}')"
request="$request_dir/$request_sha.json"
mv -f -- "$request_temp" "$request"
chmod 0444 "$request"

assert_fails "test-only release-tool overrides require GF_RELEASE_TOOLS_TEST_SENTINEL" \
  env -u GF_RELEASE_TOOLS_TEST_SENTINEL \
  GF_SIGNER_REPO_ROOT="$fixture_root" \
  "$source_root/tool/gf-signer" identity "$game"

export GF_RELEASE_TOOLS_TEST_SENTINEL="$sentinel"
export GF_SIGNER_REPO_ROOT="$fixture_root"
export GF_GOOGLE_CONFIG="$config"
export GF_GF_RELEASE_COMMAND="$fake_bin/gf-release"
export GF_TEST_OP_STATE="$op_state"
export GF_TEST_OP_LOG="$op_log"
export GF_TEST_KUBE_STATE="$kube_state"
export GF_TEST_KUBE_LOG="$kube_log"
export GF_TEST_AUTHORITY_LOG="$authority_log"
export GF_TEST_AUTHORITY_STATE="$authority_state"
export OP_SERVICE_ACCOUNT_TOKEN=offline-test
export GF_TEST_UNSIGNED_TO_MUTATE="$unsigned"
export PATH="$fake_bin:$PATH"

chmod 0644 "$request"
assert_fails "existing signing request is unsafe, mutable, or not content-addressed" \
  "$source_root/tool/gf-signer" prepare-request "$game" \
  --unsigned "$unsigned" --output "$output"
chmod 0444 "$request"
[[ ! -s "$op_log" && ! -s "$kube_log" ]] ||
  fail "unsafe request reuse reached 1Password or Kubernetes"

prepared="$("$source_root/tool/gf-signer" prepare-request "$game" \
  --unsigned "$unsigned" --output "$output")"
jq -e --arg request "$request" --arg sha "$request_sha" '
  .valid == true and .request == $request and .requestSha256 == $sha
' <<< "$prepared" >/dev/null || fail "request producer did not reuse the canonical exact request"
[[ ! -s "$op_log" && ! -s "$kube_log" ]] ||
  fail "request preparation reached 1Password or Kubernetes"

validated="$("$source_root/tool/gf-signer" validate-request "$game" --request "$request")"
jq -e --arg sha "$request_sha" '
  .valid == true and .requestSha256 == $sha and .externalAccessPerformed == false
' <<< "$validated" >/dev/null || fail "valid request did not retain exact provenance"
[[ ! -s "$op_log" && ! -s "$kube_log" ]] ||
  fail "local request validation reached 1Password or Kubernetes"

cp -- "$request" "$test_root/not-content-addressed.json"
chmod 0444 "$test_root/not-content-addressed.json"
assert_fails "not retained at its exact content-addressed path" \
  "$source_root/tool/gf-signer" sign "$game" --request "$test_root/not-content-addressed.json"
[[ ! -s "$op_log" && ! -s "$kube_log" ]] ||
  fail "invalid signing request reached 1Password or Kubernetes"

jarsigner -keystore "$test_root/test-signing.jks" \
  -storepass:file "$test_root/signing-password" \
  -keypass:file "$test_root/signing-password" \
  -signedjar "$output" "$unsigned" test-game-upload >/dev/null
signed_sha="$(sha256sum "$output" | awk '{print $1}')"
jq -S -n --arg request "$request" --arg requestSha "$request_sha" \
  --arg unsigned "$unsigned" --arg unsignedSha "$unsigned_sha" \
  --arg signed "$output" --arg signedSha "$signed_sha" '
    {"$schema":"../../../../../schemas/android-signer-transfer.schema.json",
     schemaVersion:1, kind:"games-factory-isolated-signer-transfer",
     signingRequest:$request, signingRequestSha256:$requestSha,
     unsignedArtifact:$unsigned, unsignedArtifactSha256:$unsignedSha,
     signedArtifact:$signed, signedArtifactSha256:$signedSha,
     namespace:"games-factory-release", job:"games-factory-signer",
     container:"signer", pod:"games-factory-signer-offline-test",
     transferredAt:"2026-09-01T00:00:00Z"}' > "$output.signer-transfer.json"
chmod 0444 "$output.signer-transfer.json"
: > "$op_log"
: > "$kube_log"
: > "$kube_state/job"
: > "$kube_state/pod"
recovered="$("$source_root/tool/gf-signer" sign "$game" --request "$request")"
jq -e --arg requestSha "$request_sha" '
  .signed == true and .replayed == true and
  .signingRequestSha256 == $requestSha and
  .signedPayloadMatchedUnsignedArtifact == true and
  (.signingReceiptSha256 | test("^[0-9a-f]{64}$"))
' <<< "$recovered" >/dev/null || fail "signed-output recovery did not bind the request and receipt"
receipt="$(jq -r .signingReceipt <<< "$recovered")"
receipt_sha="$(jq -r .signingReceiptSha256 <<< "$recovered")"
[[ -f "$receipt" && "$(sha256sum "$receipt" | awk '{print $1}')" == "$receipt_sha" ]] ||
  fail "content-addressed signing receipt was not retained"
[[ ! -s "$op_log" ]] || fail "signed-output recovery reached 1Password"
[[ ! -e "$kube_state/job" && ! -e "$kube_state/pod" ]] ||
  fail "signed-output recovery did not remove the residual signer Job and Pod"
grep -Fxq -- '-n games-factory-release delete job/games-factory-signer --ignore-not-found --wait=true --timeout=60s' \
  "$kube_log" || fail "signed-output recovery did not reconcile the signer Job"
! grep -Eq '(^| )(create|exec)( |$)' "$kube_log" ||
  fail "signed-output recovery started or entered a signer workload"
: > "$kube_log"
replayed="$("$source_root/tool/gf-signer" sign "$game" --request "$request")"
jq -e --arg receiptSha "$receipt_sha" '
  .replayed == true and .signingReceiptSha256 == $receiptSha
' <<< "$replayed" >/dev/null || fail "signing replay did not reuse the immutable receipt"
[[ ! -s "$op_log" ]] || fail "signing replay reached 1Password"
grep -Fxq -- '-n games-factory-release delete job/games-factory-signer --ignore-not-found --wait=true --timeout=60s' \
  "$kube_log" || fail "signing replay did not prove the signer Job absent"
! grep -Eq '(^| )(create|exec)( |$)' "$kube_log" ||
  fail "signing replay started or entered a signer workload"

: > "$kube_state/job"
: > "$kube_state/pod"
: > "$op_log"
: > "$kube_log"
export GF_TEST_KUBE_DELETE_FAIL=1
assert_fails "could not prove cleanup of the residual credential-bearing signer Job" \
  "$source_root/tool/gf-signer" sign "$game" --request "$request"
unset GF_TEST_KUBE_DELETE_FAIL
[[ -e "$kube_state/job" && -e "$kube_state/pod" ]] ||
  fail "failed cleanup unexpectedly discarded its residual-state evidence"
[[ ! -s "$op_log" ]] || fail "failed residual cleanup reached 1Password"
! grep -Eq '(^| )(create|exec)( |$)' "$kube_log" ||
  fail "failed residual cleanup started or entered a signer workload"
rm -f -- "$kube_state/job" "$kube_state/pod"

rm -f -- "$output" "$output.signer-transfer.json" "$output.signing-receipt"
rm -rf -- "$fixture_root/.gf/releases/$game/7/signing-receipts"
: > "$op_log"
: > "$kube_log"
cp -- "$unsigned" "$test_root/unsigned-before-race.aab"
export GF_TEST_KUBE_MUTATE_UNSIGNED_ON_CLUSTER_INFO=1
assert_fails "request-bound unsigned runner artifact changed after validation" \
  "$source_root/tool/gf-signer" sign "$game" --request "$request"
unset GF_TEST_KUBE_MUTATE_UNSIGNED_ON_CLUSTER_INFO
mv -f -- "$test_root/unsigned-before-race.aab" "$unsigned"
[[ ! -s "$op_log" ]] || fail "post-validation unsigned drift reached 1Password"
! grep -Eq '(^| )(create|exec)( |$)' "$kube_log" ||
  fail "post-validation unsigned drift started or entered a signer workload"
: > "$op_log"
: > "$kube_log"

# Provisioning must turn a verified 1Password item into a coherent manifest
# update itself; no user should copy secret references into game.yaml.
manifest="$fixture_root/games/$game/game.yaml"
manifest_without_signing="$(mktemp "$fixture_root/games/$game/.game-yaml.XXXXXXXX")"
awk '
  /^release_signing_configured:/ { print "release_signing_configured: false"; next }
  /^android_upload_(keystore_ref|store_password_ref|key_password_ref|key_alias_ref|certificate_ref|certificate_sha256|certificate_expires):/ { next }
  { print }
' "$manifest" > "$manifest_without_signing"
mv -f -- "$manifest_without_signing" "$manifest"

# Authority is a live precondition, not a token captured before a contended
# provisioning lock. Revocation while this process waits must stop it before
# any 1Password access or public receipt mutation.
provision_lock="$fixture_root/.gf/locks/upload-key-$game.lock"
mkdir -p "$(dirname "$provision_lock")"
exec {held_provision_lock_fd}>"$provision_lock"
flock --exclusive "$held_provision_lock_fd"
: > "$authority_log"
: > "$op_log"
rm -f -- "$authority_state/revoked"
"$source_root/tool/gf-signer" provision "$game" \
  > "$test_root/revoked-while-waiting.json" \
  2> "$test_root/revoked-while-waiting.err" &
waiting_pid=$!
for _ in {1..200}; do
  [[ "$(wc -l < "$authority_log" | tr -d ' ')" -ge 1 ]] && break
  kill -0 "$waiting_pid" 2>/dev/null || break
  sleep 0.02
done
[[ "$(wc -l < "$authority_log" | tr -d ' ')" == 1 ]] ||
  fail "provisioning did not block after its initial authority check"
: > "$authority_state/revoked"
flock --unlock "$held_provision_lock_fd"
exec {held_provision_lock_fd}>&-
set +e
wait "$waiting_pid"
waiting_status=$?
set -e
((waiting_status != 0)) || fail "lock waiter ignored revoked release authority"
grep -Fq 'release authority revoked by test' "$test_root/revoked-while-waiting.err" ||
  fail "lock waiter did not report revoked release authority"
[[ "$(wc -l < "$authority_log" | tr -d ' ')" == 2 ]] ||
  fail "lock waiter did not revalidate authority immediately after acquiring the lock"
[[ ! -s "$op_log" && ! -e "$op_state/item.json" ]] ||
  fail "lock waiter reached 1Password after authority revocation"
[[ ! -e "$fixture_root/games/$game/docs/signing/upload-key" ]] ||
  fail "lock waiter retained an upload-key receipt after authority revocation"
rm -f -- "$authority_state/revoked"

# Revoke authority after the safe under-lock 1Password reconciliation but
# before item creation. The last pre-create authority check must prevent the
# irreversible secret-store mutation.
: > "$authority_log"
: > "$op_log"
export GF_TEST_REVOKE_AUTHORITY_ON_ITEM_LIST=1
set +e
"$source_root/tool/gf-signer" provision "$game" \
  > "$test_root/revoked-before-create.json" \
  2> "$test_root/revoked-before-create.err"
before_create_status=$?
set -e
unset GF_TEST_REVOKE_AUTHORITY_ON_ITEM_LIST
((before_create_status != 0)) || fail "provisioning created a key after authority revocation"
grep -Fq 'release authority revoked by test' "$test_root/revoked-before-create.err" ||
  fail "pre-create revocation did not report the authority failure"
grep -q '^item list' "$op_log" ||
  fail "pre-create revocation did not reach the safe reconciliation boundary"
! grep -q '^item create' "$op_log" ||
  fail "pre-create revocation reached the irreversible 1Password mutation"
[[ ! -e "$op_state/item.json" ]] ||
  fail "pre-create revocation retained a 1Password item"
[[ ! -e "$fixture_root/games/$game/docs/signing/upload-key" ]] ||
  fail "pre-create revocation retained an upload-key receipt"
[[ "$(wc -l < "$authority_log" | tr -d ' ')" == 3 ]] ||
  fail "provisioning did not revalidate authority at each mutation boundary"
rm -f -- "$authority_state/revoked"

GF_TEST_OP_AMBIGUOUS_CREATE=1 \
  "$source_root/tool/gf-signer" provision "$game" > "$test_root/provision-one.json" &
first_pid=$!
for _ in {1..200}; do
  grep -q '^item create' "$op_log" && break
  sleep 0.02
done
grep -q '^item create' "$op_log" || fail "first provisioning process did not reach item creation"
"$source_root/tool/gf-signer" provision "$game" > "$test_root/provision-two.json" &
second_pid=$!
wait "$first_pid"
wait "$second_pid"
create_count="$(grep -c '^item create' "$op_log" || true)"
[[ "$create_count" == 1 ]] || fail "concurrent provisioning created $create_count items"
jq -e '.created == true and .reused == false and
  .recoveredAfterAmbiguousCreate == true and .verified == true' \
  "$test_root/provision-one.json" >/dev/null 2>&1 ||
  jq -e '.created == true and .reused == false and
    .recoveredAfterAmbiguousCreate == true and .verified == true' \
    "$test_root/provision-two.json" >/dev/null ||
  fail "ambiguous create response was not reconciled to the exact key"
jq -e '.created == false and .reused == true and .verified == true' \
  "$test_root/provision-one.json" >/dev/null 2>&1 ||
  jq -e '.created == false and .reused == true and .verified == true' \
    "$test_root/provision-two.json" >/dev/null || fail "concurrent provisioning did not reconcile and reuse"
first_receipt="$(jq -r .receipt "$test_root/provision-one.json")"
second_receipt="$(jq -r .receipt "$test_root/provision-two.json")"
[[ "$first_receipt" == "$second_receipt" && -f "$fixture_root/$first_receipt" ]] ||
  fail "provisioning replay did not retain one immutable public receipt"
[[ ! -s "$kube_log" ]] || fail "upload-key provisioning reached Kubernetes"
if ! jq -e '.manifestConfigured == true' "$test_root/provision-one.json" >/dev/null ||
  ! jq -e '.manifestConfigured == true' "$test_root/provision-two.json" >/dev/null; then
  fail "provisioning did not report the coherent manifest configuration"
fi
changed_count="$(jq -r .manifestChanged "$test_root/provision-one.json" "$test_root/provision-two.json" |
  grep -c '^true$' || true)"
[[ "$changed_count" == 1 ]] ||
  fail "concurrent provisioning should write the signing manifest exactly once"
provision_fingerprint="$(jq -r .certificateSha256 "$test_root/provision-one.json")"
provision_expires="$(jq -r .certificateExpires "$test_root/provision-one.json")"
grep -Fxq 'release_signing_configured: true' "$manifest" ||
  fail "provisioning did not activate release signing in game.yaml"
grep -Fxq "android_upload_keystore_ref: op://$vault_id/$item_id/upload-keystore" "$manifest" ||
  fail "provisioning did not record the verified keystore reference"
grep -Fxq "android_upload_store_password_ref: op://$vault_id/$item_id/store-password" "$manifest" ||
  fail "provisioning did not record the verified store-password reference"
grep -Fxq "android_upload_key_password_ref: op://$vault_id/$item_id/key-password" "$manifest" ||
  fail "provisioning did not record the verified key-password reference"
grep -Fxq "android_upload_key_alias_ref: op://$vault_id/$item_id/key-alias" "$manifest" ||
  fail "provisioning did not record the verified key-alias reference"
grep -Fxq "android_upload_certificate_ref: op://$vault_id/$item_id/upload-certificate" "$manifest" ||
  fail "provisioning did not record the verified certificate reference"
grep -Fxq "android_upload_certificate_sha256: $provision_fingerprint" "$manifest" ||
  fail "provisioning did not record the verified public certificate fingerprint"
grep -Fxq "android_upload_certificate_expires: \"$provision_expires\"" "$manifest" ||
  fail "provisioning did not record the verified public certificate expiry"

# Adoption performs only reads until it accepts the item by retaining the
# immutable receipt. Revocation during verification must be checked again at
# that exact acceptance boundary.
receipt_directory="$fixture_root/games/$game/docs/signing/upload-key"
mv -f -- "$receipt_directory" "$test_root/upload-key-receipts.saved"
manifest_without_signing="$(mktemp "$fixture_root/games/$game/.game-yaml.XXXXXXXX")"
awk '
  /^release_signing_configured:/ { print "release_signing_configured: false"; next }
  /^android_upload_(keystore_ref|store_password_ref|key_password_ref|key_alias_ref|certificate_ref|certificate_sha256|certificate_expires):/ { next }
  { print }
' "$manifest" > "$manifest_without_signing"
mv -f -- "$manifest_without_signing" "$manifest"
: > "$authority_log"
: > "$op_log"
export GF_TEST_REVOKE_AUTHORITY_ON_ITEM_GET=1
set +e
"$source_root/tool/gf-signer" adopt "$game" "$item_id" \
  > "$test_root/revoked-before-adopt.json" \
  2> "$test_root/revoked-before-adopt.err"
adopt_status=$?
set -e
unset GF_TEST_REVOKE_AUTHORITY_ON_ITEM_GET
((adopt_status != 0)) || fail "adoption accepted an item after authority revocation"
grep -Fq 'release authority revoked by test' "$test_root/revoked-before-adopt.err" ||
  fail "adoption did not report authority revocation"
grep -q '^item get' "$op_log" ||
  fail "adoption revocation did not occur during item verification"
[[ ! -e "$receipt_directory" ]] ||
  fail "adoption retained a receipt after authority revocation"
grep -Fxq 'release_signing_configured: false' "$manifest" ||
  fail "adoption configured signing after authority revocation"
[[ "$(wc -l < "$authority_log" | tr -d ' ')" == 3 ]] ||
  fail "adoption did not revalidate authority at its receipt-acceptance boundary"
rm -f -- "$authority_state/revoked"
mv -f -- "$test_root/upload-key-receipts.saved" "$receipt_directory"

job_manifest="$source_root/tools/k8s/release/signer-job.yaml"
grep -Fq 'activeDeadlineSeconds: 600' "$job_manifest" ||
  fail "signer Job has no bounded active deadline"
grep -Fq 'ttlSecondsAfterFinished: 60' "$job_manifest" ||
  fail "signer Job has no bounded crash-cleanup TTL"
cleanup_line="$(grep -n 'cleanup_sensitive_inputs$' "$job_manifest" | tail -1 | cut -d: -f1)"
done_line="$(grep -n 'touch /work/done$' "$job_manifest" | cut -d: -f1)"
[[ "$cleanup_line" =~ ^[0-9]+$ && "$done_line" =~ ^[0-9]+$ &&
  "$cleanup_line" -lt "$done_line" ]] ||
  fail "signer Job exposes completion before removing credential inputs"

echo "PASS: signer provisioning is idempotent and signing requires exact immutable provenance"
