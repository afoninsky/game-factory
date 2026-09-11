#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/games-factory-release-tools-test.XXXXXXXX)"
repo_root="$test_root/repo"
fake_bin="$test_root/bin"
request_log="$test_root/requests.log"
authority_log="$test_root/authority.log"
apply_env_probe="$test_root/apply-env-probe"
tracks_fixture="$test_root/tracks.json"
testers_fixture="$test_root/testers.json"
details_fixture="$test_root/details.json"
listings_fixture="$test_root/listings.json"
icon_images_fixture="$test_root/icon-images.json"
feature_images_fixture="$test_root/feature-images.json"
screenshot_images_fixture="$test_root/screenshot-images.json"
initial_store_fixture="$test_root/initial-store.json"
generated_apks_fixture="$test_root/generated-apks.json"
universal_apk_fixture="$test_root/universal.apk"
source_track_fixture="$test_root/source-track.json"
credential_file="$test_root/credential.json"
config_file="$test_root/google-publishing.conf"
artifact="$test_root/app-release.aab"
test_sentinel="$test_root/.gf-release-tools-test-sentinel"
cleanup() {
  local status=$?
  if [[ "$test_root" == /tmp/games-factory-release-tools-test.* && -d "$test_root" ]]; then
    rm -rf -- "$test_root"
  fi
  return "$status"
}
trap cleanup EXIT

# API protocol tests use a fixed historical contract in their own repository.
# Unfinished releases in another game's worktree are not test inputs.
mkdir -p "$repo_root/tool" "$repo_root/games/program-pulse/docs/releases"
cp "$source_root/tool/gf" "$source_root/tool/gf-google" \
  "$source_root/tool/gf-signer" "$source_root/tool/gf-content-rating" "$repo_root/tool/"
cp -R "$source_root/config" "$source_root/schemas" "$repo_root/"
cp "$source_root/games/program-pulse/game.yaml" "$repo_root/games/program-pulse/game.yaml"
cp -R "$source_root/games/program-pulse/store-assets" \
  "$source_root/games/program-pulse/publishing" "$repo_root/games/program-pulse/"
cp -R "$source_root/games/program-pulse/docs/releases/0.1.2" "$repo_root/games/program-pulse/docs/releases/"
printf 'name: program_pulse\nversion: 0.1.2+3\n' > "$repo_root/games/program-pulse/pubspec.yaml"
git init -q "$repo_root"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

game_version="$(sed -n 's/^version:[[:space:]]*//p' \
  "$repo_root/games/program-pulse/pubspec.yaml" | head -1)"
[[ "$game_version" =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)$ ]] ||
  fail "One Flip Ahead fixture has no semantic version and positive version code"
game_version_name="${BASH_REMATCH[1]}"
game_version_code="${BASH_REMATCH[2]}"
game_state="$repo_root/games/program-pulse/docs/releases/$game_version_name/release-state.json"
[[ -f "$game_state" ]] || fail "One Flip Ahead fixture has no active release state"

assert_jq() {
  local input="$1" expression="$2" message="$3"
  jq -e "$expression" <<<"$input" >/dev/null || fail "$message: $input"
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

prepare_apply_capability() {
  (($# >= 4 && $# % 2 == 0)) ||
    fail "prepare_apply_capability requires a result name, plan-or-empty, and action/binding pairs"
  local result_name="$1" plan="$2"
  shift 2
  local result_dir result_file nonce capability_sha plan_sha='' version_code="$game_version_code"
  local action binding actions='[]' bindings='{}' plan_json='null' plan_sha_json='null'
  [[ "$result_name" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || fail "invalid test capability result name"
  while (($# > 0)); do
    action="$1"
    binding="$2"
    shift 2
    [[ "$binding" =~ ^[0-9a-f]{64}$ ]] || fail "invalid test capability binding"
    actions="$(jq -cn --argjson actions "$actions" --arg action "$action" \
      '$actions + [$action] | sort | unique')"
    bindings="$(jq -cn --argjson bindings "$bindings" --arg action "$action" \
      --arg binding "$binding" '$bindings + {($action): $binding}')"
  done
  if [[ -n "$plan" ]]; then
    plan_sha="$(sha256sum "$plan" | awk '{print $1}')"
    version_code="$(jq -r .versionCode "$plan")"
    plan_json="$(jq -cn --arg value "$plan" '$value')"
    plan_sha_json="$(jq -cn --arg value "$plan_sha" '$value')"
  fi
  nonce="$(openssl rand -hex 32)"
  capability_sha="$(printf '%s' "$nonce" | sha256sum | awk '{print $1}')"
  result_dir="$test_root/releases/program-pulse/$version_code/results"
  mkdir -p "$result_dir"
  result_file="$result_dir/$result_name.json"
  jq -nS --arg game program-pulse --argjson versionCode "$version_code" \
    --argjson plan "$plan_json" --argjson planSha256 "$plan_sha_json" \
    --arg startedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg capabilitySha256 "$capability_sha" --argjson allowedActions "$actions" \
    --argjson actionBindings "$bindings" '
      {schemaVersion: 1, status: "applying", game: $game,
       versionCode: $versionCode, plan: $plan, planSha256: $planSha256,
       startedAt: $startedAt, capabilitySha256: $capabilitySha256,
       allowedActions: $allowedActions, actionBindings: $actionBindings}
    ' >"$result_file"
  chmod 0600 "$result_file"
  printf '%s\n%s\n' "$nonce" "$result_file" >"$apply_env_probe"
  chmod 0600 "$apply_env_probe"
  export GF_RELEASE_APPLY_CAPABILITY="$nonce"
  export GF_RELEASE_APPLY_RESULT="$result_file"
}

clear_apply_capability() {
  unset GF_RELEASE_APPLY_CAPABILITY GF_RELEASE_APPLY_RESULT
}

mkdir -p "$fake_bin"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
  -out "$test_root/private-key.pem" >/dev/null 2>&1
jq -n --rawfile privateKey "$test_root/private-key.pem" '
  {type: "service_account", project_id: "polar-thread",
   client_email: "games-factory-agent@polar-thread.iam.gserviceaccount.com",
   private_key: $privateKey, token_uri: "https://oauth2.googleapis.com/token"}
' >"$credential_file"

cat >"$config_file" <<'EOF'
account_name=Polar Thread
account_type=personal
verification_status=verified
verification_checked_on=2026-08-31
play_developer_id=8373220965977847401
cloud_project_id=polar-thread
cloud_project_number=392804067691
service_account_email=games-factory-agent@polar-thread.iam.gserviceaccount.com
credentials_ref=op://test/vault/credential
EOF

cat >"$fake_bin/op" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${GF_RELEASE_APPLY_CAPABILITY+x}" ||
  -n "${GF_RELEASE_APPLY_RESULT+x}" ]]; then
  echo 'release apply authority leaked into credential helper environment' >&2
  exit 97
fi
if [[ -s "${GF_TEST_APPLY_ENV_PROBE:-}" ]]; then
  {
    IFS= read -r expected_nonce
    IFS= read -r expected_result
  } <"$GF_TEST_APPLY_ENV_PROBE"
  while IFS= read -r -d '' environment_entry; do
    if [[ "$environment_entry" == *"$expected_nonce"* ||
      "$environment_entry" == *"$expected_result"* ]]; then
      echo 'release apply authority value leaked into credential helper environment' >&2
      exit 97
    fi
  done <"/proc/$$/environ"
fi
[[ -n "${OP_SERVICE_ACCOUNT_TOKEN:-}" ]] || {
  echo 'credential helper did not receive its scoped service-account token' >&2
  exit 98
}
[[ "${1:-}" == "read" ]] || exit 2
cat "$GF_TEST_CREDENTIAL_FILE"
EOF

cat >"$fake_bin/direnv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "${1:-}" == exec &&
  "${2:-}" == "${GF_TEST_CREDENTIAL_ROOT:-$GF_TEST_REPO_ROOT}" ]] || exit 2
[[ "${GF_DIRENV_ACTIVE:-}" == 1 &&
  "${GF_RELEASE_APPLY_CAPABILITY:-}" =~ ^[0-9a-f]{64}$ &&
  "${GF_RELEASE_APPLY_RESULT:-}" == /* ]] || {
  echo 'controlled direnv re-exec did not retain apply authority' >&2
  exit 96
}
printf '%s\n' reexec >>"$GF_TEST_DIRENV_LOG"
shift 2
OP_SERVICE_ACCOUNT_TOKEN=offline-test exec "$@"
EOF

cat >"$fake_bin/sha256sum" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${GF_DIRENV_ACTIVE:-}" == 1 ]]; then
  if [[ -n "${GF_RELEASE_APPLY_CAPABILITY+x}" ||
    -n "${GF_RELEASE_APPLY_RESULT+x}" ||
    -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ]]; then
    echo 'release authority or credential leaked into hashing helper environment' >&2
    exit 97
  fi
fi
exec /usr/bin/sha256sum "$@"
EOF

cat >"$fake_bin/gf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  capability-inventory)
    inventory="$(jq -cnS --arg profile "${GF_TEST_CAPABILITY_PROFILE:-local_only_no_sdk}" '{
      schemaVersion: 1,
      capabilityProfile: $profile,
      policySchemaVersion: 1,
      policyReviewedOn: "2026-09-01",
      directDependencies: ["flame", "flutter"],
      releaseManifestPermissions: ["android.permission.VIBRATE"],
      forbiddenDependencyMatches: [],
      forbiddenSourceMatches: []
    }')"
    inventory_sha="$(jq -cS . <<<"$inventory" | sha256sum | awk '{print $1}')"
    jq -cnS --argjson inventory "$inventory" --arg sha256 "$inventory_sha" \
      '$inventory + {sha256: $sha256}'
    ;;
  release-check) exit 0 ;;
  inspect-bundle)
    jq -n --arg package "com.polarthread.one_flip_ahead" \
      --arg versionName "${GF_TEST_VERSION_NAME:-0.1.0}" \
      --argjson versionCode "${GF_TEST_VERSION_CODE:-1}" \
      '{package: $package, versionName: $versionName, versionCode: $versionCode}'
    ;;
  *) exit 2 ;;
esac
EOF

cat >"$fake_bin/gf-release" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
while IFS= read -r entry; do
  name="${entry%%=*}"
  case "$name" in
    GF_RELEASE_*|GF_RUNTIME_16K_*)
      echo "unsafe authority hook reached checker: $name" >&2
      exit 4
      ;;
    OP_SERVICE_ACCOUNT_TOKEN|OP_CONNECT_TOKEN)
      echo '1Password credential reached release authority checker' >&2
      exit 4
      ;;
  esac
done < <(env)
[[ "${1:-}" == "authorize" && "${2:-}" == "program-pulse" &&
  ("${3:-}" == "start_closed_test" ||
    "${3:-}" == "provision_and_back_up_upload_key" ||
    "${3:-}" == "build_sign_and_qualify_candidate" ||
    "${3:-}" == "update_play_listing" ||
    "${3:-}" == "verify_play_generated_apks" ||
    "${3:-}" == "assign_configured_tester_group" ||
    "${3:-}" == "submit_evidence_derived_test_declarations" ||
    "${3:-}" == "upload_internal") ]] || exit 2
if [[ "${3:-}" == "submit_evidence_derived_test_declarations" &&
  "${GF_TEST_DENY_DATA_SAFETY_AUTHORITY:-0}" == 1 ]]; then
  echo "denied test-declaration authority" >&2
  exit 3
fi
printf '%s\n' "$*" >>"$GF_TEST_AUTHORITY_LOG"
if [[ "${GF_TEST_AUTHORITY_STOP:-0}" == 1 ]]; then
  echo "test authority stop" >&2
  exit 5
fi
EOF

cat >"$fake_bin/gf-k8s-unused" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
exit 2
EOF

cat >"$fake_bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${GF_RELEASE_APPLY_CAPABILITY+x}" ||
  -n "${GF_RELEASE_APPLY_RESULT+x}" ]]; then
  echo 'release apply authority leaked into network helper environment' >&2
  exit 97
fi
if [[ -s "${GF_TEST_APPLY_ENV_PROBE:-}" ]]; then
  {
    IFS= read -r expected_nonce
    IFS= read -r expected_result
  } <"$GF_TEST_APPLY_ENV_PROBE"
  while IFS= read -r -d '' environment_entry; do
    if [[ "$environment_entry" == *"$expected_nonce"* ||
      "$environment_entry" == *"$expected_result"* ]]; then
      echo 'release apply authority value leaked into network helper environment' >&2
      exit 97
    fi
  done <"/proc/$$/environ"
fi
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ]]; then
  echo '1Password credential leaked into network helper environment' >&2
  exit 97
fi
method="GET"
url=""
data=""
output_file=""
write_out=""
while (($# > 0)); do
  case "$1" in
    -X)
      method="$2"
      shift 2
      ;;
    --data-binary)
      data="$2"
      shift 2
      ;;
    --output)
      output_file="$2"
      shift 2
      ;;
    --write-out)
      write_out="$2"
      shift 2
      ;;
    http://*|https://*)
      url="$1"
      shift
      ;;
    *) shift ;;
  esac
done
printf '%s %s %s\n' "$method" "$url" "$data" >>"$GF_TEST_REQUEST_LOG"
if [[ "$url" == *:download\?alt=media ]]; then
  [[ -n "$output_file" ]] || exit 4
  cp -- "$GF_TEST_UNIVERSAL_APK_FIXTURE" "$output_file"
  exit
fi
if [[ "$url" == */generatedApks/"${GF_TEST_VERSION_CODE:-1}" ]]; then
  cat "$GF_TEST_GENERATED_APKS_FIXTURE"
  exit
fi
if [[ "$url" == */listings/*/icon || "$url" == */listings/*/icon\?uploadType=media ||
  "$url" == */listings/*/featureGraphic || "$url" == */listings/*/featureGraphic\?uploadType=media ||
  "$url" == */listings/*/phoneScreenshots || "$url" == */listings/*/phoneScreenshots\?uploadType=media ]]; then
  if [[ "$method" == GET ]]; then
    if [[ "${GF_TEST_MISSING_LISTING_IMAGES:-0}" == 1 ]]; then
      payload='{"error":{"code":404,"message":"Listing for language '\''en-US'\'' not found.","status":"NOT_FOUND"}}'
      if [[ -n "$output_file" ]]; then
        printf '%s\n' "$payload" >"$output_file"
        [[ -z "$write_out" ]] || printf '%s' 404
      else
        printf '%s\n' "$payload"
      fi
      exit
    fi
    case "${url%%\?*}" in
      */icon) payload="$(<"$GF_TEST_ICON_IMAGES_FIXTURE")" ;;
      */featureGraphic) payload="$(<"$GF_TEST_FEATURE_IMAGES_FIXTURE")" ;;
      */phoneScreenshots) payload="$(<"$GF_TEST_SCREENSHOT_IMAGES_FIXTURE")" ;;
    esac
    if [[ -n "$output_file" ]]; then
      printf '%s\n' "$payload" >"$output_file"
      [[ -z "$write_out" ]] || printf '%s' 200
    else
      printf '%s\n' "$payload"
    fi
  elif [[ "$method" == POST ]]; then
    image_file="${data#@}"
    sha256="$(sha256sum "$image_file" | awk '{print $1}')"
    jq -n --arg sha256 "$sha256" '{image:{sha256:$sha256}}'
  else
    printf '%s\n' '{}'
  fi
  exit
fi
if [[ "$url" == */dataSafety ]]; then
  [[ "${GF_TEST_FAIL_DATA_SAFETY:-0}" != 1 ]] || exit 22
  if [[ -n "$output_file" ]]; then
    printf '%s\n' '{}' >"$output_file"
    [[ -z "$write_out" ]] || printf '%s' 200
  else
    printf '%s\n' '{}'
  fi
  exit
fi
case "$url" in
  https://oauth2.googleapis.com/token)
    printf '%s\n' '{"access_token":"offline-test-token"}'
    ;;
  */edits)
    printf '%s\n' '{"id":"edit-test","expiryTimeSeconds":"3600"}'
    ;;
  */testers/*)
    if [[ "$method" == "GET" ]]; then
      cat "$GF_TEST_TESTERS_FIXTURE"
    else
      printf '%s\n' "$data"
    fi
    ;;
  */details)
    if [[ "$method" == "GET" ]]; then
      cat "$GF_TEST_DETAILS_FIXTURE"
    else
      printf '%s\n' "$data"
    fi
    ;;
  */listings)
    cat "$GF_TEST_LISTINGS_FIXTURE"
    ;;
  */listings/*)
    printf '%s\n' "$data"
    ;;
  */tracks)
    cat "$GF_TEST_TRACKS_FIXTURE"
    ;;
  */bundles?uploadType=media)
    bundle_file="${data#@}"
    bundle_sha256="$(sha256sum "$bundle_file" | awk '{print $1}')"
    jq -n --argjson versionCode "${GF_TEST_VERSION_CODE:-1}" \
      --arg sha256 "$bundle_sha256" \
      '{versionCode: $versionCode, sha256: $sha256}'
    ;;
  */bundles)
    printf '%s\n' '{"bundles":[]}'
    ;;
  *:validate)
    printf '%s\n' '{"id":"edit-test","expiryTimeSeconds":"3600"}'
    ;;
  *:commit)
    printf '%s\n' '{"id":"edit-test","expiryTimeSeconds":"3600"}'
    ;;
  */tracks/*)
    if [[ "$method" == "GET" ]]; then
      cat "$GF_TEST_SOURCE_TRACK_FIXTURE"
    else
      printf '%s\n' "$data"
    fi
    ;;
  *)
    [[ "$method" == "DELETE" ]] && printf '%s\n' '{}' || exit 3
    ;;
esac
EOF
chmod +x "$fake_bin/op" "$fake_bin/direnv" "$fake_bin/sha256sum" \
  "$fake_bin/gf" "$fake_bin/gf-release" "$fake_bin/gf-k8s-unused" "$fake_bin/curl"

mkdir -p "$test_root/releases"
install -m 0600 /dev/null "$test_sentinel"
printf '%s\n' 'games-factory-release-tools-test:v1' >"$test_sentinel"

: >"$request_log"
assert_fails "test-only release-tool overrides require GF_RELEASE_TOOLS_TEST_SENTINEL" \
  env -u GF_RELEASE_TOOLS_TEST_SENTINEL \
  GF_GF_RELEASE_COMMAND="$fake_bin/gf-release" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
if [[ -s "$request_log" ]]; then
  fail "an ungated authority-command override reached Google APIs"
fi
assert_fails "test-only release-tool overrides require GF_RELEASE_TOOLS_TEST_SENTINEL" \
  env -u GF_RELEASE_TOOLS_TEST_SENTINEL \
  GF_GF_RELEASE_COMMAND="$fake_bin/gf-release" \
  "$repo_root/tool/gf-signer" identity program-pulse
for override in \
  "GF_GOOGLE_CONFIG=$config_file" \
  "GF_GF_COMMAND=$fake_bin/gf" \
  "GF_GF_K8S_COMMAND=$fake_bin/gf-k8s-unused" \
  "GF_RELEASE_ROOT=$test_root/releases" \
  "GF_PLAY_STORE_MANIFEST=$config_file"; do
  assert_fails "test-only release-tool overrides require GF_RELEASE_TOOLS_TEST_SENTINEL" \
    env -u GF_RELEASE_TOOLS_TEST_SENTINEL "$override" \
    "$repo_root/tool/gf-google" config
done
assert_fails "invalid release-tool test sentinel location" \
  env GF_RELEASE_TOOLS_TEST_SENTINEL="$config_file" \
  GF_GOOGLE_CONFIG="$config_file" "$repo_root/tool/gf-google" config
assert_fails "must stay inside the isolated release-tool test root" \
  env GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel" \
  GF_GF_RELEASE_COMMAND=/bin/true "$repo_root/tool/gf-google" config

export GF_GOOGLE_CONFIG="$config_file"
export GF_GF_COMMAND="$fake_bin/gf"
export GF_GF_K8S_COMMAND="$fake_bin/gf-k8s-unused"
export GF_GF_RELEASE_COMMAND="$fake_bin/gf-release"
source_aab_sha="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
jq -n --arg source "$source_aab_sha" --argjson versionCode "$game_version_code" '
  {schemaVersion:1,game:"program-pulse",package:"com.polarthread.one_flip_ahead",
   versionCode:$versionCode,artifactSha256:$source,requestedTrack:"internal",
   mode:"upload",track:"internal"}
' >"$test_root/release-plan.json"
export GF_RELEASE_PLAN="$test_root/release-plan.json"
export GF_RELEASE_ROOT="$test_root/releases"
export GF_RELEASE_TOOLS_TEST_SENTINEL="$test_sentinel"
mkdir -p "$test_root/store-assets"
cp -- "$repo_root/games/program-pulse/store-assets/icon.png" \
  "$test_root/store-assets/icon.png"
cp -- "$repo_root/games/program-pulse/store-assets/feature-graphic.png" \
  "$repo_root/games/program-pulse/store-assets/arcade-kitchen.png" \
  "$repo_root/games/program-pulse/store-assets/step-kitchen.png" \
  "$test_root/store-assets/"
jq '
  .assets.featureGraphic = null |
  .assets.phoneScreenshots = [] |
  .dataSafetyCsv = null |
  .dataSafetyDeclaration = null |
  .contentRatingQuestionnaire = null |
  .contentRatingResult = null
' "$repo_root/games/program-pulse/publishing/play/store.json" >"$initial_store_fixture"
export GF_PLAY_STORE_MANIFEST="$initial_store_fixture"
export GF_TEST_CREDENTIAL_FILE="$credential_file"
export GF_TEST_REQUEST_LOG="$request_log"
export GF_TEST_AUTHORITY_LOG="$authority_log"
export GF_TEST_APPLY_ENV_PROBE="$apply_env_probe"
export GF_TEST_REPO_ROOT="$repo_root"
test_credential_root="$(git -C "$repo_root" rev-parse --path-format=absolute --git-common-dir)"
export GF_TEST_CREDENTIAL_ROOT="${test_credential_root%/.git}"
export GF_TEST_DIRENV_LOG="$test_root/direnv.log"
export GF_TEST_TRACKS_FIXTURE="$tracks_fixture"
export GF_TEST_TESTERS_FIXTURE="$testers_fixture"
export GF_TEST_DETAILS_FIXTURE="$details_fixture"
export GF_TEST_LISTINGS_FIXTURE="$listings_fixture"
export GF_TEST_ICON_IMAGES_FIXTURE="$icon_images_fixture"
export GF_TEST_FEATURE_IMAGES_FIXTURE="$feature_images_fixture"
export GF_TEST_SCREENSHOT_IMAGES_FIXTURE="$screenshot_images_fixture"
export GF_TEST_GENERATED_APKS_FIXTURE="$generated_apks_fixture"
export GF_TEST_UNIVERSAL_APK_FIXTURE="$universal_apk_fixture"
export GF_TEST_SOURCE_TRACK_FIXTURE="$source_track_fixture"
export GF_TEST_VERSION_CODE="$game_version_code"
export GF_TEST_VERSION_NAME="$game_version_name"
export OP_SERVICE_ACCOUNT_TOKEN=offline-test
export PATH="$fake_bin:$PATH"

printf '%s\n' '{"images":[{"sha256":"0000000000000000000000000000000000000000000000000000000000000000"}]}' \
  >"$icon_images_fixture"
printf '%s\n' '{"images":[{"sha256":"1111111111111111111111111111111111111111111111111111111111111111"}]}' \
  >"$feature_images_fixture"
printf '%s\n' '{"images":[{"sha256":"2222222222222222222222222222222222222222222222222222222222222222"}]}' \
  >"$screenshot_images_fixture"
jq -n --arg versionCode "$game_version_code" '
  {generatedApks:[{
    certificateSha256Hash:"B1:78:64:5C:A1:40:DD:A1:79:98:8B:0A:D2:A1:51:94:31:CD:90:53:9A:9F:9F:A3:8B:99:93:04:2E:11:09:D3",
    generatedUniversalApk:{downloadId:("universal:one-flip-ahead:" + $versionCode)}}]}
' >"$generated_apks_fixture"
mkdir -p "$test_root/universal-apk"
printf '%s\n' 'offline generated APK' >"$test_root/universal-apk/AndroidManifest.xml"
(cd "$test_root/universal-apk" && zip -q "$universal_apk_fixture" AndroidManifest.xml)

run_google() {
  "$repo_root/tool/gf-google" "$@"
}

: >"$request_log"
assert_fails "cloud service enablement is outside the closed-testing release contract" \
  run_google cloud enable storage.googleapis.com --confirm \
  enable:polar-thread:storage.googleapis.com
if [[ -s "$request_log" ]]; then
  fail "disabled cloud service enablement reached Google APIs"
fi

identity="$(env -u OP_SERVICE_ACCOUNT_TOKEN -u OP_CONNECT_TOKEN \
  GF_GOOGLE_CONFIG="$config_file" \
  "$repo_root/tool/gf-signer" identity program-pulse)"
assert_jq "$identity" \
  '.alias == "program-pulse-upload" and
   .distinguishedName == "CN=One Flip Ahead Android Upload,O=Polar Thread"' \
  "signer identity was not derived from game and publisher configuration"
printf '%s\n' 'offline-test-password' >"$test_root/key-password"
keytool -genkeypair -noprompt \
  -alias "$(jq -r .alias <<<"$identity")" \
  -keyalg RSA -keysize 2048 -validity 1 \
  -dname "$(jq -r .distinguishedName <<<"$identity")" \
  -keystore "$test_root/identity-test.jks" -storetype JKS \
  -storepass:file "$test_root/key-password" \
  -keypass:file "$test_root/key-password" >/dev/null 2>&1
keytool -list -alias "$(jq -r .alias <<<"$identity")" \
  -keystore "$test_root/identity-test.jks" \
  -storepass:file "$test_root/key-password" >/dev/null 2>&1 ||
  fail "derived signer identity is not accepted by keytool"

: >"$authority_log"
assert_fails "test authority stop" \
  env -u OP_SERVICE_ACCOUNT_TOKEN -u OP_CONNECT_TOKEN \
  GF_RELEASE_REPO_ROOT="$test_root/redirected-release-root" \
  GF_RELEASE_TEST_INSPECTION_JSON='{"forged":true}' \
  GF_RELEASE_DOCTOR_SKIP_EXTERNAL=true \
  GF_RUNTIME_16K_REPO_ROOT="$test_root/redirected-runtime-root" \
  GF_RUNTIME_16K_TEST_INSPECTION_JSON="$config_file" \
  GF_TEST_AUTHORITY_STOP=1 \
  "$repo_root/tool/gf-signer" provision program-pulse
grep -Fxq 'authorize program-pulse provision_and_back_up_upload_key' \
  "$authority_log" ||
  fail "signer did not reach the sanitized canonical authority checker first"

printf '%s\n' \
  '{"defaultLanguage":"en-GB","contactEmail":"old@example.com","contactWebsite":"https://support.example.com","contactPhone":"+31 20 000 0000"}' \
  >"$details_fixture"
printf '%s\n' \
  '{"listings":[{"language":"en-US","title":"Old title","shortDescription":"Old short description","fullDescription":"Old full description","video":""}]}' \
  >"$listings_fixture"

wrong_default_store="$test_root/wrong-default-language-store.json"
jq '
  .details.defaultLanguage = "nl-NL" |
  .listings[0].language = "nl-NL"
' "$repo_root/games/program-pulse/publishing/play/store.json" >"$wrong_default_store"
: >"$request_log"
assert_fails "Play listing identity or capability policy conflicts" \
  env GF_PLAY_STORE_MANIFEST="$wrong_default_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
[[ ! -s "$request_log" ]] ||
  fail "contract-conflicting default language reached Google APIs"

extra_locale_store="$test_root/extra-locale-store.json"
jq '.listings += [(.listings[0] | .language = "nl-NL")]' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$extra_locale_store"
: >"$request_log"
assert_fails "Play listing identity or capability policy conflicts" \
  env GF_PLAY_STORE_MANIFEST="$extra_locale_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
[[ ! -s "$request_log" ]] ||
  fail "unapproved listing locale reached Google APIs"

wrong_privacy_store="$test_root/wrong-privacy-policy-store.json"
jq '.privacyPolicyUrl = "https://example.com/unapproved/privacy"' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$wrong_privacy_store"
: >"$request_log"
assert_fails "Play store privacy policy must match the publisher-wide canonical URL" \
  env GF_PLAY_STORE_MANIFEST="$wrong_privacy_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
[[ ! -s "$request_log" ]] ||
  fail "unapproved privacy-policy URL reached Google APIs"

release_policy_drift="$test_root/release-automation-drift.json"
jq '.capabilityProfiles.local_only_no_sdk.analytics = true' \
  "$repo_root/config/release-automation.json" >"$release_policy_drift"
: >"$request_log"
assert_fails "Play listing identity or capability policy conflicts" \
  env GF_RELEASE_AUTOMATION_CONFIG="$release_policy_drift" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
[[ ! -s "$request_log" ]] ||
  fail "release capability-profile drift reached Google APIs"

android_policy_drift="$test_root/android-release-policy-drift.json"
jq '.capabilityProfiles.local_only_no_sdk.allowedDirectDependencies += ["path_provider"]' \
  "$repo_root/config/android-release-policy.json" >"$android_policy_drift"
: >"$request_log"
assert_fails "Play listing identity or capability policy conflicts" \
  env GF_ANDROID_RELEASE_POLICY="$android_policy_drift" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
[[ ! -s "$request_log" ]] ||
  fail "Android capability-profile drift reached Google APIs"

: >"$request_log"
missing_listing_plan="$(GF_TEST_MISSING_LISTING_IMAGES=1 \
  run_google play listing plan program-pulse)"
assert_jq "$missing_listing_plan" '
  .changed == true and
  (.assetChanges | length) == 1 and
  .assetChanges[0].currentSha256 == [] and
  .assetChanges[0].changed == true and
  .temporaryEditDeleted == true
' "missing first-app listing assets were not treated as an empty current state"

: >"$request_log"
listing_plan="$(run_google play listing plan program-pulse)"
listing_confirmation="$(jq -r .commitConfirmation <<<"$listing_plan")"
assert_jq "$listing_plan" '
  .package == "com.polarthread.one_flip_ahead" and
  .scope == "main_store_listing_shared_across_all_tracks" and
  .changedDetails == true and .changedLanguages == ["en-US"] and
  .desired.details == {
    "contactEmail":"play@afoninsky.xyz", "defaultLanguage":"en-US"
  } and
  .desired.listings[0].title == "One Flip Ahead" and
  .assetChanges == [{
    "changed":true,
    "currentSha256":["0000000000000000000000000000000000000000000000000000000000000000"],
    "desiredImages":[.desired.assets[0].images[0]],
    "desiredSha256":[.desired.assets[0].images[0].sha256],
    "imageType":"icon","language":"en-US"
  }] and
  .repositoryReadiness.repositoryInputsComplete == false and
  (.repositoryReadiness.apiSupportedPendingRepositoryInputs | length) == 3 and
  .repositoryReadiness.consoleOnlyPendingRepositoryInputs == [
    "contentRatingQuestionnaire: exact evidence-backed IARC answers",
    "contentRatingResult: observed IARC regional ratings and certificate"] and
  .repositoryReadiness.consoleAutomation == "authenticated_browser" and
  .repositoryReadiness.consoleOnlyReadiness.privacyPolicy.status == "AUTO_PENDING" and
  .repositoryReadiness.consoleOnlyReadiness.contentRating.status == "AUTO_PENDING" and
  (.boundaries.consoleOnly | index(
    "the first app-level Draft-to-Published transition") != null) and
  .temporaryEditDeleted == true
' "localized Play listing plan was not deterministic or boundary-aware"
[[ "$listing_confirmation" =~ ^listing:com\.polarthread\.one_flip_ahead:[0-9a-f]{64}$ ]] ||
  fail "listing plan did not produce an exact content-bound confirmation"
if grep -Eq '^PUT |:commit' "$request_log"; then
  fail "listing plan made a durable mutation"
fi

clear_apply_capability
: >"$request_log"
: >"$authority_log"
validated_listing="$(GF_RELEASE_REPO_ROOT="$test_root/redirected-release-root" \
  GF_RELEASE_TEST_INSPECTION_JSON='{"forged":true}' \
  GF_RUNTIME_16K_REPO_ROOT="$test_root/redirected-runtime-root" \
  GF_RUNTIME_16K_KUBECTL="$fake_bin/curl" \
  run_google play listing sync program-pulse --validate-only)"
assert_jq "$validated_listing" \
  '.validated == true and .committed == false and .changed == true and
   .temporaryEditDeleted == true' \
  "listing validate-only did not report its discarded edit"
grep -Fq 'PUT https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/details' \
  "$request_log" || fail "listing sync did not update app details"
grep -Fq '"contactWebsite":"https://support.example.com"' "$request_log" ||
  fail "listing sync did not preserve an unmanaged contact website"
grep -Fq 'PUT https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/listings/en-US' \
  "$request_log" || fail "listing sync did not update the localized listing"
grep -Fq '"shortDescription":"Flip the route, serve the rush, and master every diner shift."' \
  "$request_log" || fail "listing sync sent unexpected localized copy"
grep -Fq 'DELETE https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/listings/en-US/icon' \
  "$request_log" || fail "listing sync did not replace the changed language-scoped icon"
grep -Fq 'POST https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/listings/en-US/icon?uploadType=media' \
  "$request_log" || fail "listing sync did not upload the exact versioned icon"
if grep -Fq '/dataSafety' "$request_log"; then
  fail "listing validate-only mutated non-edit Data Safety state"
fi
if grep -Fq 'edit-test:commit' "$request_log"; then
  fail "listing validate-only committed its temporary edit"
fi
grep -Fxq "authorize program-pulse update_play_listing --plan $GF_RELEASE_PLAN" "$authority_log" ||
  fail "listing sync bypassed the committed release contract"

: >"$request_log"
assert_fails "requires an active journaled release apply capability" \
  run_google play listing sync program-pulse --commit \
  --confirm "$listing_confirmation"
if [[ -s "$request_log" ]]; then
  fail "unjournaled listing commit reached Google APIs"
fi

listing_content_sha="$(jq -r .apiContentSha256 <<<"$listing_plan")"
prepare_apply_capability listing-initial '' \
  update_play_listing "$listing_content_sha"
valid_listing_capability="$GF_RELEASE_APPLY_CAPABILITY"
: >"$request_log"
assert_fails "capability is stale, mismatched" \
  env GF_RELEASE_APPLY_CAPABILITY=ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff \
  "$repo_root/tool/gf-google" play listing sync program-pulse --commit \
  --confirm "$listing_confirmation"
if [[ -s "$request_log" ]]; then
  fail "wrong listing capability reached Google APIs"
fi
export GF_RELEASE_APPLY_CAPABILITY="$valid_listing_capability"

: >"$request_log"
committed_listing="$(run_google play listing sync program-pulse --commit \
  --confirm "$listing_confirmation")"
assert_jq "$committed_listing" \
  '.validated == true and .committed == true and .changed == true and
   .editId == "edit-test"' \
  "listing sync did not commit the exact planned content"
grep -Fq 'edit-test:commit' "$request_log" ||
  fail "listing sync commit did not commit its validated edit"

jq -c '{defaultLanguage:.details.defaultLanguage,
  contactEmail:"play@afoninsky.xyz",
  contactWebsite:"https://support.example.com", contactPhone:"+31 20 000 0000"}' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$details_fixture"
jq -c '{listings:(.listings | map(.video = (.video // "")))}' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$listings_fixture"
icon_sha="$(sha256sum "$repo_root/games/program-pulse/store-assets/icon.png" | awk '{print $1}')"
jq -n --arg sha256 "$icon_sha" '{images:[{sha256:$sha256}]}' >"$icon_images_fixture"
: >"$request_log"
noop_listing="$(run_google play listing sync program-pulse --commit \
  --confirm "$listing_confirmation")"
assert_jq "$noop_listing" \
  '.validated == true and .committed == false and
   .alreadySynchronized == true and .changed == false' \
  "listing sync did not handle an idempotent no-op"
if grep -Eq '^PUT |:commit' "$request_log"; then
  fail "idempotent listing sync made a durable mutation"
fi

complete_store="$test_root/complete-store.json"
data_safety_csv="$test_root/data-safety.csv"
data_safety_declaration="$test_root/data-safety-declaration.json"
content_rating_root="$test_root/publishing/play/content-rating"
content_rating_capture="$test_root/.gf/releases/program-pulse/$game_version_code/evidence/play-console/captures/content-rating.txt"
mkdir -p "$content_rating_root/questionnaires" "$content_rating_root/results" \
  "$(dirname "$content_rating_capture")"
git -C "$test_root/publishing" init -q
git -C "$test_root/publishing" config user.name "Games Factory Test"
git -C "$test_root/publishing" config user.email "games-factory-test@example.invalid"
printf '%s\n' \
  'Question ID (machine readable),Response ID (machine readable),Response value,Answer requirement,Human-friendly question label' \
  'PSL_DATA_COLLECTION_COLLECTS_PERSONAL_DATA,,FALSE,REQUIRED,Does your app collect or share any of the required user data types?' \
  >"$data_safety_csv"
jq -n --arg versionName "$game_version_name" --argjson versionCode "$game_version_code" '
  {
    "$schema": "../../../../schemas/play-data-safety-declaration.schema.json",
    schemaVersion: 1,
    package: "com.polarthread.one_flip_ahead",
    versionName: $versionName,
    versionCode: $versionCode,
    capabilityProfile: "local_only_no_sdk",
    dataPractices: {
      collectsOrSharesRequiredUserData: false,
      dataTypeResponseIds: []
    }
  }
' >"$data_safety_declaration"
contract_sha="$(jq -cS .automationContract "$game_state" | sha256sum | awk '{print $1}')"
content_rating_questionnaire_draft="$test_root/content-rating-questionnaire.json"
jq -n --arg contractSha "$contract_sha" --arg versionName "$game_version_name" \
  --argjson versionCode "$game_version_code" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-questionnaire.schema.json",
    schemaVersion:1,kind:"google-play-iarc-questionnaire-declaration",
    game:"program-pulse",package:"com.polarthread.one_flip_ahead",
    versionName:$versionName,versionCode:$versionCode,contractSha256:$contractSha,
    preparedAt:"2026-08-31T10:00:00Z",
    questionnaire:{authority:"IARC",surface:"Google Play Console",locale:"en-US",
      revisionReference:"Fixture questionnaire displayed by Play Console"},
    supportEmail:"play@afoninsky.xyz",
    answers:[{
      questionId:"FIXTURE.VIOLENCE",consoleQuestionId:null,
      prompt:"Does this app contain violence?",
      answer:{kind:"boolean",value:false,displayedValue:"No"},
      basis:{
        repositoryEvidence:[],
        factualBasis:"Synthetic test fixture with no violent content."}
    }]
  }
' >"$content_rating_questionnaire_draft"
content_rating_questionnaire_sha="$(sha256sum "$content_rating_questionnaire_draft" | awk '{print $1}')"
content_rating_questionnaire_relative="publishing/play/content-rating/questionnaires/$content_rating_questionnaire_sha.json"
content_rating_questionnaire="$test_root/$content_rating_questionnaire_relative"
mv -f -- "$content_rating_questionnaire_draft" "$content_rating_questionnaire"
chmod 0444 "$content_rating_questionnaire"
git -C "$test_root/publishing" add \
  "play/content-rating/questionnaires/$content_rating_questionnaire_sha.json"
git -C "$test_root/publishing" commit -qm "test: add IARC questionnaire fixture"
content_rating_answers_sha="$(jq -cS .answers "$content_rating_questionnaire" | sha256sum | awk '{print $1}')"
printf '%s\n' 'redacted IARC fixture result' >"$content_rating_capture"
chmod 0444 "$content_rating_capture"
content_rating_capture_sha="$(sha256sum "$content_rating_capture" | awk '{print $1}')"
content_rating_result_draft="$test_root/content-rating-result.json"
jq -n --arg contractSha "$contract_sha" \
  --arg versionName "$game_version_name" --argjson versionCode "$game_version_code" \
  --arg questionnairePath "$content_rating_questionnaire_relative" \
  --arg questionnaireSha "$content_rating_questionnaire_sha" \
  --arg answersSha "$content_rating_answers_sha" --arg captureSha "$content_rating_capture_sha" '
  {
    "$schema":"../../../../../../schemas/play-content-rating-result.schema.json",
    schemaVersion:1,kind:"google-play-iarc-content-rating-observation",
    game:"program-pulse",package:"com.polarthread.one_flip_ahead",
    versionName:$versionName,versionCode:$versionCode,contractSha256:$contractSha,
    playAppId:"4975012747391510692",
    questionnaire:{path:$questionnairePath,sha256:$questionnaireSha,
      canonicalAnswersSha256:$answersSha},
    submittedAt:"2026-08-31T10:05:00Z",observedAt:"2026-08-31T10:06:00Z",
    source:"agent_operated_console",reference:"Fixture Play Console IARC result",
    submissionAttestation:{exactQuestionnaireSubmitted:true,answersChangedInConsole:false},
    captures:{
      questionnaireSubmission:{kind:"redacted_screenshot",
        path:(".gf/releases/program-pulse/" + ($versionCode | tostring) + "/evidence/play-console/captures/content-rating.txt"),
        sha256:$captureSha,redacted:true},
      ratingResult:{kind:"redacted_screenshot",
        path:(".gf/releases/program-pulse/" + ($versionCode | tostring) + "/evidence/play-console/captures/content-rating.txt"),
        sha256:$captureSha,redacted:true}},
    certificateReference:"fixture-iarc-certificate",
    regionalRatings:[{
      ratingAuthorityId:"TEST",ratingAuthorityName:"Fixture Rating Authority",
      territories:["ZZ"],rating:"TEST 3+",descriptors:[],interactiveElements:[]
    }]
  }
' >"$content_rating_result_draft"
content_rating_result_sha="$(sha256sum "$content_rating_result_draft" | awk '{print $1}')"
content_rating_result_relative="publishing/play/content-rating/results/$content_rating_result_sha.json"
mv -f -- "$content_rating_result_draft" "$test_root/$content_rating_result_relative"
chmod 0444 "$test_root/$content_rating_result_relative"
git -C "$test_root/publishing" add \
  "play/content-rating/results/$content_rating_result_sha.json"
git -C "$test_root/publishing" commit -qm "test: add IARC result fixture"
jq '
  .assets.featureGraphic = "store-assets/feature-graphic.png" |
  .assets.phoneScreenshots = [
    "store-assets/arcade-kitchen.png",
    "store-assets/step-kitchen.png"
  ] |
  .dataSafetyCsv = "data-safety.csv" |
  .dataSafetyDeclaration = "data-safety-declaration.json" |
  .contentRatingQuestionnaire = $questionnaire |
  .contentRatingResult = $result |
  .privacyPolicyUrl = $privacyPolicy
' --arg questionnaire "$content_rating_questionnaire_relative" \
  --arg result "$content_rating_result_relative" \
  --arg privacyPolicy "$(jq -r .publisherProfile.privacyPolicyUrl \
    "$repo_root/config/release-automation.json")" \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$complete_store"
: >"$request_log"
complete_plan="$(GF_PLAY_STORE_MANIFEST="$complete_store" \
  run_google play listing plan program-pulse)"
complete_confirmation="$(jq -r .commitConfirmation <<<"$complete_plan")"
assert_jq "$complete_plan" '
  .changed == true and .changedInEdit == true and .changedDataSafety == true and
  .changedAssetScopes == [
    {"imageType":"featureGraphic","language":"en-US"},
    {"imageType":"phoneScreenshots","language":"en-US"}
  ] and
  (.desired.assets | map(.images[].sha256) | flatten | length) == 4 and
  (.desired.dataSafetyCsv.sha256 | test("^[0-9a-f]{64}$")) and
  (.desired.dataSafetyCsv.canonicalDeclarationSha256 | test("^[0-9a-f]{64}$")) and
  (.desired.dataSafetyCsv.capabilityInventorySha256 | test("^[0-9a-f]{64}$")) and
  (.desired.dataSafetyCsv.androidReleasePolicySha256 | test("^[0-9a-f]{64}$")) and
  (.desired.dataSafetyCsv.requestBodySha256 | test("^[0-9a-f]{64}$")) and
  .desired.dataSafetyCsv.dataPractices == {
    "collectsOrSharesRequiredUserData":false,"dataTypeResponseIds":[]
  } and
  .repositoryReadiness.repositoryInputsComplete == true and
  .repositoryReadiness.consoleAutomation == "authenticated_browser" and
  .repositoryReadiness.consoleOnlyReadiness.privacyPolicy.status == "AUTO_PENDING" and
  .repositoryReadiness.consoleOnlyReadiness.contentRating.status == "COMPLETE" and
  (.repositoryReadiness.contentRating.questionnaire.sha256 | test("^[0-9a-f]{64}$")) and
  (.repositoryReadiness.contentRating.questionnaire.canonicalAnswersSha256 |
    test("^[0-9a-f]{64}$")) and
  (.repositoryReadiness.contentRating.result.sha256 | test("^[0-9a-f]{64}$")) and
  .desired.consoleOnlyInputs.contentRating.complete == true
' "complete listing plan did not bind assets, Data Safety, and Console readiness"
[[ "$complete_confirmation" != "$listing_confirmation" ]] ||
  fail "listing confirmation hash did not bind versioned assets and Data Safety"
[[ "$(jq -r .desired.dataSafetyCsv.capabilityPolicySha256 <<<"$complete_plan")" == "$(jq -r .automationContract.capabilityPolicy.releaseProfileSha256 "$game_state")" ]] ||
  fail "Data Safety record did not retain the bound release capability-profile hash"
[[ "$(jq -r .desired.dataSafetyCsv.androidReleasePolicySha256 <<<"$complete_plan")" == "$(jq -r .automationContract.capabilityPolicy.androidProfileSha256 "$game_state")" ]] ||
  fail "Data Safety record did not retain the bound Android capability-profile hash"

questionnaire_only_store="$test_root/questionnaire-only-store.json"
jq '.contentRatingResult=null' "$complete_store" >"$questionnaire_only_store"
questionnaire_only_plan="$(GF_PLAY_STORE_MANIFEST="$questionnaire_only_store" \
  run_google play listing plan program-pulse)"
assert_jq "$questionnaire_only_plan" '
  .repositoryReadiness.repositoryInputsComplete == false and
  .repositoryReadiness.consoleOnlyPendingRepositoryInputs == [
    "contentRatingResult: observed IARC regional ratings and certificate"] and
  .repositoryReadiness.consoleOnlyReadiness.contentRating.status == "AUTO_PENDING" and
  .repositoryReadiness.contentRating.status == "questionnaire_prepared"
' "prepared IARC questionnaire was not classified as agent-owned browser work"

unpaired_data_safety_store="$test_root/unpaired-data-safety-store.json"
jq 'del(.dataSafetyDeclaration)' "$complete_store" >"$unpaired_data_safety_store"
: >"$request_log"
assert_fails "Play store inputs do not match" \
  env GF_PLAY_STORE_MANIFEST="$unpaired_data_safety_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "unpaired Data Safety inputs reached Google authentication or APIs"

malformed_csv="$test_root/malformed-data-safety.csv"
malformed_store="$test_root/malformed-data-safety-store.json"
printf '%s\n' 'this is prose,not a Play Data Safety export' >"$malformed_csv"
jq '.dataSafetyCsv = "malformed-data-safety.csv"' "$complete_store" >"$malformed_store"
: >"$request_log"
assert_fails "Data Safety CSV header does not match" \
  env GF_PLAY_STORE_MANIFEST="$malformed_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "malformed Data Safety CSV reached Google authentication or APIs"

conflicting_declaration="$test_root/conflicting-data-safety-declaration.json"
conflicting_declaration_store="$test_root/conflicting-data-safety-declaration-store.json"
jq '.dataPractices.collectsOrSharesRequiredUserData = true' \
  "$data_safety_declaration" >"$conflicting_declaration"
jq '.dataSafetyDeclaration = "conflicting-data-safety-declaration.json"' \
  "$complete_store" >"$conflicting_declaration_store"
: >"$request_log"
assert_fails "Data Safety declaration conflicts with parsed CSV answers" \
  env GF_PLAY_STORE_MANIFEST="$conflicting_declaration_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "CSV/declaration conflict reached Google authentication or APIs"

contract_conflicting_declaration="$test_root/contract-conflicting-data-safety-declaration.json"
contract_conflicting_store="$test_root/contract-conflicting-data-safety-store.json"
jq '.package = "com.example.unapproved"' \
  "$data_safety_declaration" >"$contract_conflicting_declaration"
jq '.dataSafetyDeclaration = "contract-conflicting-data-safety-declaration.json"' \
  "$complete_store" >"$contract_conflicting_store"
: >"$request_log"
assert_fails "Data Safety declaration does not match its schema or release identity" \
  env GF_PLAY_STORE_MANIFEST="$contract_conflicting_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "release-contract-conflicting Data Safety input reached Google authentication or APIs"

collecting_csv="$test_root/collecting-data-safety.csv"
collecting_declaration="$test_root/collecting-data-safety-declaration.json"
collecting_store="$test_root/collecting-data-safety-store.json"
printf '%s\n' \
  'Question ID (machine readable),Response ID (machine readable),Response value,Answer requirement,Human-friendly question label' \
  'PSL_DATA_COLLECTION_COLLECTS_PERSONAL_DATA,,TRUE,REQUIRED,Does your app collect or share any of the required user data types?' \
  'PSL_DATA_TYPES_PERSONAL,PSL_NAME,TRUE,MULTIPLE_CHOICE,Personal info - Name' \
  >"$collecting_csv"
jq '
  .dataPractices.collectsOrSharesRequiredUserData = true |
  .dataPractices.dataTypeResponseIds = ["PSL_NAME"]
' "$data_safety_declaration" >"$collecting_declaration"
jq '
  .dataSafetyCsv = "collecting-data-safety.csv" |
  .dataSafetyDeclaration = "collecting-data-safety-declaration.json"
' "$complete_store" >"$collecting_store"
: >"$request_log"
assert_fails "Data Safety answers conflict with the approved capability profile" \
  env GF_PLAY_STORE_MANIFEST="$collecting_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "capability-conflicting Data Safety answers reached Google authentication or APIs"

: >"$request_log"
assert_fails "current capability inventory cannot support Data Safety declarations" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" GF_TEST_CAPABILITY_PROFILE=networked \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
[[ ! -s "$request_log" ]] ||
  fail "conflicting capability inventory reached Google authentication or APIs"

: >"$request_log"
: >"$authority_log"
complete_content_sha="$(jq -r .apiContentSha256 <<<"$complete_plan")"
complete_body_sha="$(jq -r .desired.dataSafetyCsv.requestBodySha256 <<<"$complete_plan")"
prepare_apply_capability listing-complete '' \
  submit_evidence_derived_test_declarations "$complete_body_sha" \
  update_play_listing "$complete_content_sha"
assert_fails "denied test-declaration authority" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" \
  GF_TEST_DENY_DATA_SAFETY_AUTHORITY=1 \
  "$repo_root/tool/gf-google" play listing sync program-pulse --commit \
  --confirm "$complete_confirmation"
grep -Fxq "authorize program-pulse update_play_listing --plan $GF_RELEASE_PLAN" "$authority_log" ||
  fail "listing authority was not checked before Data Safety authority"
if [[ -s "$request_log" ]]; then
  fail "missing Data Safety authority allowed a Google edit or Data Safety mutation"
fi

: >"$request_log"
validated_complete="$(GF_PLAY_STORE_MANIFEST="$complete_store" \
  run_google play listing sync program-pulse --validate-only)"
assert_jq "$validated_complete" '
  .validated == true and .committed == false and .editValidated == true and
  .dataSafetyValidation.present == true and
  .dataSafetyValidation.preflightComplete == true and
  .dataSafetyValidation.playAccepted == false and
  .dataSafetyValidation.checks.playCsvStructureAndSemantics == true and
  .dataSafetyValidation.checks.declarationModelMatchesCsv == true and
  .dataSafetyValidation.checks.approvedReleaseContractMatches == true and
  .dataSafetyValidation.checks.capabilityPolicyAndInventoryMatch == true and
  .dataSafetyValidation.checks.exactRequestBodyBound == true and
  .dataSafetyValidation.apiMutationAttempted == false
' "complete listing validate-only did not preserve the Data Safety boundary"
grep -Fq '/featureGraphic?uploadType=media' "$request_log" ||
  fail "validate-only did not upload the planned feature graphic inside its edit"
[[ "$(grep -Fc '/phoneScreenshots?uploadType=media' "$request_log")" == 2 ]] ||
  fail "validate-only did not upload both planned phone screenshots"
if grep -Fq '/dataSafety' "$request_log"; then
  fail "validate-only submitted Data Safety outside the disposable edit"
fi
grep -Fxq \
  "authorize program-pulse submit_evidence_derived_test_declarations --plan $GF_RELEASE_PLAN" \
  "$authority_log" ||
  fail "unsynchronized Data Safety was not separately contract-authorized"

ambiguous_receipt="$(jq -r .current.dataSafetyCsv.receiptPath <<<"$complete_plan")"
[[ ! -e "$ambiguous_receipt" ]] || fail "ambiguous test receipt unexpectedly existed"
: >"$request_log"
assert_fails "Data Safety submission outcome is unknown" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" GF_TEST_FAIL_DATA_SAFETY=1 \
  "$repo_root/tool/gf-google" play listing sync program-pulse --commit \
  --confirm "$complete_confirmation"
[[ ! -e "$ambiguous_receipt" ]] ||
  fail "ambiguous Data Safety failure wrote a false success receipt"
[[ "$(grep -Fc '/dataSafety' "$request_log")" == 1 ]] ||
  fail "ambiguous Data Safety attempt did not issue exactly one request"

: >"$request_log"
committed_complete="$(GF_PLAY_STORE_MANIFEST="$complete_store" \
  run_google play listing sync program-pulse --commit --confirm "$complete_confirmation")"
assert_jq "$committed_complete" '
  .validated == true and .committed == true and .editCommitted == true and
  .dataSafetySubmission.attempted == true and
  .dataSafetySubmission.succeeded == true and
  .dataSafetySubmission.retrySafeForExactContent == true and
  .dataSafetySubmission.editCommittedBeforeSubmission == true and
  .dataSafetySubmission.receipt.synchronized == true and
  .dataSafetySubmission.receipt.basis == "retained_success_receipt"
' "complete listing commit did not capture Data Safety retry evidence"
commit_line="$(grep -n 'edit-test:commit' "$request_log" | tail -1 | cut -d: -f1)"
data_safety_line="$(grep -n '/dataSafety' "$request_log" | tail -1 | cut -d: -f1)"
[[ -n "$commit_line" && -n "$data_safety_line" && "$data_safety_line" -gt "$commit_line" ]] ||
  fail "Data Safety was not submitted after the validated Play edit committed"
first_csv_sha="$(jq -r .desired.dataSafetyCsv.sha256 <<<"$committed_complete")"
first_declaration_sha="$(jq -r .desired.dataSafetyCsv.canonicalDeclarationSha256 <<<"$committed_complete")"
first_request_body_sha="$(jq -r .desired.dataSafetyCsv.requestBodySha256 <<<"$committed_complete")"
first_receipt="$(jq -r .dataSafetySubmission.receipt.receiptPath <<<"$committed_complete")"
[[ "$first_receipt" == "$test_root/releases/program-pulse/$game_version_code/evidence/play-listing/data-safety/$first_csv_sha/$first_declaration_sha/$first_request_body_sha/receipt.json" ]] ||
  fail "Data Safety receipt was not stored under its game/version/content address"
[[ "$(jq -r .versionName "$first_receipt")" == "$game_version_name" &&
  "$(jq -r .versionCode "$first_receipt")" == "$game_version_code" ]] ||
  fail "retained Data Safety success receipt did not use the active game version"
assert_jq "$(<"$first_receipt")" '
  .schemaVersion == 3 and .kind == "google-play-data-safety-success" and
  .success == true and .game == "program-pulse" and
  .package == "com.polarthread.one_flip_ahead" and
  (.csvSha256 | test("^[0-9a-f]{64}$")) and
  (.declarationSha256 | test("^[0-9a-f]{64}$")) and
  (.canonicalDeclarationSha256 | test("^[0-9a-f]{64}$")) and
  (.releaseContractSha256 | test("^[0-9a-f]{64}$")) and
  (.capabilityPolicySha256 | test("^[0-9a-f]{64}$")) and
  (.androidReleasePolicySha256 | test("^[0-9a-f]{64}$")) and
  .capabilityProfile == "local_only_no_sdk" and
  (.capabilityInventorySha256 | test("^[0-9a-f]{64}$")) and
  .dataPractices == {
    "collectsOrSharesRequiredUserData":false,"dataTypeResponseIds":[]
  } and
  (.requestBodySha256 | test("^[0-9a-f]{64}$")) and
  (.responseHttpStatus == 200) and
  (.responseSha256 | test("^[0-9a-f]{64}$")) and
  (.responseEvidenceSha256 | test("^[0-9a-f]{64}$"))
' "retained Data Safety success receipt was incomplete"
[[ "$(stat -c %a "$first_receipt")" == 444 &&
  "$(stat -c %h "$first_receipt")" == 1 &&
  "$(stat -c %u "$first_receipt")" == "$(id -u)" ]] ||
  fail "Data Safety success receipt was not retained as a private immutable single-link file"
first_receipt_sha="$(sha256sum "$first_receipt" | awk '{print $1}')"

: >"$request_log"
chmod 0644 "$first_receipt"
assert_fails "receipt ownership, links, or permissions are unsafe" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
chmod 0444 "$first_receipt"
if [[ -s "$request_log" ]]; then
  fail "writable Data Safety receipt reached Google APIs"
fi

receipt_backup="$first_receipt.backup"
cp -p -- "$first_receipt" "$receipt_backup"
receipt_tmp="$first_receipt.tmp"
jq '.submittedAt = "2999-01-01T00:00:00Z"' "$first_receipt" >"$receipt_tmp"
chmod 0444 "$receipt_tmp"
mv -f -T -- "$receipt_tmp" "$first_receipt"
: >"$request_log"
assert_fails "submittedAt is outside the accepted nonfuture range" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
mv -f -T -- "$receipt_backup" "$first_receipt"
if [[ -s "$request_log" ]]; then
  fail "future-dated Data Safety receipt reached Google APIs"
fi
[[ "$(sha256sum "$first_receipt" | awk '{print $1}')" == "$first_receipt_sha" ]] ||
  fail "Data Safety receipt integrity tests did not restore the exact success evidence"

cp -p -- "$first_receipt" "$receipt_backup"
jq '.responseSha256 = "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"' \
  "$first_receipt" >"$receipt_tmp"
chmod 0444 "$receipt_tmp"
mv -f -T -- "$receipt_tmp" "$first_receipt"
: >"$request_log"
assert_fails "invalid or mismatched immutable Data Safety success receipt" \
  env GF_PLAY_STORE_MANIFEST="$complete_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
mv -f -T -- "$receipt_backup" "$first_receipt"
if [[ -s "$request_log" ]]; then
  fail "response-fabricated Data Safety receipt reached Google APIs"
fi

feature_sha="$(sha256sum "$repo_root/games/program-pulse/store-assets/feature-graphic.png" | awk '{print $1}')"
screenshot_one_sha="$(sha256sum "$repo_root/games/program-pulse/store-assets/arcade-kitchen.png" | awk '{print $1}')"
screenshot_two_sha="$(sha256sum "$repo_root/games/program-pulse/store-assets/step-kitchen.png" | awk '{print $1}')"
jq -n --arg sha256 "$feature_sha" '{images:[{sha256:$sha256}]}' >"$feature_images_fixture"
jq -n --arg first "$screenshot_one_sha" --arg second "$screenshot_two_sha" \
  '{images:[{sha256:$first},{sha256:$second}]}' >"$screenshot_images_fixture"
: >"$request_log"
complete_noop_plan="$(GF_PLAY_STORE_MANIFEST="$complete_store" \
  run_google play listing plan program-pulse)"
assert_jq "$complete_noop_plan" '
  .changed == false and .changedInEdit == false and .changedDataSafety == false and
  .current.dataSafetyCsv.synchronized == true and
  .current.dataSafetyCsv.basis == "retained_success_receipt"
' "matching Data Safety receipt did not clear perpetual listing drift"
: >"$request_log"
complete_noop_sync="$(GF_PLAY_STORE_MANIFEST="$complete_store" \
  run_google play listing sync program-pulse --commit --confirm "$complete_confirmation")"
assert_jq "$complete_noop_sync" '
  .changed == false and .alreadySynchronized == true and
  .committed == false and .current.dataSafetyCsv.synchronized == true
' "matching Data Safety receipt did not make sync idempotent"
if grep -Eq '^PUT |:commit|/dataSafety|uploadType=media' "$request_log"; then
  fail "Data Safety receipt-backed no-op made a retained mutation"
fi

[[ "$(sha256sum "$first_receipt" | awk '{print $1}')" == "$first_receipt_sha" ]] ||
  fail "Data Safety retry/no-op handling modified an immutable success receipt"

bad_store="$test_root/bad-store.json"
jq '.listings[0].title = "Unapproved title"' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$bad_store"
: >"$request_log"
assert_fails "default Play listing title must match play_app_name" \
  env GF_PLAY_STORE_MANIFEST="$bad_store" \
  "$repo_root/tool/gf-google" play listing sync program-pulse --validate-only
if grep -Fq '/edits' "$request_log"; then
  fail "invalid listing inputs opened a Play edit"
fi
: >"$request_log"
assert_fails "default Play listing title must match play_app_name" \
  env GF_PLAY_STORE_MANIFEST="$bad_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
if grep -Fq '/edits' "$request_log"; then
  fail "invalid listing plan opened a Play edit"
fi

missing_privacy_store="$test_root/missing-privacy-store.json"
jq 'del(.privacyPolicyUrl)' \
  "$repo_root/games/program-pulse/publishing/play/store.json" >"$missing_privacy_store"
: >"$request_log"
assert_fails "Play store inputs do not match" \
  env GF_PLAY_STORE_MANIFEST="$missing_privacy_store" \
  "$repo_root/tool/gf-google" play listing plan program-pulse
if grep -Fq '/edits' "$request_log"; then
  fail "listing plan with implicit privacy-policy state opened a Play edit"
fi

: >"$request_log"
assert_fails "commit confirmation mismatch" \
  run_google play listing sync program-pulse --commit \
  --confirm 'listing:com.polarthread.one_flip_ahead:wrong'
if grep -Fq '/edits' "$request_log"; then
  fail "mismatched listing confirmation opened a Play edit"
fi

printf '%s\n' '{"tracks":[]}' >"$tracks_fixture"
printf '%s\n' \
  '{"googleGroups":["old@example.com","Keep@Example.com"]}' >"$testers_fixture"
: >"$request_log"
plan="$(run_google play testers plan program-pulse alpha \
  --group BETA@example.com --group keep@example.com --group beta@example.com)"
assert_jq "$plan" '
  .currentGoogleGroups == ["keep@example.com", "old@example.com"] and
  .desiredGoogleGroups == ["beta@example.com", "keep@example.com"] and
  .addGoogleGroups == ["beta@example.com"] and
  .removeGoogleGroups == ["old@example.com"] and
  .changed == true and
  .commitConfirmation ==
    "testers:com.polarthread.one_flip_ahead:alpha:beta@example.com,keep@example.com"
' "tester plan was not normalized and deterministic"

: >"$request_log"
validated="$(run_google play testers sync program-pulse alpha \
  --group beta@example.com --group keep@example.com --validate-only)"
assert_jq "$validated" \
  '.validated == true and .committed == false and
   .temporaryEditDeleted == true and .changed == true' \
  "tester validate-only did not report a discarded change"
grep -Fq 'PUT https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/testers/alpha' \
  "$request_log" || fail "tester validate-only did not exercise edits.testers update"
grep -Fq '"googleGroups":["beta@example.com","keep@example.com"]' "$request_log" ||
  fail "tester sync sent an unexpected request body"
if grep -Fq 'edit-test:commit' "$request_log"; then
  fail "tester validate-only committed its temporary edit"
fi
grep -Eq '^authorize program-pulse assign_configured_tester_group --plan /' "$authority_log" ||
  fail "tester sync bypassed a validated release plan"

release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
clear_apply_capability
: >"$request_log"
assert_fails "requires an active journaled release apply capability" \
  run_google play testers sync program-pulse alpha \
  --group keep@example.com --group beta@example.com --commit \
  --confirm 'testers:com.polarthread.one_flip_ahead:alpha:beta@example.com,keep@example.com'
if [[ -s "$request_log" ]]; then
  fail "unjournaled tester commit reached Google APIs"
fi
prepare_apply_capability tester-apply "$GF_RELEASE_PLAN" \
  assign_configured_tester_group "$release_plan_sha"
: >"$request_log"
committed_testers="$(run_google play testers sync program-pulse alpha \
  --group keep@example.com --group beta@example.com --commit \
  --confirm 'testers:com.polarthread.one_flip_ahead:alpha:beta@example.com,keep@example.com')"
assert_jq "$committed_testers" \
  '.validated == true and .committed == true and .changed == true and
   .editId == "edit-test"' \
  "tester sync did not commit the exact planned groups"
grep -Fq 'edit-test:commit' "$request_log" ||
  fail "tester sync commit did not commit its validated edit"

printf '%s\n' \
  '{"googleGroups":["beta@example.com","keep@example.com"]}' >"$testers_fixture"
: >"$request_log"
noop="$(run_google play testers sync program-pulse alpha \
  --group keep@example.com --group beta@example.com --commit \
  --confirm 'testers:com.polarthread.one_flip_ahead:alpha:beta@example.com,keep@example.com')"
assert_jq "$noop" \
  '.validated == true and .committed == false and
   .alreadySynchronized == true and .changed == false' \
  "tester sync did not handle an idempotent no-op"
if grep -Eq '^PUT .*/testers/|:commit' "$request_log"; then
  fail "idempotent tester sync made a durable mutation"
fi

assert_fails "production does not support tester groups" \
  run_google play testers status program-pulse production
assert_fails "invalid Google Group email" \
  run_google play testers plan program-pulse alpha --group invalid..group@example.com

printf '%s' 'offline deterministic AAB fixture' >"$artifact"
artifact_sha256="$(sha256sum "$artifact" | awk '{print $1}')"
printf '%s\n' '{"tracks":[]}' >"$tracks_fixture"
: >"$request_log"
assert_fails "production publishing requires separate owner authorization" \
  run_google play publish program-pulse production completed \
  --artifact "$artifact" --validate-only
if [[ -s "$request_log" ]]; then
  fail "production publish rejection reached Google APIs"
fi

release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
prepare_apply_capability internal-apply "$GF_RELEASE_PLAN" \
  upload_internal "$release_plan_sha" \
  verify_play_generated_apks "$release_plan_sha"
: >"$request_log"
: >"$authority_log"
generated_receipt="$(run_google play generated-apks download-universal \
  program-pulse "$game_version_code" --source-aab-sha "$source_aab_sha" --track internal)"
[[ "$(jq -r .versionName <<<"$generated_receipt")" == "$game_version_name" &&
  "$(jq -r .versionCode <<<"$generated_receipt")" == "$game_version_code" ]] ||
  fail "generated universal APK receipt did not use the active game version"
assert_jq "$generated_receipt" '
  .schemaVersion == 1 and .game == "program-pulse" and
  .package == "com.polarthread.one_flip_ahead" and .sourceAabSha256 ==
    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" and
  .track == "internal" and .playAppId == "4975012747391510692" and
  (.artifactSha256 | test("^[0-9a-f]{64}$")) and .reused == false
' "generated universal APK receipt was not bound to the release plan"
generated_artifact="$(jq -r .artifact <<<"$generated_receipt")"
[[ -f "$generated_artifact" && -f "$generated_artifact.sha256" &&
  -f "$generated_artifact.receipt.json" ]] ||
  fail "generated universal APK evidence files were not retained"
unzip -tqq "$generated_artifact" >/dev/null ||
  fail "retained generated universal APK is invalid"
grep -Eq '^authorize program-pulse verify_play_generated_apks --plan /' "$authority_log" ||
  fail "generated universal APK download bypassed its validated release plan"
grep -Fq "/generatedApks/$game_version_code/downloads/universal%3Aone-flip-ahead%3A$game_version_code:download?alt=media" "$request_log" ||
  fail "generated universal APK download did not use the certificate-selected download ID"

: >"$request_log"
reused_receipt="$(run_google play generated-apks download-universal \
  program-pulse "$game_version_code" --source-aab-sha "$source_aab_sha" --track internal)"
assert_jq "$reused_receipt" '.reused == true' \
  "generated universal APK exact-evidence reuse was not idempotent"
[[ "$(jq -r .artifact <<<"$reused_receipt")" == "$generated_artifact" ]] ||
  fail "generated universal APK reuse returned a different artifact"
if grep -Fq ':download' "$request_log"; then
  fail "generated universal APK was downloaded again despite exact retained evidence"
fi

saved_apply_capability="$GF_RELEASE_APPLY_CAPABILITY"
saved_apply_result="$GF_RELEASE_APPLY_RESULT"
clear_apply_capability
: >"$request_log"
assert_fails "requires an active journaled release apply capability" \
  run_google play generated-apks download-universal program-pulse "$game_version_code" \
  --source-aab-sha "$source_aab_sha" --track internal
if [[ -s "$request_log" ]]; then
  fail "unjournaled generated-APK evidence reuse reached Google APIs"
fi
export GF_RELEASE_APPLY_CAPABILITY="$saved_apply_capability"
export GF_RELEASE_APPLY_RESULT="$saved_apply_result"

: >"$request_log"
assert_fails "generated APK inputs do not match the validated upload or legacy promotion plan" \
  run_google play generated-apks download-universal program-pulse "$game_version_code" \
  --source-aab-sha bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  --track internal
if [[ -s "$request_log" ]]; then
  fail "generated APK plan mismatch reached Google APIs"
fi

jq '.requestedTrack = "closed" | .mode = "promote" |
  .sourceTrack = "internal" | .track = "alpha"' \
  "$test_root/release-plan.json" >"$test_root/release-plan-promote.json"
mv -f -- "$test_root/release-plan-promote.json" "$test_root/release-plan.json"
release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
prepare_apply_capability legacy-generated-apply "$GF_RELEASE_PLAN" \
  verify_play_generated_apks "$release_plan_sha"
: >"$request_log"
legacy_generated_receipt="$(run_google play generated-apks download-universal \
  program-pulse "$game_version_code" --source-aab-sha "$source_aab_sha" --track internal)"
assert_jq "$legacy_generated_receipt" '.reused == true and .track == "internal"' \
  "legacy already-internal promotion plan could not reuse generated APK evidence"
jq '.requestedTrack = "internal" | .mode = "upload" |
  del(.sourceTrack) | .track = "internal"' \
  "$test_root/release-plan.json" >"$test_root/release-plan-upload.json"
mv -f -- "$test_root/release-plan-upload.json" "$test_root/release-plan.json"

release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
clear_apply_capability
: >"$request_log"
assert_fails "requires an active journaled release apply capability" \
  run_google play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed"
if [[ -s "$request_log" ]]; then
  fail "unjournaled artifact publish reached Google APIs"
fi
prepare_apply_capability publish-apply "$GF_RELEASE_PLAN" \
  upload_internal "$release_plan_sha"
wrong_release_plan="$test_root/wrong-release-plan.json"
jq '.artifactSha256 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"' \
  "$GF_RELEASE_PLAN" >"$wrong_release_plan"
: >"$request_log"
assert_fails "capability is stale, mismatched" \
  env GF_RELEASE_PLAN="$wrong_release_plan" \
  "$repo_root/tool/gf-google" play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed"
if [[ -s "$request_log" ]]; then
  fail "wrong-plan artifact capability reached Google APIs"
fi
capability_result="$GF_RELEASE_APPLY_RESULT"
capability_tmp="$capability_result.tmp"
jq '.status = "complete"' "$capability_result" >"$capability_tmp"
chmod 0600 "$capability_tmp"
mv -f -T -- "$capability_tmp" "$capability_result"
: >"$request_log"
assert_fails "capability is stale, mismatched" \
  run_google play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed"
if [[ -s "$request_log" ]]; then
  fail "completed apply capability reached Google APIs"
fi
prepare_apply_capability publish-stale "$GF_RELEASE_PLAN" \
  upload_internal "$release_plan_sha"
capability_result="$GF_RELEASE_APPLY_RESULT"
capability_tmp="$capability_result.tmp"
jq '.startedAt = "2020-01-01T00:00:00Z"' "$capability_result" >"$capability_tmp"
chmod 0600 "$capability_tmp"
mv -f -T -- "$capability_tmp" "$capability_result"
: >"$request_log"
assert_fails "journal is stale" \
  run_google play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed"
if [[ -s "$request_log" ]]; then
  fail "stale apply capability reached Google APIs"
fi
prepare_apply_capability publish-apply-final "$GF_RELEASE_PLAN" \
  upload_internal "$release_plan_sha"
: >"$request_log"
committed_release="$(run_google play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed")"
assert_jq "$committed_release" \
  ".validated == true and .committed == true and
   .artifactSha256 == \"$artifact_sha256\" and .editId == \"edit-test\"" \
  "artifact-bound publish confirmation did not commit"
grep -Fq 'edit-test:commit' "$request_log" ||
  fail "artifact-bound publish did not commit its validated edit"
grep -Fq "\"name\":\"$game_version_name\"" "$request_log" ||
  fail "artifact-bound publish did not label the track release with the exact version name"
grep -Eq '^authorize program-pulse upload_internal --plan /' "$authority_log" ||
  fail "artifact publish bypassed a validated release plan"

# Direct closed delivery uploads the AAB, exact-replaces the approved tester
# group, updates Alpha, validates, and commits one Play edit.
jq '.requestedTrack = "closed" | .mode = "direct_upload" |
  .sourceTrack = null | .track = "alpha" | .releaseStatus = "completed" |
  .testerGroup = "factory-testers@example.com"' \
  "$test_root/release-plan.json" >"$test_root/release-plan-direct.json"
mv -f -- "$test_root/release-plan-direct.json" "$test_root/release-plan.json"
release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
prepare_apply_capability direct-closed-apply "$GF_RELEASE_PLAN" \
  assign_configured_tester_group "$release_plan_sha" \
  start_closed_test "$release_plan_sha"
: >"$request_log"
: >"$authority_log"
direct_release="$(run_google play publish program-pulse alpha completed \
  --artifact "$artifact" --group factory-testers@example.com --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:alpha:completed:factory-testers@example.com")"
assert_jq "$direct_release" '
  .validated == true and .committed == true and .track == "alpha" and
  .testerGroup == "factory-testers@example.com" and .editId == "edit-test"
' "direct closed publish did not commit the exact track and tester group"
[[ "$(grep -c 'edit-test:commit' "$request_log")" == 1 ]] ||
  fail "direct closed publish did not commit exactly one Play edit"
grep -Fq '/testers/alpha' "$request_log" ||
  fail "direct closed publish did not update Alpha testers in the same edit"
grep -Fq '/tracks/alpha' "$request_log" ||
  fail "direct closed publish did not update Alpha in the same edit"
grep -Eq '^authorize program-pulse (assign_configured_tester_group|start_closed_test) --plan /' \
  "$authority_log" || fail "direct closed publish bypassed plan-bound authority"

jq '.requestedTrack = "internal" | .mode = "upload" |
  del(.sourceTrack, .testerGroup, .releaseStatus) | .track = "internal"' \
  "$test_root/release-plan.json" >"$test_root/release-plan-upload.json"
mv -f -- "$test_root/release-plan-upload.json" "$test_root/release-plan.json"
release_plan_sha="$(sha256sum "$GF_RELEASE_PLAN" | awk '{print $1}')"
prepare_apply_capability publish-direnv "$GF_RELEASE_PLAN" \
  upload_internal "$release_plan_sha"

# The normal host path may acquire the 1Password token through direnv.  The
# apply authority must survive only that controlled re-exec, then disappear
# from every credential-adjacent, hashing, authority, and network child.
# The fake direnv supplies an offline token; never copy a real envrc.
install -m 0600 /dev/null "$repo_root/.envrc"
: >"$GF_TEST_DIRENV_LOG"
: >"$request_log"
direnv_committed_release="$(env -u OP_SERVICE_ACCOUNT_TOKEN -u OP_CONNECT_TOKEN \
  -u GF_DIRENV_ACTIVE \
  "$repo_root/tool/gf-google" play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:$artifact_sha256:internal:completed")"
assert_jq "$direnv_committed_release" \
  '.validated == true and .committed == true and .editId == "edit-test"' \
  'direnv re-exec did not preserve the exact journaled publish authority'
grep -Fq 'direct_upload) release_action=start_closed_test' "$repo_root/tool/gf" ||
  fail 'release-check maps a direct closed plan to legacy internal-upload authority'
[[ "$(wc -l <"$GF_TEST_DIRENV_LOG" | tr -d ' ')" == 1 ]] ||
  fail 'journaled publish did not use exactly one controlled direnv re-exec'
grep -Fq 'edit-test:commit' "$request_log" ||
  fail 'direnv-authorized publish did not reach the exact edit commit'

jq -n --arg versionName "$game_version_name" --arg versionCode "$game_version_code" '
  {track:"internal",releases:[{
    name:$versionName,versionCodes:[$versionCode],status:"completed"}]}
' >"$source_track_fixture"
: >"$request_log"
: >"$authority_log"
promoted_release="$(run_google play promote program-pulse internal alpha "$game_version_code" completed \
  --validate-only)"
assert_jq "$promoted_release" \
  ".validated == true and .committed == false and
   .sourceTrack == \"internal\" and .targetTrack == \"alpha\" and
   .versionCode == $game_version_code" \
  "testing-track promotion was not preserved"
grep -Fq 'PUT https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.polarthread.one_flip_ahead/edits/edit-test/tracks/alpha' \
  "$request_log" || fail "testing-track promotion did not update alpha"
if grep -Fq 'edit-test:commit' "$request_log"; then
  fail "promotion validate-only committed its temporary edit"
fi
grep -Eq '^authorize program-pulse start_closed_test --plan /' "$authority_log" ||
  fail "testing-track promotion bypassed the committed release contract"

clear_apply_capability
: >"$request_log"
assert_fails "requires an active journaled release apply capability" \
  run_google play promote program-pulse internal alpha "$game_version_code" completed --commit \
  --confirm "promote:com.polarthread.one_flip_ahead:$game_version_code:internal:alpha:completed"
if [[ -s "$request_log" ]]; then
  fail "unjournaled promotion commit reached Google APIs"
fi
prepare_apply_capability closed-apply "$GF_RELEASE_PLAN" \
  start_closed_test "$release_plan_sha"
: >"$request_log"
promoted_commit="$(run_google play promote program-pulse internal alpha "$game_version_code" completed \
  --commit --confirm "promote:com.polarthread.one_flip_ahead:$game_version_code:internal:alpha:completed")"
assert_jq "$promoted_commit" \
  '.validated == true and .committed == true and .editId == "edit-test"' \
  "journaled promotion did not commit"
grep -Fq 'edit-test:commit' "$request_log" ||
  fail "journaled promotion did not commit its validated edit"

: >"$request_log"
assert_fails "internal release primitive" \
  env GF_RELEASE_PLAN= "$repo_root/tool/gf-google" play testers sync program-pulse alpha \
  --group beta@example.com --validate-only
if [[ -s "$request_log" ]]; then
  fail "unorchestrated tester mutation reached Google APIs"
fi

: >"$request_log"
assert_fails "production promotion requires separate owner authorization" \
  run_google play promote program-pulse production alpha "$game_version_code" completed --validate-only
assert_fails "production promotion requires separate owner authorization" \
  run_google play promote program-pulse internal production "$game_version_code" completed --validate-only
if [[ -s "$request_log" ]]; then
  fail "production promotion rejection reached Google APIs"
fi

: >"$request_log"
assert_fails "commit confirmation mismatch" \
  run_google play publish program-pulse internal completed \
  --artifact "$artifact" --commit \
  --confirm "publish:com.polarthread.one_flip_ahead:$game_version_code:wrong:internal:completed"
if grep -Fq '/edits' "$request_log"; then
  fail "mismatched artifact confirmation opened a Play edit"
fi

printf '%s\n' \
  "PASS: release authority, listing assets/Data Safety, generated APK evidence, testers, tracks, signing, and artifact binding"
