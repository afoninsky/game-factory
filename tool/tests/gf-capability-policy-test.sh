#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-capability-policy-test.XXXXXXXX)"
trap 'rm -r -- "$fixture"' EXIT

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

mkdir -p "$fixture/config" "$fixture/tool" \
  "$fixture/games/test-game/android/app/src/main" "$fixture/games/test-game/lib"
cp "$repo_root/tool/gf" "$fixture/tool/gf"
cp "$repo_root/config/android-release-policy.json" \
  "$fixture/config/android-release-policy.json"

printf '%s\n' \
  'id: test-game' \
  'capability_profile: local_only_no_sdk' \
  > "$fixture/games/test-game/game.yaml"
printf '%s\n' \
  'name: test_game' \
  'dependencies:' \
  '  flame: 1.38.2' \
  '  flutter:' \
  '    sdk: flutter' \
  > "$fixture/games/test-game/pubspec.yaml"
printf '%s\n' \
  '<manifest xmlns:android="http://schemas.android.com/apk/res/android">' \
  '  <uses-permission android:name="android.permission.VIBRATE" />' \
  '</manifest>' \
  > "$fixture/games/test-game/android/app/src/main/AndroidManifest.xml"
printf '%s\n' 'void main() {}' > "$fixture/games/test-game/lib/main.dart"

inventory="$("$fixture/tool/gf" capability-inventory test-game)"
jq -e '
  .capabilityProfile == "local_only_no_sdk" and
  .directDependencies == ["flame", "flutter"] and
  .releaseManifestPermissions == ["android.permission.VIBRATE"] and
  .forbiddenDependencyMatches == [] and .forbiddenSourceMatches == []
' <<<"$inventory" >/dev/null || fail "approved dependency inventory is invalid"

printf '%s\n' '  mystery_vendor_sdk: 1.0.0' >> \
  "$fixture/games/test-game/pubspec.yaml"
assert_fails \
  'direct dependencies are not approved by capability profile local_only_no_sdk: mystery_vendor_sdk' \
  "$fixture/tool/gf" capability-inventory test-game

echo 'gf capability allowlist tests passed'
