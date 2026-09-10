#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
temporary="$(mktemp -d /tmp/gf-device-runtime-test.XXXXXXXX)"
trap 'rm -rf -- "$temporary"' EXIT
chmod 0700 "$temporary"
git init -q "$temporary"
git -C "$temporary" config user.name 'Games Factory Device Test'
git -C "$temporary" config user.email 'device-test@games-factory.invalid'

sdk_root="$temporary/sdk"
build_tools="$sdk_root/build-tools/36.0.0"
fake_bin="$temporary/bin"
artifact_root="$temporary/artifacts"
evidence_root="$temporary/evidence"
state_root="$temporary/device-state"
installed_apk="$temporary/installed-base.apk"
test_config="$temporary/test-devices.yaml"
test_runner="$temporary/gf-k8s"
test_sentinel="$temporary/.gf-device-test-sentinel"
adb_log="$temporary/adb.log"
source_sha="1111111111111111111111111111111111111111111111111111111111111111"
debug_certificate="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
expected_package="com.polarthread.one_flip_ahead"
expected_game_version="$(sed -n 's/^version:[[:space:]]*//p' \
  "$repo_root/games/program-pulse/pubspec.yaml" | head -1)"
[[ "$expected_game_version" =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)$ ]] || {
  echo "FAIL: One Flip Ahead fixture has no semantic version and positive version code" >&2
  exit 1
}
expected_version_name="${BASH_REMATCH[1]}"
expected_version_code="${BASH_REMATCH[2]}"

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

assert_no_adb_mutation() {
  if grep -Eq '(^|[[:space:]])(install|uninstall)([[:space:]]|$)|pm[[:space:]]+clear' \
    "$adb_log"; then
    fail "rejected artifact caused an ADB package mutation: $(<"$adb_log")"
  fi
}

assert_no_review_mutation() {
  if grep -Eq '(^|[[:space:]])(install|uninstall)([[:space:]]|$)|pm[[:space:]]+clear|shell[[:space:]]+(am|input|wm|cmd|uiautomator|rm)([[:space:]]|$)|logcat[[:space:]]+-c|exec-out[[:space:]]+screencap' \
    "$adb_log"; then
    fail "rejected review caused an ADB mutation: $(<"$adb_log")"
  fi
}

mkdir -p "$sdk_root/platform-tools" "$build_tools/lib" "$fake_bin" "$artifact_root" \
  "$evidence_root" "$state_root"
install -m 0600 /dev/null "$test_sentinel"
printf '%s\n' 'games-factory-device-test:v1' > "$test_sentinel"
: > "$adb_log"

cat > "$sdk_root/platform-tools/adb" <<'ADB'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "${GF_TEST_ADB_LOG:?}"
target=""
if [[ "${1:-}" == -s ]]; then
  target="$2"
  shift 2
fi
case "${1:-}" in
  get-state)
    if [[ "${GF_TEST_DEVICE_UNAUTHORIZED:-false}" == true ]]; then
      echo unauthorized
      exit 0
    fi
    [[ "${GF_TEST_DEVICE_OFFLINE:-false}" != true ]] || exit 1
    if [[ "${GF_TEST_STALE_SERIAL:-false}" == true && "$target" == gf-test-device ]]; then
      exit 1
    fi
    echo device
    ;;
  devices)
    echo 'List of devices attached'
    if [[ "${GF_TEST_DEVICE_UNAUTHORIZED:-false}" == true ]]; then
      printf '%s\tunauthorized\n' 'gf-test-device'
    fi
    ;;
  mdns)
    if [[ "${GF_TEST_ROTATED_MDNS:-false}" == true ]]; then
      echo 'adb-GFTEST123-Rotated._adb-tls-connect._tcp _adb-tls-connect._tcp 127.0.0.1:6666'
    fi
    ;;
  connect)
    [[ "${GF_TEST_DEVICE_OFFLINE:-false}" != true ]] || exit 1
    echo connected
    ;;
  shell)
    case "${2:-}" in
      getprop)
        if [[ "${GF_TEST_DEVICE_PROPERTY_UNAVAILABLE:-}" == "${3:-}" ]]; then
          exit 1
        fi
        case "${3:-}" in
          ro.serialno) echo "${GF_TEST_DEVICE_HARDWARE_SERIAL:-GFTEST123}" ;;
          ro.product.device) echo "${GF_TEST_DEVICE_PRODUCT:-lynx}" ;;
          ro.product.manufacturer) echo "${GF_TEST_DEVICE_MANUFACTURER:-Google}" ;;
          ro.product.model) echo "${GF_TEST_DEVICE_MODEL:-Test Pixel}" ;;
          ro.build.version.release) echo "${GF_TEST_DEVICE_ANDROID_VERSION:-16}" ;;
          ro.build.version.sdk) echo "${GF_TEST_DEVICE_API_LEVEL:-36}" ;;
          *) echo "unexpected fake adb property: ${3:-}" >&2; exit 1 ;;
        esac
        ;;
      input)
        [[ "${3:-}" == keyevent && "${4:-}" == WAKEUP ]] || exit 2
        ;;
      wm)
        [[ "${3:-}" == dismiss-keyguard ]] || exit 2
        ;;
      am)
        case "${3:-}" in
          force-stop) ;;
          start) printf '%s\n' 'Status: ok' 'LaunchState: WARM' ;;
          *) exit 2 ;;
        esac
        ;;
      dumpsys)
        case "${3:-}" in
          activity)
            [[ "${4:-}" == activities ]] || exit 2
            if [[ "${GF_TEST_SECURE_LOCK:-false}" == true ]]; then
              echo 'topResumedActivity=ActivityRecord{test u0 com.android.systemui/.keyguard.KeyguardActivity t1}'
            else
              echo "topResumedActivity=ActivityRecord{test u0 ${GF_TEST_PACKAGE:?}/.MainActivity t1}"
            fi
            ;;
          display)
            echo 'DisplayDeviceInfo{uniqueId="local:4630946324137792660", state ON}'
            ;;
          *) exit 2 ;;
        esac
        ;;
      pidof)
        [[ "${3:-}" == "${GF_TEST_PACKAGE:?}" ]] || exit 2
        echo 4242
        ;;
      cmd)
        [[ "${3:-}" == statusbar && "${4:-}" == collapse ]] || exit 2
        ;;
      uiautomator)
        [[ "${3:-}" == dump && -n "${4:-}" ]] || exit 2
        if [[ "${GF_TEST_UIAUTOMATOR_NULL_ROOT:-false}" == true ]]; then
          echo 'ERROR: null root node returned by UiTestAutomationBridge.'
        fi
        ;;
      cat)
        [[ -n "${3:-}" ]] || exit 2
        [[ "${GF_TEST_UIAUTOMATOR_NULL_ROOT:-false}" != true ]] || exit 1
        printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>'
        printf '<hierarchy><node package="%s" text="private tester text" content-desc="%s" /></hierarchy>\n' \
          "${GF_TEST_PACKAGE:?}" "${GF_TEST_SEMANTIC_MARKER:?}"
        ;;
      pm)
        case "${3:-}" in
          path)
            [[ "${4:-}" == --user && "${5:-}" == 0 &&
              "${6:-}" == "${GF_TEST_PACKAGE:?}" ]] || exit 2
            [[ "${GF_TEST_PACKAGE_MISSING:-false}" != true ]] || exit 1
            echo 'package:/data/app/~~gf-test/com.polarthread.one_flip_ahead-test/base.apk'
            ;;
          list)
            [[ "${4:-}" == packages && "${5:-}" == --user && "${6:-}" == 0 &&
              "${7:-}" == "${GF_TEST_PACKAGE:?}" ]] || exit 2
            if [[ "${GF_TEST_PACKAGE_MISSING:-false}" != true ]]; then
              echo "package:${GF_TEST_PACKAGE:?}"
            fi
            ;;
          *) exit 2 ;;
        esac
        ;;
      rm)
        [[ "${3:-}" == -f && -n "${4:-}" ]] || exit 2
        ;;
      *)
        echo "unexpected fake adb shell command: $*" >&2
        exit 1
        ;;
    esac
    ;;
  install)
    if [[ "${GF_TEST_INSTALL_FAILURE:-false}" == true ]]; then
      echo 'Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE]'
      exit 1
    fi
    if [[ "${GF_TEST_INSTALL_DELAY_SECONDS:-0}" != 0 ]]; then
      sleep "${GF_TEST_INSTALL_DELAY_SECONDS}"
    fi
    cp -- "${4:?}" "${GF_TEST_INSTALLED_APK:?}.pending"
    chmod 0600 "${GF_TEST_INSTALLED_APK:?}.pending"
    mv -f -- "${GF_TEST_INSTALLED_APK:?}.pending" "${GF_TEST_INSTALLED_APK:?}"
    echo Success
    ;;
  logcat)
    if [[ "${2:-}" == -c ]]; then
      exit 0
    fi
    if [[ "${2:-}" == -d && "${3:-}" == --pid=4242 ]]; then
      echo 'I/flutter(4242): The Dart VM service is listening on http://127.0.0.1:12345/GF_TEST_TOKEN=/'
      exit 0
    fi
    [[ "${2:-}" == --pid=4242 && "${3:-}" == -d && "${4:-}" == -v &&
      "${5:-}" == brief ]] || exit 2
    if [[ "${GF_TEST_FATAL_LOG:-false}" == true ]]; then
      echo 'E/flutter(4242): Dart Error: fake fatal failure'
    else
      echo 'I/flutter(4242): game ready'
    fi
    ;;
  forward)
    if [[ "${2:-}" == tcp:0 && "${3:-}" == tcp:12345 ]]; then
      echo 54321
    elif [[ "${2:-}" == --remove && "${3:-}" == tcp:54321 ]]; then
      :
    else
      exit 2
    fi
    ;;
  exec-out)
    case "${2:-}" in
      screencap)
        [[ "${3:-}" == -p ]] || exit 2
        if [[ "${GF_TEST_SCREENSHOT_INVALID:-false}" == true ]]; then
          printf '%s' 'not-a-png'
        else
          printf '\211PNG\r\n\032\nfake-png-bytes'
        fi
        ;;
      cat)
        [[ "${3:-}" == /data/app/*/base.apk ]] || exit 2
        cat "${GF_TEST_INSTALLED_APK:?}"
        ;;
      *) exit 2 ;;
    esac
    ;;
  *) echo "unexpected fake adb command: $*" >&2; exit 1 ;;
esac
ADB

cat > "$fake_bin/curl" <<'CURL'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in
  *'/getVM'*)
    jq -cn '{result:{isolates:[{id:"isolates/123456789"}]}}'
    ;;
  *'/ext.flutter.debugDumpSemanticsTreeInTraversalOrder'*)
    jq -cn --arg marker "${GF_TEST_SEMANTIC_MARKER:?}" \
      '{result:{data:("SemanticsNode#0\n └─SemanticsNode#1\n   label: \"" + $marker + "\"\n")}}'
    ;;
  *) exit 2 ;;
esac
CURL
chmod 0700 "$fake_bin/curl"

cat > "$build_tools/aapt2" <<'AAPT2'
#!/usr/bin/env bash
set -euo pipefail
[[ "${1:-}" == dump && "${2:-}" == badging && -f "${3:-}" ]] || exit 2
package="$(jq -r .package "$3")"
version_code="$(jq -r .versionCode "$3")"
version_name="$(jq -r .versionName "$3")"
printf "package: name='%s' versionCode='%s' versionName='%s'\n" \
  "$package" "$version_code" "$version_name"
AAPT2

cat > "$build_tools/apksigner" <<'APKSIGNER'
#!/usr/bin/env bash
set -euo pipefail
artifact="${!#}"
[[ "${1:-}" == verify && -f "$artifact" ]] || exit 2
certificate="$(jq -r .certificateSha256 "$artifact")"
printf '%s\n' \
  'Verifies' \
  'Verified using v2 scheme (APK Signature Scheme v2): true' \
  'Number of signers: 1' \
  "Signer #1 certificate SHA-256 digest: $certificate"
APKSIGNER

printf '%s\n' 'pinned fake apksigner library' > "$build_tools/lib/apksigner.jar"
chmod 0700 "$sdk_root/platform-tools/adb" "$build_tools/aapt2" \
  "$build_tools/apksigner"

cat > "$test_runner" <<'RUNNER'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  source-sha)
    printf '%s\n' "${GF_TEST_SOURCE_SHA:?}"
    ;;
  exec)
    [[ "${2:-}" == --artifact-result && "${4:-}" == build &&
      "${6:-}" == android ]] || exit 2
    result_file="$3"
    game="$5"
    artifact="${GF_DEVICE_ARTIFACT_ROOT:?}/$game/${GF_TEST_SOURCE_SHA:?}/android/app-debug.apk"
    mkdir -p "$(dirname "$artifact")"
    jq -n --arg package "${GF_TEST_PACKAGE:?}" \
      --arg versionName "${GF_TEST_VERSION_NAME:?}" \
      --argjson versionCode "${GF_TEST_VERSION_CODE:?}" \
      --arg certificateSha256 "${GF_TEST_DEBUG_CERTIFICATE:?}" \
      '{package:$package,versionName:$versionName,versionCode:$versionCode,
        certificateSha256:$certificateSha256,payload:"runner-produced"}' > "$artifact"
    sha="$(sha256sum "$artifact" | awk '{print $1}')"
    printf '%s  %s\n' "$sha" "$artifact" > "$artifact.sha256"
    printf '%s\n' "$artifact" > "$result_file"
    ;;
  *) exit 2 ;;
esac
RUNNER
chmod 0700 "$test_runner"

adb_sha="$(sha256sum "$sdk_root/platform-tools/adb" | awk '{print $1}')"
aapt2_sha="$(sha256sum "$build_tools/aapt2" | awk '{print $1}')"
apksigner_sha="$(sha256sum "$build_tools/apksigner" | awk '{print $1}')"
apksigner_jar_sha="$(sha256sum "$build_tools/lib/apksigner.jar" | awk '{print $1}')"
cat > "$test_config" <<EOF
default_android:
  label: Test Pixel
  availability: always_on
  agent_managed: true
  transport: wifi
  manual_wireless_debugging: false
  adb_serial: gf-test-device
  endpoint_hint: 127.0.0.1:5555
  hardware_serial: GFTEST123
  product_device: lynx
  manufacturer: Google
  model: Test Pixel
  api_level: 36
  android_sdk_root: $sdk_root
  platform_tools_revision: 37.0.1
  adb_sha256: $adb_sha
  build_tools_revision: 36.0.0
  aapt2_sha256: $aapt2_sha
  apksigner_sha256: $apksigner_sha
  apksigner_jar_sha256: $apksigner_jar_sha
  debug_signer_certificate_sha256: $debug_certificate
EOF

gf() {
  PATH="$fake_bin:$PATH" \
    GF_DEVICE_TEST_SENTINEL="$test_sentinel" \
    GF_DEVICE_CONFIG="$test_config" \
    GF_DEVICE_ARTIFACT_ROOT="$artifact_root" \
    GF_DEVICE_EVIDENCE_ROOT="$evidence_root" \
    GF_DEVICE_STATE_ROOT="$state_root" \
    GF_DEVICE_RUNNER_TOOL="$test_runner" \
    GF_TEST_ADB_LOG="$adb_log" \
    GF_TEST_SOURCE_SHA="$source_sha" \
    GF_TEST_PACKAGE="$expected_package" \
    GF_TEST_VERSION_NAME="$expected_version_name" \
    GF_TEST_VERSION_CODE="$expected_version_code" \
    GF_TEST_DEBUG_CERTIFICATE="$debug_certificate" \
    GF_TEST_INSTALLED_APK="$installed_apk" \
    GF_TEST_SEMANTIC_MARKER='One Flip Ahead game ready' \
    "$repo_root/tool/gf" "$@"
}

write_checksum() {
  local artifact="$1" sha
  sha="$(sha256sum "$artifact" | awk '{print $1}')"
  printf '%s  %s\n' "$sha" "$artifact" > "$artifact.sha256"
}

write_host_qualification() {
  local artifact="$1" receipt_sha source="${2:-$source_sha}" receipt_tmp
  receipt_sha="$(sha256sum "$artifact" | awk '{print $1}')"
  receipt_tmp="$(mktemp "$(dirname "$artifact")/.receipt.tmp.XXXXXXXX")"
  jq -n --arg sourceSha256 "$source" --arg artifactSha256 "$receipt_sha" \
    --arg artifactPath "program-pulse/$source/android/app-debug.apk" \
    --arg package "$expected_package" --arg versionName "$expected_version_name" \
    --argjson versionCode "$expected_version_code" \
    --arg debugSignerCertificateSha256 "$debug_certificate" '
      {
        schemaVersion:1,kind:"games-factory-debug-apk-host-qualification",
        producer:"gf-device-host",game:"program-pulse",sourceSha256:$sourceSha256,
        artifactPath:$artifactPath,artifactSha256:$artifactSha256,
        package:$package,versionName:$versionName,versionCode:$versionCode,
        debugSignerCertificateSha256:$debugSignerCertificateSha256,
        buildToolsRevision:"36.0.0",qualifiedAt:"2026-09-01T00:00:00Z"
      }
    ' > "$receipt_tmp"
  chmod 0444 "$receipt_tmp"
  mv -f -- "$receipt_tmp" "$artifact.receipt.json"
}

write_artifact() {
  local artifact="$1" package="$2" version_name="$3" version_code="$4" certificate="$5"
  jq -n --arg package "$package" --arg versionName "$version_name" \
    --argjson versionCode "$version_code" --arg certificateSha256 "$certificate" \
    '{package:$package,versionName:$versionName,versionCode:$versionCode,
      certificateSha256:$certificateSha256,payload:"test"}' > "$artifact"
  write_checksum "$artifact"
  write_host_qualification "$artifact"
}

# Device roles remain explicit: automated actions use default_android while an
# owner-facing review can select a separately pinned handset and shared tools.
role_config="$temporary/test-devices-with-review.yaml"
cp -- "$test_config" "$role_config"
cat >> "$role_config" <<'EOF'
review_android:
  label: Test Review Phone
  availability: on_demand
  agent_managed: true
  transport: wifi
  manual_wireless_debugging: true
  adb_serial: gf-test-review-device
  endpoint_hint: 127.0.0.1:6666
  hardware_serial: GFTEST123
  product_device: lynx
  manufacturer: Google
  model: Test Pixel
  api_level: 36
EOF
: > "$adb_log"
role_status="$(PATH="$fake_bin:$PATH" \
  GF_DEVICE_TEST_SENTINEL="$test_sentinel" \
  GF_DEVICE_CONFIG="$role_config" \
  GF_DEVICE_STATE_ROOT="$state_root" \
  GF_DEVICE_RUNNER_TOOL="$test_runner" \
  GF_TEST_ADB_LOG="$adb_log" \
  "$repo_root/tool/gf" device status review)"
grep -Fq 'device: Test Review Phone' <<<"$role_status" ||
  fail "review status did not select the configured review handset"
grep -Fq 'adb-serial: gf-test-review-device' <<<"$role_status" ||
  fail "review status did not report the configured review ADB identity"
grep -Fq -- '-s gf-test-review-device get-state' "$adb_log" ||
  fail "review status contacted the automated device instead of the review handset"

assert_fails 'test-only device overrides require GF_DEVICE_TEST_SENTINEL' \
  env -u GF_DEVICE_TEST_SENTINEL \
  GF_DEVICE_ARTIFACT_ROOT="$artifact_root" \
  "$repo_root/tool/gf" device install program-pulse --artifact /tmp/not-used.apk
assert_no_adb_mutation

ln -s -- "$artifact_root" "$temporary/artifact-root-link"
: > "$adb_log"
assert_fails 'GF_DEVICE_ARTIFACT_ROOT must be a canonical directory' \
  env GF_DEVICE_TEST_SENTINEL="$test_sentinel" \
  GF_DEVICE_CONFIG="$test_config" \
  GF_DEVICE_ARTIFACT_ROOT="$temporary/artifact-root-link" \
  GF_DEVICE_RUNNER_TOOL="$test_runner" GF_TEST_ADB_LOG="$adb_log" \
  "$repo_root/tool/gf" device install program-pulse --artifact /tmp/not-used.apk
assert_no_adb_mutation

# The supported host build path qualifies the returned bytes without touching ADB.
: > "$adb_log"
build_output="$(gf build program-pulse android)"
artifact="$artifact_root/program-pulse/$source_sha/android/app-debug.apk"
receipt="$artifact.receipt.json"
grep -Fq "artifact: $artifact" <<<"$build_output"
assert_no_adb_mutation
artifact_sha="$(sha256sum "$artifact" | awk '{print $1}')"
jq -e --arg source "$source_sha" --arg sha "$artifact_sha" \
  --arg package "$expected_package" --arg cert "$debug_certificate" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    .kind == "games-factory-debug-apk-host-qualification" and
    .producer == "gf-device-host" and .sourceSha256 == $source and
    .artifactSha256 == $sha and .package == $package and
    .versionName == $versionName and .versionCode == $versionCode and
    .debugSignerCertificateSha256 == $cert
  ' "$receipt" >/dev/null

# No session or owner confirmation is needed to independently inspect,
# reconnect, and install the exact host-qualified artifact.
install_output="$(ANDROID_SDK_ROOT="$temporary/untrusted-sdk" \
  GF_ADB_SERIAL=caller-selected-device GF_ADB_ENDPOINT=203.0.113.1:1234 \
  gf device install program-pulse --artifact "$artifact")"
grep -Fq 'installed app-debug.apk' <<<"$install_output"
[[ "$(grep -Ec '(^|[[:space:]])install([[:space:]]|$)' "$adb_log")" == 1 ]] ||
  fail "valid install did not make exactly one ADB install mutation"
grep -Fq -- '-s gf-test-device install' "$adb_log" ||
  fail "caller-selected Android SDK or ADB identity redirected the configured Pixel"
grep -Eq -- '-s gf-test-device install -r -t /tmp/games-factory-device\.[A-Za-z0-9]+/app-debug\.apk$' \
  "$adb_log" || fail "validated APK was not installed from a private immutable snapshot"
! grep -Fq -- " install -r -t $artifact" "$adb_log" ||
  fail "mutable canonical artifact was passed directly to ADB"
! grep -Eq 'uninstall|pm[[:space:]]+clear' "$adb_log" ||
  fail "valid install unexpectedly removed app data"

normal_smoke="$(GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  gf device smoke program-pulse --artifact "$artifact")"
grep -Fq 'physical-device smoke passed' <<<"$normal_smoke" ||
  fail "primary UiAutomator smoke path did not pass"

# Review is the autonomous owner-handoff primitive: it wakes the configured
# device without a credential, performs the same strict private install, proves
# the app foreground/semantic/fatal-log boundary, and retains content-bound
# evidence before returning.
: > "$adb_log"
review_output_file="$temporary/review-output.txt"
GF_TEST_INSTALL_DELAY_SECONDS=1 GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  GF_TEST_UIAUTOMATOR_NULL_ROOT=true \
  gf device review program-pulse --artifact "$artifact" > "$review_output_file" &
review_pid=$!
for _ in $(seq 1 100); do
  grep -Eq '(^|[[:space:]])install([[:space:]]|$)' "$adb_log" && break
  sleep 0.02
done
set +e
race_output="$(GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  gf device smoke program-pulse --artifact "$artifact" 2>&1)"
race_status=$?
wait "$review_pid"
review_status=$?
set -e
((review_status == 0)) || fail "device review failed during lock-race test"
((race_status != 0)) || fail "racing device smoke bypassed the retained handoff guard"
grep -Fq 'active device-review handoff blocks physical-device mutation' <<<"$race_output" ||
  fail "racing device smoke failed for the wrong reason: $race_output"
review_output="$(<"$review_output_file")"
grep -Fq 'technical-smoke-passed: true' <<< "$review_output"
grep -Fq -- '-s gf-test-device shell input keyevent WAKEUP' "$adb_log" ||
  fail "device review did not wake the always-on target"
grep -Fq -- '-s gf-test-device shell wm dismiss-keyguard' "$adb_log" ||
  fail "device review did not safely dismiss a non-secure keyguard"
grep -Fq -- '-s gf-test-device shell am start -W' "$adb_log" ||
  fail "device review did not launch the inspected package"
grep -Fq -- '-s gf-test-device forward --remove tcp:54321' "$adb_log" ||
  fail "Flutter semantics fallback did not remove its ephemeral ADB forward"
! grep -Eq 'uninstall|pm[[:space:]]+clear' "$adb_log" ||
  fail "device review unexpectedly removed app data"
handoff_relative="$(sed -n 's/^handoff-manifest: //p' <<< "$review_output")"
handoff_sha="$(sed -n 's/^handoff-manifest-sha256: //p' <<< "$review_output")"
[[ "$handoff_relative" == ".gf/evidence/program-pulse/device-review/$artifact_sha/manifests/$handoff_sha.json" &&
  "$handoff_sha" =~ ^[0-9a-f]{64}$ ]] ||
  fail "device review did not emit a canonical content-addressed handoff"
handoff="$evidence_root/${handoff_relative#.gf/evidence/}"
[[ ! -L "$handoff" && -f "$handoff" && "$(stat -c %a "$handoff")" == 444 &&
  "$(sha256sum "$handoff" | awk '{print $1}')" == "$handoff_sha" ]] ||
  fail "device-review handoff is missing, mutable, or hash-mismatched"
jq -e --arg artifactSha "$artifact_sha" --arg source "$source_sha" \
  --arg package "$expected_package" --arg certificate "$debug_certificate" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    .["$schema"] == "../../../../../../schemas/device-review-handoff.schema.json" and
    .schemaVersion == 1 and .kind == "games-factory-device-review-handoff" and
    .game == "program-pulse" and .device.label == "Test Pixel" and
    .device.adbSerial == "gf-test-device" and .device.hardwareSerial == "GFTEST123" and
    .device.productDevice == "lynx" and .device.manufacturer == "Google" and
    .device.model == "Test Pixel" and .device.apiLevel == 36 and
    .device.identityVerified == true and .artifact.sha256 == $artifactSha and
    .artifact.sourceSha256 == $source and .artifact.package == $package and
    .artifact.versionName == $versionName and
    .artifact.versionCode == $versionCode and
    .artifact.debugSignerCertificateSha256 == $certificate and
    .foregroundPackage == $package and .semanticMarker == "One Flip Ahead game ready" and
    .technicalSmokePassed == true and
    ([.evidence[].kind] | sort) ==
      ["boundedAppLog", "sanitizedUiXml", "screenshotPng"]
  ' "$handoff" >/dev/null || fail "device-review handoff fields are incomplete"
captured_at="$(jq -r .capturedAt "$handoff")"
(( $(date -u -d "$captured_at" +%s) <= $(date -u +%s) )) ||
  fail "device-review handoff timestamp is in the future"
while IFS=$'\t' read -r kind relative sha media_type; do
  [[ -n "$media_type" ]] || fail "retained $kind evidence has no media type"
  retained="$evidence_root/${relative#.gf/evidence/}"
  [[ ! -L "$retained" && -f "$retained" && "$(stat -c %a "$retained")" == 444 &&
    "$(sha256sum "$retained" | awk '{print $1}')" == "$sha" ]] ||
    fail "retained $kind evidence is missing, mutable, or hash-mismatched"
done < <(jq -r '.evidence[] | [.kind,.path,.sha256,.mediaType] | @tsv' "$handoff")
ui_relative="$(jq -r '.evidence[] | select(.kind == "sanitizedUiXml") | .path' "$handoff")"
screenshot_relative="$(jq -r '.evidence[] | select(.kind == "screenshotPng") | .path' "$handoff")"
log_relative="$(jq -r '.evidence[] | select(.kind == "boundedAppLog") | .path' "$handoff")"
ui_evidence="$evidence_root/${ui_relative#.gf/evidence/}"
screenshot_evidence="$evidence_root/${screenshot_relative#.gf/evidence/}"
log_evidence="$evidence_root/${log_relative#.gf/evidence/}"
grep -Fq 'source="flutter-vm-service"' "$ui_evidence" ||
  fail "UiAutomator null-root fallback did not retain its truthful semantics source"
grep -Fq 'semantic-text-redacted="true"' "$ui_evidence" ||
  fail "Flutter semantics fallback evidence was not marked redacted"
! grep -Fq 'private tester text' "$ui_evidence" ||
  fail "sanitized UI evidence retained private tester text"
! grep -Fq 'One Flip Ahead game ready' "$ui_evidence" ||
  fail "sanitized Flutter semantics evidence retained the marker text"
[[ "$(od -An -tx1 -N8 "$screenshot_evidence" | tr -d ' \n')" == 89504e470d0a1a0a ]] ||
  fail "retained screenshot is not a PNG"
grep -Fq -- 'exec-out screencap -p -d 4630946324137792660' "$adb_log" ||
  fail "device review did not select the active display for screenshot capture"
[[ "$(stat -c %s "$log_evidence")" -le 262144 ]] ||
  fail "retained application log is not bounded"

# The retained review activates a persistent, content-bound guard. It closes
# the gap after the device flock is released: no later install, smoke, or new
# review can replace what the owner is evaluating.
active_guard="$state_root/active-handoff.json"
[[ ! -L "$active_guard" && -f "$active_guard" &&
  "$(stat -c %a "$active_guard")" == 444 &&
  "$(stat -c %h "$active_guard")" == 1 ]] ||
  fail "device review did not create a safe active-handoff guard"
jq -e --arg manifest "$handoff_relative" --arg sha "$handoff_sha" \
  --arg artifactSha "$artifact_sha" '
    .["$schema"] == "../../schemas/device-review-active-guard.schema.json" and
    .schemaVersion == 1 and
    .kind == "games-factory-active-device-review-handoff" and
    .game == "program-pulse" and
    .handoffManifest == {path:$manifest,sha256:$sha} and
    .artifact.sha256 == $artifactSha and .device.hardwareSerial == "GFTEST123"
  ' "$active_guard" >/dev/null || fail "active-handoff guard binding is incomplete"

for guarded_action in install smoke review; do
  : > "$adb_log"
  assert_fails 'active device-review handoff blocks physical-device mutation' \
    gf device "$guarded_action" program-pulse --artifact "$artifact"
  assert_no_adb_mutation
done

: > "$adb_log"
verify_output="$(gf device handoff verify program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha")"
jq -e --arg manifest "$handoff_relative" --arg sha "$handoff_sha" \
  '.verified == true and .guardActive == true and
   .handoffManifest == $manifest and .handoffManifestSha256 == $sha and
   (.verificationReceipt | type == "string") and
   (.verificationReceiptSha256 | test("^[0-9a-f]{64}$"))' \
  <<<"$verify_output" >/dev/null || fail "active handoff verify result is incomplete"
assert_no_adb_mutation

wrong_handoff_sha="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
: > "$adb_log"
assert_fails 'requested manifest SHA-256' \
  gf device handoff verify program-pulse \
    --manifest "$handoff_relative" --sha256 "$wrong_handoff_sha"
assert_no_adb_mutation
: > "$adb_log"
assert_fails 'requested manifest' \
  gf device handoff verify program-pulse \
    --manifest ".gf/evidence/program-pulse/device-review/$artifact_sha/manifests/$wrong_handoff_sha.json" \
    --sha256 "$wrong_handoff_sha"
assert_no_adb_mutation

# A guard cannot be discarded while the reviewed bytes are still installed.
: > "$adb_log"
assert_fails 'still matches the active handoff' \
  gf device handoff discard program-pulse --manifest "$handoff_relative" \
    --sha256 "$handoff_sha" --reason installed-apk-drift
[[ -f "$active_guard" ]] || fail "rejected discard cleared the active guard"
assert_no_adb_mutation

# Out-of-band replacement is detected from the exact installed base.apk. The
# bounded discard path archives why the guard was cleared without deleting any
# review evidence, then supports exact idempotent recovery.
cp -- "$installed_apk" "$temporary/installed-reviewed.saved"
jq '.payload = "out-of-band replacement"' "$installed_apk" > "$temporary/replacement.apk"
mv -f -- "$temporary/replacement.apk" "$installed_apk"
: > "$adb_log"
assert_fails 'installed APK bytes do not match' \
  gf device handoff verify program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha"
[[ -f "$active_guard" ]] || fail "failed live verification cleared the active guard"
discard_output="$(gf device handoff discard program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha" \
  --reason installed-apk-drift)"
discard_receipt="$(jq -r .discardReceipt <<<"$discard_output")"
discard_receipt_sha="$(jq -r .discardReceiptSha256 <<<"$discard_output")"
[[ ! -e "$active_guard" && -f "$discard_receipt" && ! -L "$discard_receipt" &&
  "$(stat -c %a "$discard_receipt")" == 444 &&
  "$(sha256sum "$discard_receipt" | awk '{print $1}')" == "$discard_receipt_sha" ]] ||
  fail "confirmed APK drift did not archive and clear the exact guard"
jq -e --arg manifest "$handoff_relative" --arg sha "$handoff_sha" \
  '.reason == "installed-apk-drift" and
   .observedInstalledArtifact.status == "sha256-mismatch" and
   .observedInstalledArtifact.sha256 != .artifact.sha256 and
   .handoffManifest == {path:$manifest,sha256:$sha}' \
  "$discard_receipt" >/dev/null || fail "discard receipt does not prove APK drift"
discard_retry="$(gf device handoff discard program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha" \
  --reason installed-apk-drift)"
jq -e '.discarded == true and .idempotent == true' <<<"$discard_retry" >/dev/null ||
  fail "exact discard retry was not idempotent"
mv -f -- "$temporary/installed-reviewed.saved" "$installed_apk"

# A fresh successful review creates a new active guard. Consumption is allowed
# only after an immutable owner disposition is present in the committed release
# state, and it retains a content-addressed audit receipt.
sleep 1
review_output="$(GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  GF_TEST_UIAUTOMATOR_NULL_ROOT=true \
  gf device review program-pulse --artifact "$artifact")"
handoff_relative="$(sed -n 's/^handoff-manifest: //p' <<< "$review_output")"
handoff_sha="$(sed -n 's/^handoff-manifest-sha256: //p' <<< "$review_output")"
handoff="$evidence_root/${handoff_relative#.gf/evidence/}"
[[ -f "$active_guard" ]] || fail "fresh review did not reactivate the handoff guard"
precommit_verify_output="$(gf device handoff verify program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha")"
precommit_verification="$(jq -r .verificationReceipt <<<"$precommit_verify_output")"
precommit_verification_sha="$(jq -r .verificationReceiptSha256 <<<"$precommit_verify_output")"
[[ -f "$precommit_verification" && "$(stat -c %a "$precommit_verification")" == 444 &&
  "$(sha256sum "$precommit_verification" | awk '{print $1}')" == "$precommit_verification_sha" ]] ||
  fail "precommit live verification receipt is missing or mutable"
: > "$adb_log"
existing_verify_output="$(gf device handoff verify-existing program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha")"
jq -e --arg receipt "$precommit_verification" --arg sha "$precommit_verification_sha" '
  .verified == true and .reused == true and .guardActive == true and
  .verificationReceipt == $receipt and .verificationReceiptSha256 == $sha
' <<<"$existing_verify_output" >/dev/null ||
  fail "existing handoff verification was not reused exactly"
assert_no_adb_mutation

decision_draft="$temporary/disposition-draft.json"
contract_json="$(jq -nc --arg package "$expected_package" \
  '{active:true,package:$package,authorizedThrough:"CLOSED_TEST_STARTED",
    allowedTracks:["internal","closed"],allowedActions:["closed-test"]}')"
contract_sha="$(jq -S -c . <<<"$contract_json" | sha256sum | awk '{print $1}')"
jq -n --arg manifest "$handoff_relative" --arg manifestSha "$handoff_sha" \
  --arg artifactPath ".gf/artifacts/program-pulse/$source_sha/android/app-debug.apk" \
  --arg artifactSha "$artifact_sha" --arg sourceSha "$source_sha" \
  --arg package "$expected_package" --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" --arg contractSha "$contract_sha" '
    {schemaVersion:1,kind:"prototype-disposition",game:"program-pulse",
     recordedVersion:$versionName,provenance:"native",outcome:"GO",
     binding:{contractSha256:$contractSha,
       deviceReview:{evidence:[{path:$manifest,sha256:$manifestSha}]},
       reviewedArtifact:{kind:"debug-apk",path:$artifactPath,sha256:$artifactSha,
         sourceSha256:$sourceSha,package:$package,versionName:$versionName,
         versionCode:$versionCode}}}
  ' > "$decision_draft"
decision_sha="$(sha256sum "$decision_draft" | awk '{print $1}')"
decision_relative="games/program-pulse/docs/releases/$expected_version_name/evidence/decisions/$decision_sha.json"
decision="$temporary/$decision_relative"
state_relative="games/program-pulse/docs/releases/$expected_version_name/release-state.json"
release_state="$temporary/$state_relative"
mkdir -p "$(dirname "$decision")"
cp -- "$decision_draft" "$decision"
chmod 0444 "$decision"
mkdir -p "$(dirname "$release_state")"
# Verification alone is not authority to clear the guard. Until the exact
# disposition receipt is present in the committed release state, consume fails
# closed and leaves both the guard and its live-verification pointer intact.
jq -S -n --arg package "$expected_package" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    {schemaVersion:2,game:"program-pulse",versionName:$versionName,versionCode:$versionCode,
     state:"PROTOTYPE_READY",automationContract:{active:false,package:$package},
     currentHumanDecision:null,candidate:null,
     evidence:{prototypeDisposition:null,candidateReview:null}}
  ' > "$release_state"
git -C "$temporary" add -- "$decision_relative" "$state_relative"
git -C "$temporary" commit -qm 'test: commit pending prototype disposition'
: > "$adb_log"
assert_fails 'release state does not contain the committed active-handoff disposition' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" && -f "$state_root/active-verification.json" ]] ||
  fail "uncommitted disposition consume cleared its guard or verification proof"
assert_no_adb_mutation

bad_contract_json="$(jq -nc --arg package "$expected_package" \
  '{active:true,package:$package,authorizedThrough:"PRODUCTION",
    allowedTracks:["production"],allowedActions:["publish-production"]}')"
jq -S -n --arg decision "$decision_relative" --arg decisionSha "$decision_sha" \
  --argjson contract "$bad_contract_json" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    {schemaVersion:2,game:"program-pulse",versionName:$versionName,versionCode:$versionCode,
     state:"PROTOTYPE_ACCEPTED",currentHumanDecision:null,
     automationContract:$contract,candidate:null,
     evidence:{prototypeDisposition:{path:$decision,sha256:$decisionSha},
       candidateReview:null}}
  ' > "$release_state"
git -C "$temporary" add -- "$state_relative"
git -C "$temporary" commit -qm 'test: commit mismatched automation contract'
: > "$adb_log"
assert_fails 'does not bind the exact committed automation contract' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" ]] || fail "mismatched committed contract cleared the device guard"
assert_no_adb_mutation

jq -S -n --arg decision "$decision_relative" --arg decisionSha "$decision_sha" \
  --argjson contract "$contract_json" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    {schemaVersion:2,game:"program-pulse",versionName:$versionName,versionCode:$versionCode,
     state:"MVP_FROZEN",currentHumanDecision:null,
     automationContract:$contract,candidate:null,
     evidence:{prototypeDisposition:{path:$decision,sha256:$decisionSha},
       candidateReview:null}}
  ' > "$release_state"
git -C "$temporary" add -- "$state_relative"
git -C "$temporary" commit -qm 'test: commit premature lifecycle state'
: > "$adb_log"
assert_fails 'has not committed the exact prototype-accepted release state' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" ]] || fail "premature committed lifecycle cleared the device guard"
assert_no_adb_mutation

jq -S -n --arg decision "$decision_relative" --arg decisionSha "$decision_sha" \
  --argjson contract "$contract_json" \
  --arg versionName "$expected_version_name" \
  --argjson versionCode "$expected_version_code" '
    {schemaVersion:2,game:"program-pulse",versionName:$versionName,versionCode:$versionCode,
     state:"PROTOTYPE_ACCEPTED",currentHumanDecision:null,
     automationContract:$contract,candidate:null,
     evidence:{prototypeDisposition:{path:$decision,sha256:$decisionSha},
       candidateReview:null}}
  ' > "$release_state"
git -C "$temporary" add -- "$state_relative"
git -C "$temporary" commit -qm 'test: commit prototype disposition'

# Public consume authority comes from the committed release transaction, not
# merely from plausible JSON in the working tree or index.
mv -f -- "$temporary/.git" "$temporary/.git.saved"
: > "$adb_log"
assert_fails 'device handoff authority root is not a Git worktree' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" ]] || fail "non-Git fixture cleared the device guard"
assert_no_adb_mutation
mv -f -- "$temporary/.git.saved" "$temporary/.git"

cp -- "$release_state" "$temporary/committed-release-state.saved"
jq '.automationContract.package = "dev.gamesfactory.uncommitted"' \
  "$release_state" > "$temporary/uncommitted-release-state.json"
mv -f -- "$temporary/uncommitted-release-state.json" "$release_state"
: > "$adb_log"
assert_fails 'release state must be tracked and unchanged from HEAD' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" ]] || fail "uncommitted release state cleared the device guard"
assert_no_adb_mutation
mv -f -- "$temporary/committed-release-state.saved" "$release_state"

git -C "$temporary" rm --cached -q -- "$decision_relative"
: > "$adb_log"
assert_fails 'disposition decision is not tracked exactly once' \
  gf device handoff consume program-pulse \
    --manifest "$handoff_relative" --sha256 "$handoff_sha" \
    --decision "$decision" --decision-sha256 "$decision_sha" \
    --state "$release_state"
[[ -f "$active_guard" ]] || fail "untracked disposition decision cleared the device guard"
assert_no_adb_mutation
git -C "$temporary" add -- "$decision_relative"

# A manual phone change after the state commit cannot retroactively invalidate
# the exact owner feedback. Consume uses the retained precommit live proof and
# committed state; it does not strand the historical guard on new phone state.
cp -- "$installed_apk" "$temporary/pre-consume-installed.saved"
jq '.payload = "changed after disposition commit"' "$installed_apk" > \
  "$temporary/post-decision.apk"
mv -f -- "$temporary/post-decision.apk" "$installed_apk"
consume_output="$(gf device handoff consume program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha" \
  --decision "$decision" --decision-sha256 "$decision_sha" \
  --state "$release_state")"
consumption_receipt="$(jq -r .consumptionReceipt <<<"$consume_output")"
consumption_receipt_sha="$(jq -r .consumptionReceiptSha256 <<<"$consume_output")"
[[ ! -e "$active_guard" && -f "$consumption_receipt" &&
  "$(stat -c %a "$consumption_receipt")" == 444 &&
  "$(sha256sum "$consumption_receipt" | awk '{print $1}')" == "$consumption_receipt_sha" ]] ||
  fail "committed disposition did not consume the exact active guard"
jq -e --arg manifest "$handoff_relative" --arg manifestSha "$handoff_sha" \
  --arg decision "$decision_relative" --arg decisionSha "$decision_sha" '
    .kind == "games-factory-consumed-device-review-handoff" and .outcome == "GO" and
    .handoffManifest == {path:$manifest,sha256:$manifestSha} and
    .dispositionDecision == {path:$decision,sha256:$decisionSha} and
    (.authorityGitCommit | test("^[0-9a-f]{40}$")) and
    (.decisionGitBlob | test("^[0-9a-f]{40}$")) and
    (.releaseStateGitBlob | test("^[0-9a-f]{40}$")) and
    (.liveVerification.path | startswith(".gf/device/verifications/")) and
    (.liveVerification.sha256 | test("^[0-9a-f]{64}$"))
  ' "$consumption_receipt" >/dev/null ||
  fail "consumption receipt does not bind the handoff and decision"
# Once the immutable consumption transaction exists, its exact retry validates
# the recorded authority commit/blobs and is not stranded by later worktree
# edits to the mutable release-state checkout.
cp -- "$release_state" "$temporary/post-consume-release-state.saved"
jq '.state = "CLOSED_TEST_STARTED"' "$release_state" > \
  "$temporary/post-consume-release-state.json"
mv -f -- "$temporary/post-consume-release-state.json" "$release_state"
consume_retry="$(gf device handoff consume program-pulse \
  --manifest "$handoff_relative" --sha256 "$handoff_sha" \
  --decision "$decision" --decision-sha256 "$decision_sha" \
  --state "$release_state")"
jq -e '.consumed == true and .idempotent == true' <<<"$consume_retry" >/dev/null ||
  fail "exact handoff consume retry was not idempotent"
mv -f -- "$temporary/post-consume-release-state.saved" "$release_state"
mv -f -- "$temporary/pre-consume-installed.saved" "$installed_apk"

# An artifact or hardware-identity rejection happens before wake/install/launch
# and cannot create or replace review evidence.
evidence_file_count="$(find "$evidence_root" -type f | wc -l | tr -d ' ')"
cp -- "$artifact" "$temporary/review-artifact.saved"
printf '%s\n' tampered >> "$artifact"
: > "$adb_log"
assert_fails 'device artifact checksum failed' \
  gf device review program-pulse --artifact "$artifact"
assert_no_review_mutation
[[ "$(find "$evidence_root" -type f | wc -l | tr -d ' ')" == "$evidence_file_count" ]] ||
  fail "rejected review changed retained evidence"
mv -f -- "$temporary/review-artifact.saved" "$artifact"

: > "$adb_log"
GF_TEST_DEVICE_HARDWARE_SERIAL=wrong-device \
  assert_fails 'connected Android device identity mismatch for ro.serialno' \
  gf device review program-pulse --artifact "$artifact"
assert_no_review_mutation
[[ "$(find "$evidence_root" -type f | wc -l | tr -d ' ')" == "$evidence_file_count" ]] ||
  fail "wrong-device review changed retained evidence"

# A secure keyguard is exceptional HUMAN_ASSIST. The tool never supplies a PIN,
# changes lock settings, uninstalls, or clears application data.
: > "$adb_log"
GF_TEST_SECURE_LOCK=true GF_DEVICE_SMOKE_TIMEOUT_SECONDS=1 \
  assert_fails 'HUMAN_ASSIST: the Pixel keyguard still blocks the prepared build' \
  gf device review program-pulse --artifact "$artifact"
grep -Fq 'shell wm dismiss-keyguard' "$adb_log" ||
  fail "secure-lock failure skipped the safe bounded dismiss attempt"
! grep -Eq 'uninstall|pm[[:space:]]+clear|locksettings' "$adb_log" ||
  fail "secure-lock recovery attempted a destructive or credentialed fallback"
[[ "$(find "$evidence_root" -type f | wc -l | tr -d ' ')" == "$evidence_file_count" ]] ||
  fail "secure-lock failure changed retained evidence"

# Content-addressed replay fails closed if an evidence file was modified or
# replaced with a symlink, even though the artifact and device remain valid.
cp -- "$ui_evidence" "$temporary/ui-evidence.saved"
chmod 0644 "$ui_evidence"
printf '%s\n' tampered >> "$ui_evidence"
: > "$adb_log"
assert_fails 'device-review evidence is not an immutable canonical file' \
  env PATH="$fake_bin:$PATH" GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  GF_TEST_UIAUTOMATOR_NULL_ROOT=true \
  GF_DEVICE_TEST_SENTINEL="$test_sentinel" GF_DEVICE_CONFIG="$test_config" \
  GF_DEVICE_ARTIFACT_ROOT="$artifact_root" GF_DEVICE_EVIDENCE_ROOT="$evidence_root" \
  GF_DEVICE_STATE_ROOT="$state_root" \
  GF_DEVICE_RUNNER_TOOL="$test_runner" GF_TEST_ADB_LOG="$adb_log" \
  GF_TEST_SOURCE_SHA="$source_sha" GF_TEST_PACKAGE="$expected_package" \
  GF_TEST_VERSION_NAME="$expected_version_name" GF_TEST_VERSION_CODE="$expected_version_code" \
  GF_TEST_DEBUG_CERTIFICATE="$debug_certificate" \
  GF_TEST_INSTALLED_APK="$installed_apk" \
  GF_TEST_SEMANTIC_MARKER='One Flip Ahead game ready' \
  "$repo_root/tool/gf" device review program-pulse --artifact "$artifact"
rm -f -- "$ui_evidence"
cp -- "$temporary/ui-evidence.saved" "$ui_evidence"
chmod 0444 "$ui_evidence"

cp -- "$screenshot_evidence" "$temporary/screenshot-evidence.saved"
rm -f -- "$screenshot_evidence"
ln -s -- "$temporary/screenshot-evidence.saved" "$screenshot_evidence"
: > "$adb_log"
assert_fails 'device-review evidence is not an immutable canonical file' \
  env PATH="$fake_bin:$PATH" GF_DEVICE_SMOKE_TIMEOUT_SECONDS=2 \
  GF_TEST_UIAUTOMATOR_NULL_ROOT=true \
  GF_DEVICE_TEST_SENTINEL="$test_sentinel" GF_DEVICE_CONFIG="$test_config" \
  GF_DEVICE_ARTIFACT_ROOT="$artifact_root" GF_DEVICE_EVIDENCE_ROOT="$evidence_root" \
  GF_DEVICE_STATE_ROOT="$state_root" \
  GF_DEVICE_RUNNER_TOOL="$test_runner" GF_TEST_ADB_LOG="$adb_log" \
  GF_TEST_SOURCE_SHA="$source_sha" GF_TEST_PACKAGE="$expected_package" \
  GF_TEST_VERSION_NAME="$expected_version_name" GF_TEST_VERSION_CODE="$expected_version_code" \
  GF_TEST_DEBUG_CERTIFICATE="$debug_certificate" \
  GF_TEST_INSTALLED_APK="$installed_apk" \
  GF_TEST_SEMANTIC_MARKER='One Flip Ahead game ready' \
  "$repo_root/tool/gf" device review program-pulse --artifact "$artifact"
rm -f -- "$screenshot_evidence"
cp -- "$temporary/screenshot-evidence.saved" "$screenshot_evidence"
chmod 0444 "$screenshot_evidence"

run_rejected_artifact() {
  local expected="$1"
  : > "$adb_log"
  assert_fails "$expected" gf device install program-pulse --artifact "$artifact"
  assert_no_adb_mutation
}

write_artifact "$artifact" wrong.package "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"
run_rejected_artifact 'device APK package mismatch'

write_artifact "$artifact" "$expected_package" 9.9.9 \
  "$expected_version_code" "$debug_certificate"
run_rejected_artifact 'device APK version mismatch'

write_artifact "$artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
run_rejected_artifact 'device APK signer certificate does not match'

write_artifact "$artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"
printf '%s\n' tampered >> "$artifact"
run_rejected_artifact 'device artifact checksum failed'

write_artifact "$artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"
jq '.artifactSha256 = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"' \
  "$receipt" > "$temporary/tampered-receipt.json"
chmod 0444 "$temporary/tampered-receipt.json"
mv -f -- "$temporary/tampered-receipt.json" "$receipt"
run_rejected_artifact 'host qualification does not bind'
write_artifact "$artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"

future_qualification="$(date -u -d '+120 seconds' +%Y-%m-%dT%H:%M:%SZ)"
jq --arg future "$future_qualification" '.qualifiedAt = $future' \
  "$receipt" > "$temporary/future-receipt.json"
chmod 0444 "$temporary/future-receipt.json"
mv -f -- "$temporary/future-receipt.json" "$receipt"
run_rejected_artifact 'host qualification must not be future-dated'
write_artifact "$artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"

stale_source="0000000000000000000000000000000000000000000000000000000000000000"
stale_artifact="$artifact_root/program-pulse/$stale_source/android/app-debug.apk"
mkdir -p "$(dirname "$stale_artifact")"
write_artifact "$stale_artifact" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"
mv -f -- "$artifact" "$temporary/current-artifact.saved"
mv -f -- "$artifact.sha256" "$temporary/current-checksum.saved"
mv -f -- "$receipt" "$temporary/current-receipt.saved"
artifact="$stale_artifact"
run_rejected_artifact 'does not match current source'
artifact="$artifact_root/program-pulse/$source_sha/android/app-debug.apk"
mv -f -- "$temporary/current-artifact.saved" "$artifact"
mv -f -- "$temporary/current-checksum.saved" "$artifact.sha256"
mv -f -- "$temporary/current-receipt.saved" "$receipt"

outside="$temporary/outside.apk"
write_artifact "$outside" "$expected_package" "$expected_version_name" \
  "$expected_version_code" "$debug_certificate"
: > "$adb_log"
assert_fails 'device artifacts must be under the configured artifact root' \
  gf device install program-pulse --artifact "$outside"
assert_no_adb_mutation

mv -f -- "$artifact" "$temporary/artifact-target.apk"
ln -s -- "$temporary/artifact-target.apk" "$artifact"
: > "$adb_log"
assert_fails 'device artifact path must be absolute, canonical, and non-symlinked' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation
rm -f -- "$artifact"
mv -f -- "$temporary/artifact-target.apk" "$artifact"

cp -- "$build_tools/aapt2" "$temporary/aapt2.saved"
printf '%s\n' '# tampered' >> "$build_tools/aapt2"
: > "$adb_log"
assert_fails 'pinned aapt2 checksum does not match' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation
mv -f -- "$temporary/aapt2.saved" "$build_tools/aapt2"
chmod 0700 "$build_tools/aapt2"

: > "$adb_log"
GF_TEST_DEVICE_OFFLINE=true \
  assert_fails 'configured agent-managed Android device is offline' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation

: > "$adb_log"
GF_TEST_DEVICE_UNAUTHORIZED=true \
  assert_fails 'HUMAN_ASSIST: the configured Android device has lost ADB trust' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation

: > "$adb_log"
GF_TEST_STALE_SERIAL=true GF_TEST_ROTATED_MDNS=true \
  GF_TEST_DEVICE_HARDWARE_SERIAL=another-device \
  assert_fails 'connected Android device identity mismatch for ro.serialno' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation

: > "$adb_log"
GF_TEST_STALE_SERIAL=true GF_TEST_ROTATED_MDNS=true \
  GF_TEST_DEVICE_PROPERTY_UNAVAILABLE=ro.serialno \
  assert_fails 'connected Android device identity mismatch for ro.serialno: expected GFTEST123, found unavailable' \
  gf device install program-pulse --artifact "$artifact"
assert_no_adb_mutation

# A changed mDNS suffix/port remains autonomous, but only after the newly
# discovered endpoint proves the same pinned hardware identity.
: > "$adb_log"
rotated_output="$(GF_TEST_STALE_SERIAL=true GF_TEST_ROTATED_MDNS=true \
  gf device install program-pulse --artifact "$artifact")"
grep -Fq 'installed app-debug.apk' <<<"$rotated_output"
grep -Fq -- '-s 127.0.0.1:6666 install' "$adb_log" ||
  fail "rotated mDNS endpoint was not used after pinned identity verification"
[[ "$(grep -Ec '(^|[[:space:]])install([[:space:]]|$)' "$adb_log")" == 1 ]] ||
  fail "rotated mDNS reconnect made an unexpected number of install mutations"

: > "$adb_log"
assert_fails 'automatic uninstall is disabled' \
  env GF_TEST_INSTALL_FAILURE=true \
  GF_DEVICE_TEST_SENTINEL="$test_sentinel" \
  GF_DEVICE_CONFIG="$test_config" \
  GF_DEVICE_ARTIFACT_ROOT="$artifact_root" \
  GF_DEVICE_STATE_ROOT="$state_root" \
  GF_DEVICE_RUNNER_TOOL="$test_runner" \
  GF_TEST_ADB_LOG="$adb_log" GF_TEST_SOURCE_SHA="$source_sha" \
  GF_TEST_INSTALLED_APK="$installed_apk" \
  "$repo_root/tool/gf" device install program-pulse --artifact "$artifact"
[[ "$(grep -Ec '(^|[[:space:]])install([[:space:]]|$)' "$adb_log")" == 1 ]] ||
  fail "incompatible install was attempted more than once"
! grep -Eq 'uninstall|pm[[:space:]]+clear' "$adb_log" ||
  fail "incompatible install triggered destructive fallback"

assert_fails 'device requires status, install, review, smoke, or handoff' gf device session

echo "gf always-on device and host-qualified debug-artifact tests passed"
