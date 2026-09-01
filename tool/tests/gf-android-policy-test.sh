#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-android-policy-test.XXXXXXXX)"
slug="policy-fixture-$$"
fixture_game="$repo_root/games/$slug"

cleanup() {
  [[ ! -e "$fixture_game" || -d "$fixture_game" ]] || return
  rm -rf -- "$fixture_game" "$test_root"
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

[[ ! -e "$fixture_game" ]] || fail "temporary game already exists: $fixture_game"
mkdir -p "$fixture_game/android/app/src/main" "$fixture_game/lib" \
  "$test_root/fake-bin" "$test_root/bundle-root/base/lib/arm64-v8a" \
  "$test_root/bundle-root/base/lib/x86_64"

cat > "$fixture_game/game.yaml" <<'YAML'
id: policy-fixture
android_application_id: com.polarthread.policyfixture
capability_profile: local_only_no_sdk
android_upload_certificate_sha256: AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA
YAML
cat > "$fixture_game/pubspec.yaml" <<'YAML'
name: policy_fixture
version: 1.0.0+1
dependencies:
  flutter:
    sdk: flutter
YAML
cat > "$fixture_game/android/app/src/main/AndroidManifest.xml" <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.VIBRATE" />
</manifest>
XML
printf 'void main() {}\n' > "$fixture_game/lib/main.dart"
printf 'arm64 fixture\n' > "$test_root/bundle-root/base/lib/arm64-v8a/libfixture.so"
printf 'x86_64 fixture\n' > "$test_root/bundle-root/base/lib/x86_64/libfixture.so"

cat > "$test_root/fake-bin/bundletool" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == version ]]; then
  echo 1.18.3
elif [[ "${1:-}" == dump && "${2:-}" == config ]]; then
  echo '{"optimizations":{"uncompressNativeLibraries":{"alignment":"PAGE_ALIGNMENT_16K"}}}'
elif [[ "${1:-}" == dump && "${2:-}" == manifest ]]; then
  extra=''
  if [[ -n "${GF_POLICY_EXTRA_PERMISSION:-}" ]]; then
    extra="<uses-permission android:name=\"$GF_POLICY_EXTRA_PERMISSION\" />"
  fi
  signature_permission=''
  if [[ -n "${GF_POLICY_SIGNATURE_PERMISSION:-}" ]]; then
    signature_permission="<permission android:name=\"$GF_POLICY_SIGNATURE_PERMISSION\" android:protectionLevel=\"${GF_POLICY_SIGNATURE_PROTECTION:-0x00000002}\" /><uses-permission android:name=\"$GF_POLICY_SIGNATURE_PERMISSION\" />"
  fi
  printf '%s\n' "<manifest package=\"com.polarthread.policyfixture\" android:versionName=\"1.0.0\" android:versionCode=\"1\" android:compileSdkVersion=\"36\"><uses-sdk android:minSdkVersion=\"24\" android:targetSdkVersion=\"${GF_POLICY_TARGET_SDK:-36}\" /><uses-permission android:name=\"android.permission.VIBRATE\" />$extra$signature_permission</manifest>"
else
  echo "unexpected bundletool invocation: $*" >&2
  exit 2
fi
SH
cat > "$test_root/fake-bin/keytool" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${GF_POLICY_UNSIGNED:-false}" == true ]]; then
  echo 'Not a signed jar file'
  exit 0
fi
echo 'Owner: CN=Games Factory Policy Fixture'
echo '         SHA256: AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA'
SH
cat > "$test_root/fake-bin/readelf" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
echo 'LOAD 0 0 0 0 0 0 0x4000'
SH
chmod 0700 "$test_root/fake-bin/bundletool" "$test_root/fake-bin/keytool" \
  "$test_root/fake-bin/readelf"

bundle="$test_root/policy.aab"
(cd "$test_root/bundle-root" && zip -q -r "$bundle" base)

inspect() {
  PATH="$test_root/fake-bin:$PATH" \
    GF_POLICY_TARGET_SDK="${GF_POLICY_TARGET_SDK:-36}" \
    GF_POLICY_EXTRA_PERMISSION="${GF_POLICY_EXTRA_PERMISSION:-}" \
    GF_POLICY_SIGNATURE_PERMISSION="${GF_POLICY_SIGNATURE_PERMISSION:-}" \
    GF_POLICY_SIGNATURE_PROTECTION="${GF_POLICY_SIGNATURE_PROTECTION:-}" \
    "$repo_root/tool/gf" inspect-bundle "$slug" "$bundle" --release
}

valid="$(inspect)"
policy_sha="$(sha256sum "$repo_root/config/android-release-policy.json" | awk '{print $1}')"
jq -e --arg sha "$policy_sha" '
  .targetSdk == 36 and .abis == ["arm64-v8a","x86_64"] and
  .releasePolicy.sha256 == $sha and
  .capabilityProfile == "local_only_no_sdk" and
  .releasePermissions == ["android.permission.VIBRATE"] and
  .debuggable == false
' <<<"$valid" >/dev/null || fail "valid strict Android policy fixture was rejected"

unsigned_valid="$(GF_POLICY_UNSIGNED=true PATH="$test_root/fake-bin:$PATH" \
  "$repo_root/tool/gf" inspect-bundle "$slug" "$bundle" --release --unsigned)"
jq -e --arg sha "$policy_sha" '
  .targetSdk == 36 and .abis == ["arm64-v8a","x86_64"] and
  .releasePolicy.sha256 == $sha and .capabilityProfile == "local_only_no_sdk" and
  .uploadCertificateSha256 == null and .uploadCertificateOwner == null
' <<<"$unsigned_valid" >/dev/null ||
  fail "unsigned pre-signing inspection did not enforce the strict Android policy"

generated_permission=com.polarthread.policyfixture.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
generated_valid="$(GF_POLICY_SIGNATURE_PERMISSION="$generated_permission" inspect)"
jq -e --arg generated "$generated_permission" '
  .releasePermissions == ["android.permission.VIBRATE", $generated]
' <<<"$generated_valid" >/dev/null ||
  fail "package-scoped generated signature permission was rejected"

GF_POLICY_SIGNATURE_PERMISSION=com.polarthread.other.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION \
  assert_fails 'merged release bundle permission exceeds capability profile' inspect
GF_POLICY_SIGNATURE_PERMISSION="$generated_permission" \
  GF_POLICY_SIGNATURE_PROTECTION=0x00000001 \
  assert_fails 'merged release bundle permission exceeds capability profile' inspect
GF_POLICY_EXTRA_PERMISSION="$generated_permission" \
  assert_fails 'merged release bundle permission exceeds capability profile' inspect

assert_fails 'unexpectedly returned a signed release AAB' \
  env PATH="$test_root/fake-bin:$PATH" \
  "$repo_root/tool/gf" inspect-bundle "$slug" "$bundle" --release --unsigned

# The positional parameters intentionally expand in the isolated child shell.
# shellcheck disable=SC2016
assert_fails 'policy minimum is API 36' env GF_POLICY_TARGET_SDK=35 \
  bash -c 'PATH="$1:$PATH" "$2/tool/gf" inspect-bundle "$3" "$4" --release' \
  _ "$test_root/fake-bin" "$repo_root" "$slug" "$bundle"

rm -rf -- "$test_root/bundle-root/base/lib/x86_64"
mkdir -p "$test_root/bundle-root/base/lib/x86"
printf 'x86 fixture\n' > "$test_root/bundle-root/base/lib/x86/libfixture.so"
rm -f -- "$bundle"
(cd "$test_root/bundle-root" && zip -q -r "$bundle" base)
assert_fails 'ships x86 without its required 64-bit counterpart x86_64' inspect

rm -rf -- "$test_root/bundle-root/base/lib/x86"
mkdir -p "$test_root/bundle-root/base/lib/x86_64"
printf 'x86_64 fixture\n' > "$test_root/bundle-root/base/lib/x86_64/libfixture.so"
rm -f -- "$bundle"
(cd "$test_root/bundle-root" && zip -q -r "$bundle" base)
GF_POLICY_EXTRA_PERMISSION=android.permission.INTERNET \
  assert_fails 'merged release bundle permission exceeds capability profile' inspect

cp "$fixture_game/pubspec.yaml" "$test_root/pubspec.yaml"
printf '  http: ^1.0.0\n' >> "$fixture_game/pubspec.yaml"
assert_fails 'direct dependencies are not approved by capability profile' inspect
cp "$test_root/pubspec.yaml" "$fixture_game/pubspec.yaml"

printf "import 'dart:io';\n" > "$fixture_game/lib/network.dart"
assert_fails 'game source matches forbidden' inspect
rm -f -- "$fixture_game/lib/network.dart"

echo 'gf Android release policy tests passed'
