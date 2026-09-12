#!/usr/bin/env bash
set -euo pipefail

program_root=/opt/games-factory-runtime
input_root=/work/input
output_root=/work/output
home_root=/work/home
avd_root=/work/avd
emulator_pid=""
adb=""
live_logcat_pid=""
live_logcat_file=/work/live-logcat.txt

fail() {
  echo "runtime smoke error: $*" >&2
  # The orchestrator retains Job logs before deleting a failed Pod. Capture
  # diagnostics while ADB and the emulator are still available to that log.
  if [[ -n "$adb" && -x "$adb" ]]; then
    timeout 10s "$adb" logcat -d -b crash -t 200 >&2 2>/dev/null || true
  fi
  if [[ -f /work/emulator.log ]]; then
    tail -80 /work/emulator.log >&2 || true
  fi
  if [[ -n "${live_logcat_file:-}" && -s "$live_logcat_file" ]]; then
    tail -160 "$live_logcat_file" >&2 || true
  fi
  exit 1
}

cleanup() {
  if [[ "$live_logcat_pid" =~ ^[0-9]+$ ]]; then
    kill -TERM "$live_logcat_pid" >/dev/null 2>&1 || true
    wait "$live_logcat_pid" >/dev/null 2>&1 || true
  fi
  if [[ -n "$adb" && -x "$adb" ]]; then
    "$adb" emu kill >/dev/null 2>&1 || true
    "$adb" kill-server >/dev/null 2>&1 || true
  fi
  if [[ "$emulator_pid" =~ ^[0-9]+$ ]]; then
    kill -TERM "$emulator_pid" >/dev/null 2>&1 || true
    wait "$emulator_pid" >/dev/null 2>&1 || true
  fi
  find "$home_root" "$avd_root" -type f \
    \( -name adbkey -o -name 'adbkey.*' \) -delete 2>/dev/null || true
  rm -rf -- "$home_root" "$avd_root"
}
trap cleanup EXIT INT TERM

[[ -c /dev/kvm && -r /dev/kvm && -w /dev/kvm ]] ||
  fail "/dev/kvm is unavailable"
for command_name in cp find jq sha256sum tar unzip; do
  command -v "$command_name" >/dev/null 2>&1 ||
    fail "$command_name is unavailable in the pinned runtime image"
done

for ((attempt = 0; attempt < 180; attempt++)); do
  [[ -f "$input_root/ready" ]] && break
  sleep 1
done
[[ -f "$input_root/ready" ]] || fail "runtime input was not provided before timeout"
for input in contract.json request.json runtime.apk runtime.apk.sha256; do
  [[ -s "$input_root/$input" ]] || fail "missing runtime input: $input"
done
cmp -s "$program_root/runtime-16k.json" "$input_root/contract.json" ||
  fail "input contract differs from the mounted repository contract"

contract="$input_root/contract.json"
request="$input_root/request.json"
scenario_contract="$program_root/runtime-16k-scenarios.json"
[[ -s "$scenario_contract" ]] || fail "runtime scenario contract is missing"
cache_contract_sha="$(sha256sum "$contract" | awk '{print $1}')"
apk_sha="$(sha256sum "$input_root/runtime.apk" | awk '{print $1}')"
recorded_apk_sha="$(awk 'NR == 1 {print $1}' "$input_root/runtime.apk.sha256")"
[[ "$cache_contract_sha" =~ ^[0-9a-f]{64}$ && "$apk_sha" =~ ^[0-9a-f]{64}$ &&
  "$apk_sha" == "$recorded_apk_sha" ]] || fail "runtime APK checksum failed"

jq -e \
  --arg cacheContract "$cache_contract_sha" \
  --arg apk "$apk_sha" '
    .schemaVersion == 1 and
    (.game | test("^[a-z0-9-]+$")) and
    (.package | test("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+$")) and
    (.semanticMarker | test("^[A-Za-z0-9 .:_-]{1,200}$")) and
    (.sourceKind == "signed-aab-derived-apk" or
      .sourceKind == "play-generated-apk") and
    (.sourceArtifactSha256 | test("^[0-9a-f]{64}$")) and
    (.sourceAabSha256 | test("^[0-9a-f]{64}$")) and
    (.aabSha256 | test("^[0-9a-f]{64}$")) and
    .aabSha256 == .sourceAabSha256 and
    .apkSha256 == $apk and
    (.contractSha256 | test("^[0-9a-f]{64}$")) and
    .cacheContractSha256 == $cacheContract and
    (.scenarioSha256 | test("^[0-9a-f]{64}$")) and
    (.scenarioVersion | type == "number" and . >= 1 and floor == .) and
    .scenarioCoverage == "launch-play-result-replay" and
    (.scenarioStepCount | type == "number" and . >= 1 and . <= 20) and
    (.versionName | type == "string" and length > 0) and
    (.versionCode | type == "number" and . >= 1)
  ' "$request" >/dev/null || fail "invalid runtime request"

game="$(jq -r .game "$request")"
scenario="$(jq -cS --arg game "$game" '.scenarios[$game] // empty' \
  "$scenario_contract")"
[[ -n "$scenario" ]] || fail "no mounted runtime scenario for $game"
scenario_sha="$(printf '%s' "$scenario" | sha256sum | awk '{print $1}')"
jq -e --arg sha "$scenario_sha" --argjson scenario "$scenario" '
  .scenarioSha256 == $sha and
  .scenarioVersion == $scenario.version and
  .scenarioCoverage == $scenario.coverage and
  .scenarioStepCount == ($scenario.steps | length)
' "$request" >/dev/null || fail "runtime request does not bind the mounted scenario"

runtime_root="/cache/runtime/$cache_contract_sha"
cache_sdk="$runtime_root/sdk"
jq -e --arg checksum "$cache_contract_sha" \
  '.cacheReady == true and .cacheContractSha256 == $checksum' \
  "$runtime_root/bootstrap-receipt.json" >/dev/null ||
  fail "the checksum-pinned runtime cache is not ready"
while IFS=$'\t' read -r path expected; do
  [[ "$path" =~ ^[A-Za-z0-9._/-]+$ && "$path" != /* &&
    "$path" != *../* && "$expected" =~ ^[0-9a-f]{64}$ ]] ||
    fail "unsafe installed-file entry in the runtime contract"
  [[ -f "$cache_sdk/$path" ]] || fail "cached runtime file is missing: $path"
  [[ "$(sha256sum "$cache_sdk/$path" | awk '{print $1}')" == "$expected" ]] ||
    fail "cached runtime checksum failed: $path"
done < <(jq -r '.installedFiles[] | [.path, .sha256] | @tsv' "$contract")

write_runtime_avd() {
  local system_image="$1" avd_dir="$avd_root/gf16k.avd"
  [[ -d "$system_image" && "$system_image" == "$cache_sdk/system-images/"* ]] ||
    fail "unsafe runtime system-image path"
  mkdir -p "$avd_dir"
  printf 'avd.ini.encoding=UTF-8\npath=%s\ntarget=android-35\n' "$avd_dir" \
    > "$avd_root/gf16k.ini"
  printf '%s\n' \
    'AvdId=gf16k' \
    'avd.ini.displayname=gf16k' \
    'avd.ini.encoding=UTF-8' \
    'abi.type=x86_64' \
    'hw.cpu.arch=x86_64' \
    'hw.cpu.ncore=2' \
    'hw.ramSize=3072' \
    'hw.lcd.width=1080' \
    'hw.lcd.height=2400' \
    'hw.lcd.density=420' \
    "image.sysdir.1=$system_image/" \
    'tag.id=google_apis' \
    'tag.display=Google APIs' \
    'disk.dataPartition.size=6G' \
    'hw.gpu.enabled=yes' \
    'hw.gpu.mode=auto' > "$avd_dir/config.ini"
  printf 'avd=gf16k\nmode=pinned-direct-images\nacceleration=kvm-required\n' \
    > "$output_root/avd-create.txt"
}

rm -rf -- "$output_root" "$home_root" "$avd_root"
mkdir -p "$output_root" "$home_root/.android" "$avd_root"
system_image="$cache_sdk/system-images/android-35/google_apis_ps16k/x86_64"
zipalign="$cache_sdk/build-tools/36.0.0/zipalign"
adb="$cache_sdk/platform-tools/adb"
emulator="$cache_sdk/emulator/emulator"
[[ -x "$zipalign" && -x "$adb" && -x "$emulator" ]] ||
  fail "the pinned runtime executable set is incomplete"
"$zipalign" -c -P 16 -v 4 "$input_root/runtime.apk" \
  > "$output_root/zipalign.txt"

write_runtime_avd "$system_image"
export ANDROID_HOME="$cache_sdk"
export ANDROID_SDK_ROOT="$cache_sdk"
export ANDROID_AVD_HOME="$avd_root"
export HOME="$home_root"
export ADB_VENDOR_KEYS=/dev/null
"$adb" start-server >/dev/null

"$emulator" -avd gf16k -no-window -no-audio -no-boot-anim \
  -no-snapshot -wipe-data -gpu swiftshader -no-metrics \
  -feature -Vulkan \
  -cores 2 -memory 3072 -skip-adb-auth -accel on \
  -sysdir "$system_image" -kernel "$system_image/kernel-ranchu" \
  -ramdisk "$system_image/ramdisk.img" -system "$system_image/system.img" \
  -vendor "$system_image/vendor.img" -no-cache \
  > /work/emulator.log 2>&1 &
emulator_pid=$!

state=""
boot=""
for ((attempt = 0; attempt < 150; attempt++)); do
  kill -0 "$emulator_pid" 2>/dev/null || {
    tail -200 /work/emulator.log >&2 || true
    fail "the 16 KB emulator exited before boot completed"
  }
  state="$($adb get-state 2>/dev/null | tr -d '\r' || true)"
  if [[ "$state" == device ]]; then
    boot="$($adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
    [[ "$boot" == 1 ]] && break
  fi
  sleep 2
done
[[ "$state" == device && "$boot" == 1 ]] || fail "the 16 KB emulator did not boot"

package_manager_ready=false
for ((attempt = 0; attempt < 60; attempt++)); do
  package_probe="$($adb shell cmd package path android 2>&1 | tr -d '\r' || true)"
  if grep -Fq 'package:' <<<"$package_probe"; then
    package_manager_ready=true
    break
  fi
  sleep 2
done
[[ "$package_manager_ready" == true ]] ||
  fail "the Android package manager did not become ready"

page_size="$($adb shell getconf PAGE_SIZE | tr -d '\r[:space:]')"
api_level="$($adb shell getprop ro.build.version.sdk | tr -d '\r[:space:]')"
abi="$($adb shell getprop ro.product.cpu.abi | tr -d '\r[:space:]')"
[[ "$page_size" == "$(jq -r .android.pageSizeBytes "$contract")" ]] ||
  fail "runtime PAGE_SIZE is $page_size instead of 16384"
[[ "$api_level" == "$(jq -r .android.apiLevel "$contract")" ]] ||
  fail "runtime API is $api_level instead of the pinned API"
[[ "$abi" == "$(jq -r .android.abi "$contract")" ]] ||
  fail "runtime ABI is $abi instead of the pinned ABI"

package="$(jq -r .package "$request")"
marker="$(jq -r .semanticMarker "$request")"
install_succeeded=false
for ((attempt = 0; attempt < 5; attempt++)); do
  set +e
  install_output="$("$adb" install -r -t "$input_root/runtime.apk" 2>&1)"
  install_status=$?
  set -e
  printf '%s\n' "$install_output" > "$output_root/install.txt"
  if ((install_status == 0)) && grep -Fxq 'Success' <<<"$install_output"; then
    install_succeeded=true
    break
  fi
  if ! grep -Eq \
    'Broken pipe|Can.t find service: package|Could not access the Package Manager|device offline' \
    <<<"$install_output"; then
    printf '%s\n' "$install_output" >&2
    fail "runtime APK installation was rejected"
  fi
  sleep 3
done
[[ "$install_succeeded" == true ]] || {
  printf '%s\n' "$install_output" >&2
  fail "the Android package manager remained unavailable during installation"
}
component="$($adb shell cmd package resolve-activity --brief "$package" |
  tr -d '\r' | tail -1)"
[[ "$component" == "$package/"* ]] ||
  fail "could not resolve the launch activity for $package"

"$adb" logcat -c
"$adb" logcat -v threadtime > "$live_logcat_file" 2>&1 &
live_logcat_pid=$!
"$adb" shell am force-stop "$package"
if ! timeout 60s "$adb" shell am start -W -n "$component" \
  > "$output_root/launch.txt"; then
  fail "could not launch $package on the 16 KB emulator"
fi

foreground_line=""
for ((attempt = 0; attempt < 30; attempt++)); do
  foreground_line="$($adb shell dumpsys activity activities 2>/dev/null |
    tr -d '\r' | grep -E 'topResumedActivity=|mResumedActivity:' |
    grep -F "$package/" | head -1 || true)"
  [[ -n "$foreground_line" ]] && break
  sleep 1
done
[[ -n "$foreground_line" ]] || fail "$package did not become the foreground app"

pid="$($adb shell pidof "$package" | tr -d '\r' | awk '{print $1}')"
[[ "$pid" =~ ^[0-9]+$ ]] || fail "$package did not remain running"
"$adb" shell cmd statusbar collapse >/dev/null 2>&1 || true

assert_app_running() {
  local observed_pid
  observed_pid="$("$adb" shell pidof "$package" 2>/dev/null | tr -d '\r' || true)"
  [[ "$observed_pid" =~ ^[0-9]+([[:space:]][0-9]+)*$ ]] ||
    fail "$package exited while waiting for semantic: $1"
}

marker_found=false
for ((attempt = 0; attempt < 30; attempt++)); do
  assert_app_running "$marker"
  "$adb" shell uiautomator dump /sdcard/gf-runtime-16k.xml >/dev/null 2>&1 || true
  "$adb" exec-out cat /sdcard/gf-runtime-16k.xml \
    > "$output_root/window.xml" 2>/dev/null || true
  if [[ -s "$output_root/window.xml" ]] &&
    grep -Fq "$marker" "$output_root/window.xml"; then
    marker_found=true
    break
  fi
  sleep 1
done
[[ "$marker_found" == true ]] ||
  fail "the configured semantic marker did not appear: $marker"

dump_ui() {
  local destination="$1"
  "$adb" shell uiautomator dump /sdcard/gf-runtime-16k.xml \
    >/dev/null 2>&1 || true
  "$adb" exec-out cat /sdcard/gf-runtime-16k.xml > "$destination" \
    2>/dev/null || true
  [[ -s "$destination" ]]
}

wait_for_semantic() {
  local value="$1" timeout_seconds="$2" output_bounds="$3"
  local deadline node bounds
  deadline=$((SECONDS + timeout_seconds))
  while ((SECONDS < deadline)); do
    kill -0 "$emulator_pid" 2>/dev/null || {
      tail -200 /work/emulator.log >&2 || true
      fail "the 16 KB emulator exited during scenario step: $value"
    }
    assert_app_running "$value"
    if dump_ui /work/current-window.xml; then
      node="$(sed 's/></>\n</g' /work/current-window.xml |
        grep -F "$value" | head -1 || true)"
      if [[ -n "$node" ]]; then
        bounds="$(sed -n \
          's/.*bounds="\[\([0-9][0-9]*\),\([0-9][0-9]*\)\]\[\([0-9][0-9]*\),\([0-9][0-9]*\)\]".*/\1 \2 \3 \4/p' \
          <<<"$node")"
        printf -v "$output_bounds" '%s' "$bounds"
        return
      fi
    fi
    sleep 1
  done
  printf 'runtime scenario diagnostic for missing semantic: %s\n' "$value" >&2
  if [[ -s /work/current-window.xml ]]; then
    sed 's/></>\n</g' /work/current-window.xml |
      grep -oE '(text|content-desc)="[^"]*"' | tail -100 >&2 || true
  fi
  "$adb" shell dumpsys activity activities 2>/dev/null |
    tr -d '\r' | grep -E 'topResumedActivity=|mResumedActivity:' |
    tail -5 >&2 || true
  "$adb" logcat -d -v brief 2>/dev/null |
    grep -Ei 'FATAL EXCEPTION|Fatal signal|E/flutter|Dart Error|Unhandled Exception' |
    tail -80 >&2 || true
  fail "scenario semantic value did not appear: $value"
}

scenario_step_root=/work/scenario-steps
scenario_results=/work/scenario-results.jsonl
rm -rf -- "$scenario_step_root"
mkdir -p "$scenario_step_root"
: > "$scenario_results"
step_index=0
mapfile -t scenario_steps < <(jq -c '.steps[]' <<<"$scenario")
for step in "${scenario_steps[@]}"; do
  step_index=$((step_index + 1))
  step_id="$(jq -r .id <<<"$step")"
  step_action="$(jq -r .action <<<"$step")"
  step_timeout="$(jq -r .timeoutSeconds <<<"$step")"
  step_prefix="$(printf '%02d-%s' "$step_index" "$step_id")"
  matched_bounds=""
  observed_value=""
  case "$step_action" in
    assert-semantic)
      observed_value="$(jq -r .value <<<"$step")"
      wait_for_semantic "$observed_value" "$step_timeout" matched_bounds
      ;;
    tap-semantic)
      tap_value="$(jq -r .value <<<"$step")"
      observed_value="$(jq -r .waitFor <<<"$step")"
      wait_for_semantic "$tap_value" "$step_timeout" matched_bounds
      [[ "$matched_bounds" =~ ^[0-9]+\ [0-9]+\ [0-9]+\ [0-9]+$ ]] ||
        fail "scenario tap target has no safe bounds: $tap_value"
      read -r left top right bottom <<<"$matched_bounds"
      ((right > left && bottom > top)) ||
        fail "scenario tap target has invalid bounds: $tap_value"
      "$adb" shell input tap "$(((left + right) / 2))" \
        "$(((top + bottom) / 2))"
      wait_for_semantic "$observed_value" "$step_timeout" matched_bounds
      ;;
    tap-normalized)
      observed_value="$(jq -r .waitFor <<<"$step")"
      screen_size="$($adb shell wm size | tr -d '\r' | tail -1)"
      screen_width="$(sed -n 's/.*: \([0-9][0-9]*\)x\([0-9][0-9]*\).*/\1/p' \
        <<<"$screen_size")"
      screen_height="$(sed -n 's/.*: \([0-9][0-9]*\)x\([0-9][0-9]*\).*/\2/p' \
        <<<"$screen_size")"
      [[ "$screen_width" =~ ^[1-9][0-9]*$ &&
        "$screen_height" =~ ^[1-9][0-9]*$ ]] ||
        fail "scenario could not determine the emulator screen size"
      x_permille="$(jq -r .xPermille <<<"$step")"
      y_permille="$(jq -r .yPermille <<<"$step")"
      "$adb" shell input tap "$((screen_width * x_permille / 1000))" \
        "$((screen_height * y_permille / 1000))"
      wait_for_semantic "$observed_value" "$step_timeout" matched_bounds
      ;;
    *) fail "unsupported committed scenario action: $step_action" ;;
  esac

  step_xml="$scenario_step_root/$step_prefix.xml"
  step_png="$scenario_step_root/$step_prefix.png"
  cp -- /work/current-window.xml "$step_xml"
  [[ -s "$step_xml" ]] || fail "could not retain UI evidence for $step_id"
  "$adb" exec-out screencap -p > "$step_png"
  [[ -s "$step_png" ]] || fail "could not retain screenshot evidence for $step_id"
  jq -cn --argjson index "$step_index" --arg id "$step_id" \
    --arg action "$step_action" --arg observed "$observed_value" \
    --arg uiFile "$step_prefix.xml" \
    --arg uiSha256 "$(sha256sum "$step_xml" | awk '{print $1}')" \
    --arg screenshotFile "$step_prefix.png" \
    --arg screenshotSha256 "$(sha256sum "$step_png" | awk '{print $1}')" \
    '{index: $index, id: $id, action: $action, result: "PASS",
      observedSemantic: $observed, uiFile: $uiFile, uiSha256: $uiSha256,
      screenshotFile: $screenshotFile,
      screenshotSha256: $screenshotSha256}' >> "$scenario_results"
done

jq -n --arg game "$game" --arg sha256 "$scenario_sha" \
  --argjson definition "$scenario" \
  --argjson results "$(jq -s . "$scenario_results")" '
  {schemaVersion: 1, game: $game, scenarioSha256: $sha256,
    scenarioDefinition: $definition, result: "PASS", steps: $results}
' > "$output_root/scenario.json"
mapfile -t scenario_files < <(jq -r '.steps[] | .uiFile, .screenshotFile' \
  "$output_root/scenario.json")
tar -cf "$output_root/scenario-steps.tar" -C "$scenario_step_root" \
  "${scenario_files[@]}"

dump_ui "$output_root/window.xml" || fail "final UI evidence is empty"
"$adb" exec-out screencap -p > "$output_root/screenshot.png"
[[ -s "$output_root/screenshot.png" ]] || fail "runtime screenshot is empty"
"$adb" logcat -d --pid="$pid" -v threadtime > "$output_root/logcat.txt"
fatal_markers="$(grep -Eic \
  'FATAL EXCEPTION|Fatal signal|E/flutter|Dart Error|Unhandled Exception|Lost connection to device' \
  "$output_root/logcat.txt" || true)"
[[ "$fatal_markers" == 0 ]] || {
  grep -Ei \
    'FATAL EXCEPTION|Fatal signal|E/flutter|Dart Error|Unhandled Exception|Lost connection to device' \
    "$output_root/logcat.txt" >&2 || true
  fail "fatal application markers appeared during the 16 KB smoke"
}
[[ "$($adb shell pidof "$package" | tr -d '\r' | awk '{print $1}')" == "$pid" ]] ||
  fail "$package changed or lost its process during smoke"
foreground_after="$($adb shell dumpsys activity activities 2>/dev/null |
  tr -d '\r' | grep -E 'topResumedActivity=|mResumedActivity:' |
  grep -F "$package/" | head -1 || true)"
[[ -n "$foreground_after" ]] || fail "$package was no longer foreground"

tail -500 /work/emulator.log > "$output_root/emulator-tail.txt"
cp -- "$input_root/runtime.apk" "$output_root/runtime.apk"
jq -n \
  --arg pageSize "$page_size" --arg apiLevel "$api_level" \
  --arg abi "$abi" --arg component "$component" --arg pid "$pid" \
  --arg foreground "$foreground_after" \
  '{pageSizeBytes: ($pageSize | tonumber), apiLevel: ($apiLevel | tonumber),
    abi: $abi, component: $component, pid: ($pid | tonumber),
    foregroundEvidence: $foreground}' > "$output_root/runtime.json"

evidence_json=/work/evidence.jsonl
: > "$evidence_json"
for file in avd-create.txt emulator-tail.txt install.txt launch.txt logcat.txt \
  runtime.apk runtime.json scenario.json scenario-steps.tar screenshot.png \
  window.xml zipalign.txt; do
  [[ -s "$output_root/$file" ]] || fail "runtime evidence is empty: $file"
  jq -cn --arg file "$file" \
    --arg sha256 "$(sha256sum "$output_root/$file" | awk '{print $1}')" \
    '{file: $file, sha256: $sha256}' >> "$evidence_json"
done

jq -n \
  --arg game "$(jq -r .game "$request")" \
  --arg package "$package" \
  --arg versionName "$(jq -r .versionName "$request")" \
  --arg versionCode "$(jq -r .versionCode "$request")" \
  --arg sourceKind "$(jq -r .sourceKind "$request")" \
  --arg sourceArtifactSha256 "$(jq -r .sourceArtifactSha256 "$request")" \
  --arg sourceAabSha256 "$(jq -r .sourceAabSha256 "$request")" \
  --arg aabSha256 "$(jq -r .aabSha256 "$request")" \
  --arg apkSha256 "$apk_sha" \
  --arg contractSha256 "$(jq -r .contractSha256 "$request")" \
  --arg cacheContractSha256 "$cache_contract_sha" \
  --arg scenarioSha256 "$scenario_sha" \
  --arg scenarioVersion "$(jq -r .version <<<"$scenario")" \
  --arg scenarioCoverage "$(jq -r .coverage <<<"$scenario")" \
  --arg scenarioStepCount "$(jq -r '.steps | length' <<<"$scenario")" \
  --arg semanticMarker "$marker" \
  --arg component "$component" \
  --arg createdAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --argjson evidence "$(jq -s . "$evidence_json")" '
    {
      schemaVersion: 1,
      result: "PASS",
      game: $game,
      package: $package,
      versionName: $versionName,
      versionCode: ($versionCode | tonumber),
      sourceKind: $sourceKind,
      sourceArtifactSha256: $sourceArtifactSha256,
      sourceAabSha256: $sourceAabSha256,
      aabSha256: $aabSha256,
      runtimeApkSha256: $apkSha256,
      contractSha256: $contractSha256,
      cacheContractSha256: $cacheContractSha256,
      scenarioSha256: $scenarioSha256,
      scenarioVersion: ($scenarioVersion | tonumber),
      scenarioCoverage: $scenarioCoverage,
      scenarioStepCount: ($scenarioStepCount | tonumber),
      scenarioCompleted: true,
      pageSizeBytes: 16384,
      zipalignPage16: true,
      packageForeground: true,
      semanticMarker: $semanticMarker,
      semanticMarkerFound: true,
      fatalMarkerCount: 0,
      launchComponent: $component,
      adbCredentialsPersisted: false,
      cacheVerified: true,
      createdAt: $createdAt,
      evidence: $evidence
    }
  ' > "$output_root/receipt.json"

touch "$output_root/ready"
for ((attempt = 0; attempt < 300; attempt++)); do
  [[ -f "$input_root/evidence-collected" ]] && break
  sleep 1
done
[[ -f "$input_root/evidence-collected" ]] ||
  fail "runtime evidence was not collected before timeout"
printf 'runtime-smoke-16k=PASS\nreceipt=/work/output/receipt.json\n'
