#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-preview-test.XXXXXXXX)"
trap 'rm -rf -- "$test_root"' EXIT
chmod 0700 "$test_root"
sentinel="$test_root/.gf-preview-test-sentinel"
install -m 0600 /dev/null "$sentinel"
printf '%s\n' 'games-factory-preview-test:v1' >"$sentinel"

fixture="$test_root/repo"
state_root="$test_root/state"
docker_state="$test_root/docker-state"
mkdir -p "$fixture/games/moon-path/web" "$fixture/games/star-path/web" \
  "$fixture/games/broken-path/web" \
  "$fixture/.gf/artifacts" "$state_root" "$docker_state"
for game in moon-path star-path broken-path; do
  printf 'name: %s\n' "${game//-/_}" >"$fixture/games/$game/pubspec.yaml"
  printf '<!doctype html><title>%s</title>\n' "$game" \
    >"$fixture/games/$game/web/index.html"
done

source_file="$test_root/source-sha"
printf '%064d\n' 0 | tr 0 a >"$source_file"
product_source_file="$test_root/product-source-sha"
printf '%064d\n' 0 | tr 0 a >"$product_source_file"
calls="$test_root/calls"
: >"$calls"

fake_gf="$test_root/fake-gf"
cat >"$fake_gf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'gf %s\n' "$*" >>"$GF_PREVIEW_TEST_CALLS"
[[ $# -eq 3 && "$1" == build && "$3" == web ]]
game="$2"
source_sha="$(<"$GF_PREVIEW_SOURCE_FILE")"
artifact_dir="$GF_PREVIEW_REPO_ROOT/.gf/artifacts/$game/$source_sha/web"
temporary="$(mktemp -d "$GF_PREVIEW_FAKE_ROOT/build.XXXXXXXX")"
mkdir -p "$temporary/web" "$artifact_dir"
printf '<!doctype html><title>%s</title>\n' "$game" >"$temporary/web/index.html"
printf 'bootstrap\n' >"$temporary/web/flutter_bootstrap.js"
printf 'compiled game\n' >"$temporary/web/main.dart.js"
if [[ "${GF_PREVIEW_MALICIOUS_ARCHIVE:-false}" == true ]]; then
  ln -s /etc/passwd "$temporary/web/unsafe-link"
fi
artifact="$artifact_dir/web-release.tar.gz"
tar -C "$temporary" -czf "$artifact" web
sha="$(sha256sum "$artifact" | awk '{print $1}')"
relative="${artifact#"$GF_PREVIEW_REPO_ROOT/"}"
if [[ "${GF_PREVIEW_CORRUPT_SHA:-false}" == true ]]; then
  printf '%064d  %s\n' 0 "$relative" >"$artifact.sha256"
else
  printf '%s  %s\n' "$sha" "$relative" >"$artifact.sha256"
fi
rm -rf -- "$temporary"
printf 'artifact: %s\n' "$artifact"
EOF
chmod 0755 "$fake_gf"

fake_runner="$test_root/fake-runner"
cat >"$fake_runner" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'runner %s\n' "$*" >>"$GF_PREVIEW_TEST_CALLS"
case "${1:-}" in
  source-sha)
    cat "$GF_PREVIEW_SOURCE_FILE"
    ;;
  product-source-sha)
    [[ $# -eq 3 && "$3" == web ]]
    cat "$GF_PREVIEW_PRODUCT_SOURCE_FILE"
    ;;
  latest)
    [[ $# -eq 3 && "$3" == web ]]
    source_sha="$(<"$GF_PREVIEW_SOURCE_FILE")"
    printf '%s/.gf/artifacts/%s/%s/web/web-release.tar.gz\n' \
      "$GF_PREVIEW_REPO_ROOT" "$2" "$source_sha"
    ;;
  *) exit 2 ;;
esac
EOF
chmod 0755 "$fake_runner"

fake_docker="$test_root/fake-docker"
cat >"$fake_docker" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'docker %s\n' "$*" >>"$GF_PREVIEW_TEST_CALLS"
command_name="${1:-}"
shift || true
case "$command_name" in
  inspect)
    name="${1:-}"
    [[ -f "$GF_PREVIEW_DOCKER_STATE_DIR/$name.json" ]]
    cat "$GF_PREVIEW_DOCKER_STATE_DIR/$name.json"
    ;;
  ps)
    exit 0
    ;;
  rm)
    [[ "${1:-}" == --force ]]
    rm -f -- "$GF_PREVIEW_DOCKER_STATE_DIR/${2:-}.json"
    ;;
  run)
    name='' game='' source_sha='' product_source_sha='' artifact_sha='' user='' content='' address=''
    port='' image='' readonly=false cap_drop='' security='' restart=''
    while (($# > 0)); do
      case "$1" in
        --detach) shift ;;
        --name) name="$2"; shift 2 ;;
        --label)
          case "$2" in
            com.games-factory.game=*) game="${2#*=}" ;;
            com.games-factory.source-sha256=*) source_sha="${2#*=}" ;;
            com.games-factory.product-source-sha256=*) product_source_sha="${2#*=}" ;;
            com.games-factory.artifact-sha256=*) artifact_sha="${2#*=}" ;;
          esac
          shift 2
          ;;
        --user) user="$2"; shift 2 ;;
        --read-only) readonly=true; shift ;;
        --cap-drop) cap_drop="$2"; shift 2 ;;
        --security-opt) security="$2"; shift 2 ;;
        --tmpfs) shift 2 ;;
        --mount)
          content="${2#type=bind,src=}"
          content="${content%%,dst=*}"
          shift 2
          ;;
        --publish)
          IFS=: read -r address port ignored <<<"$2"
          shift 2
          ;;
        --restart) restart="$2"; shift 2 ;;
        --pull) shift 2 ;;
        *) image="$1"; shift ;;
      esac
    done
    [[ -n "$name" && -n "$game" && -n "$image" ]]
    jq -cn --arg name "$name" --arg game "$game" --arg image "$image" \
      --arg user "$user" --arg content "$content" --arg address "$address" \
      --arg port "$port" --arg source "$source_sha" \
      --arg productSource "$product_source_sha" \
      --arg artifact "$artifact_sha" --arg capDrop "$cap_drop" \
      --arg security "$security" --arg restart "$restart" \
      --argjson readonly "$readonly" '
      [{Name:("/" + $name),State:{Running:true},
        Config:{Image:$image,User:$user,Labels:{
          "com.games-factory.preview":"true",
          "com.games-factory.game":$game,
          "com.games-factory.source-sha256":$source,
          "com.games-factory.product-source-sha256":$productSource,
          "com.games-factory.artifact-sha256":$artifact}},
        HostConfig:{ReadonlyRootfs:$readonly,CapDrop:[$capDrop],
          SecurityOpt:[$security],RestartPolicy:{Name:$restart},
          Tmpfs:{"/tmp":"rw,noexec,nosuid,nodev,size=16m,mode=1777"},
          PortBindings:{"8080/tcp":[{HostIp:$address,HostPort:$port}]}},
        Mounts:[{Type:"bind",Source:$content,
          Destination:"/usr/share/nginx/html",RW:false}]}]
    ' >"$GF_PREVIEW_DOCKER_STATE_DIR/$name.json"
    printf 'synthetic-container-id\n'
    ;;
  *) exit 2 ;;
esac
EOF
chmod 0755 "$fake_docker"

fake_curl="$test_root/fake-curl"
cat >"$fake_curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'curl %s\n' "$*" >>"$GF_PREVIEW_TEST_CALLS"
[[ "${GF_PREVIEW_CURL_FAIL:-false}" != true ]]
printf '<!doctype html>healthy\n'
EOF
chmod 0755 "$fake_curl"

fake_browser="$test_root/fake-browser"
cat >"$fake_browser" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'browser %s\n' "$*" >>"$GF_PREVIEW_TEST_CALLS"
[[ "${GF_PREVIEW_BROWSER_FAIL:-false}" != true ]]
printf '<html><flutter-view></flutter-view></html>\n'
EOF
chmod 0755 "$fake_browser"

preview_env=(
  env
  GF_PREVIEW_TEST_SENTINEL="$sentinel"
  GF_PREVIEW_REPO_ROOT="$fixture"
  GF_PREVIEW_STATE_ROOT="$state_root"
  GF_PREVIEW_GF_COMMAND="$fake_gf"
  GF_PREVIEW_RUNNER_TOOL="$fake_runner"
  GF_PREVIEW_DOCKER_COMMAND="$fake_docker"
  GF_PREVIEW_CURL_COMMAND="$fake_curl"
  GF_PREVIEW_BROWSER_COMMAND="$fake_browser"
  GF_PREVIEW_BIND_ADDRESS=10.23.45.67
  GF_PREVIEW_PORT_MIN=44000
  GF_PREVIEW_PORT_MAX=44020
  GF_PREVIEW_TEST_CALLS="$calls"
  GF_PREVIEW_SOURCE_FILE="$source_file"
  GF_PREVIEW_PRODUCT_SOURCE_FILE="$product_source_file"
  GF_PREVIEW_FAKE_ROOT="$test_root"
  GF_PREVIEW_DOCKER_STATE_DIR="$docker_state"
)

# The template must keep Flutter's literal build-time base-href token.
# shellcheck disable=SC2016
grep -Fq '<base href="$FLUTTER_BASE_HREF">' \
  "$repo_root/templates/game/web/index.html.tmpl"
grep -Fq -- '- platform: web' "$repo_root/templates/game/.metadata.tmpl"
grep -Fq '<script src="flutter_bootstrap.js" async></script>' \
  "$repo_root/games/program-pulse/web/index.html"

output="$test_root/output"
absent_status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status moon-path --json)"
jq -e '.game == "moon-path" and .state == "stopped" and
  .health == "absent" and .container.running == false and
  .artifact.health == "absent"' <<<"$absent_status" >/dev/null

# A safe but invalid receipt is retained as content-addressed diagnostic
# evidence and replaced by a newly verified preview.
mkdir -p "$state_root/broken-path"
printf '%s\n' '{"schemaVersion":0,"game":"broken-path"}' \
  >"$state_root/broken-path/state.json"
invalid_digest="$(sha256sum "$state_root/broken-path/state.json" | awk '{print $1}')"
invalid_status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status broken-path --json)"
jq -e '.state == "unknown" and .health == "invalid-receipt"' \
  <<<"$invalid_status" >/dev/null
"${preview_env[@]}" "$repo_root/tool/gf" preview broken-path >"$output" 2>&1
[[ -f "$state_root/broken-path/invalid-receipt-$invalid_digest.json" ]]
repaired_status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status broken-path --json)"
jq -e '.state == "running" and .health == "healthy" and
  .sourceCurrent == true' <<<"$repaired_status" >/dev/null

"${preview_env[@]}" "$repo_root/tool/gf" preview moon-path >"$output"
grep -Fq 'preview: started verified build' "$output"
grep -Fq 'url: http://10.23.45.67:' "$output"
[[ "$(grep -c '^gf build moon-path web$' "$calls")" == 1 ]]
grep -Eq '^docker run .*--user 101:101 .*--read-only .*--cap-drop ALL .*--security-opt no-new-privileges .*--mount type=bind,src=.*dst=/usr/share/nginx/html,readonly .*--publish 10\.23\.45\.67:[0-9]+:8080/tcp .*--restart unless-stopped .*@sha256:[0-9a-f]{64}$' "$calls"

status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status moon-path --json)"
jq -e '
  .game == "moon-path" and .state == "running" and .health == "healthy" and
  .artifact.health == "verified" and .container.running == true and
  .sourceCurrent == true and .currentSourceSha256 == .sourceSha256 and
  .archiveSourceCurrent == true and
  .currentProductSourceSha256 == .productSourceSha256 and
  (.url | startswith("http://10.23.45.67:")) and
  (.sourceSha256 | test("^a{64}$"))
' <<<"$status" >/dev/null

"${preview_env[@]}" "$repo_root/tool/gf" preview moon-path >"$output"
grep -Fq 'preview: reused verified build' "$output"
[[ "$(grep -c '^gf build moon-path web$' "$calls")" == 1 ]]

# A second game receives another stable port without replacing the first.
"${preview_env[@]}" "$repo_root/tool/gf" preview star-path >/dev/null
moon_port="$(jq -r .port "$state_root/moon-path/state.json")"
star_port="$(jq -r .port "$state_root/star-path/state.json")"
[[ "$moon_port" != "$star_port" ]]
[[ -f "$docker_state/games-factory-preview-moon-path.json" ]]
[[ -f "$docker_state/games-factory-preview-star-path.json" ]]

# A documentation/evidence-only archive change does not invalidate the product
# build or force another preview build.
printf '%064d\n' 0 | tr 0 b >"$source_file"
"${preview_env[@]}" "$repo_root/tool/gf" preview moon-path >/dev/null
[[ "$(grep -c '^gf build moon-path web$' "$calls")" == 1 ]]
status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status moon-path --json)"
jq -e '.health == "healthy" and .sourceCurrent == true and
  .archiveSourceCurrent == false and
  .currentProductSourceSha256 == .productSourceSha256' <<<"$status" >/dev/null

# Changed product input invalidates reuse, rebuilds, and retains the stable port.
printf '%064d\n' 0 | tr 0 b >"$product_source_file"
"${preview_env[@]}" "$repo_root/tool/gf" preview moon-path >/dev/null
[[ "$(grep -c '^gf build moon-path web$' "$calls")" == 2 ]]
[[ "$(jq -r .port "$state_root/moon-path/state.json")" == "$moon_port" ]]
[[ "$(jq -r .sourceSha256 "$state_root/moon-path/state.json")" == \
  "$(<"$source_file")" ]]

printf '%064d\n' 0 | tr 0 c >"$source_file"
printf '%064d\n' 0 | tr 0 c >"$product_source_file"
stale_status="$("${preview_env[@]}" "$repo_root/tool/gf" preview status moon-path --json)"
jq -e '.health == "stale-source" and .sourceCurrent == false and
  .currentProductSourceSha256 != .productSourceSha256' <<<"$stale_status" >/dev/null

# A failed replacement restores the prior managed container and leaves its
# verified receipt intact.
previous_source="$(jq -r .sourceSha256 "$state_root/moon-path/state.json")"
printf '%064d\n' 0 | tr 0 e >"$source_file"
printf '%064d\n' 0 | tr 0 e >"$product_source_file"
if "${preview_env[@]}" GF_PREVIEW_BROWSER_FAIL=true \
  "$repo_root/tool/gf" preview moon-path >"$output" 2>&1; then
  echo 'preview accepted a replacement whose browser smoke failed' >&2
  exit 1
fi
grep -Fq 'Flutter did not initialize' "$output"
[[ "$(jq -r '.[0].Config.Labels["com.games-factory.source-sha256"]' \
  "$docker_state/games-factory-preview-moon-path.json")" == "$previous_source" ]]
[[ "$(jq -r .sourceSha256 "$state_root/moon-path/state.json")" == \
  "$previous_source" ]]

"${preview_env[@]}" "$repo_root/tool/gf" preview stop moon-path >"$output"
grep -Fxq 'preview: stopped' "$output"
[[ ! -e "$docker_state/games-factory-preview-moon-path.json" ]]
[[ -e "$docker_state/games-factory-preview-star-path.json" ]]
stopped="$("${preview_env[@]}" "$repo_root/tool/gf" preview status moon-path --json)"
jq -e '.state == "stopped" and .health == "stopped" and
  .container.running == false and .artifact.health == "verified"' \
  <<<"$stopped" >/dev/null

if "${preview_env[@]}" GF_PREVIEW_BIND_ADDRESS=8.8.8.8 \
  "$repo_root/tool/gf" preview moon-path >"$output" 2>&1; then
  echo 'preview accepted a public bind address' >&2
  exit 1
fi
grep -Fq 'RFC1918 or loopback' "$output"

if env -u GF_PREVIEW_TEST_SENTINEL GF_PREVIEW_REPO_ROOT="$fixture" \
  "$repo_root/tool/gf-preview" status moon-path --json >"$output" 2>&1; then
  echo 'preview accepted a test root without its sentinel' >&2
  exit 1
fi
grep -Fq 'test-only preview overrides require GF_PREVIEW_TEST_SENTINEL' "$output"

# Returned checksum and archive type validation fail before a container starts.
printf '%064d\n' 0 | tr 0 c >"$source_file"
printf '%064d\n' 0 | tr 0 c >"$product_source_file"
if "${preview_env[@]}" GF_PREVIEW_CORRUPT_SHA=true \
  "$repo_root/tool/gf" preview moon-path >"$output" 2>&1; then
  echo 'preview accepted a mismatched artifact checksum receipt' >&2
  exit 1
fi
grep -Fq 'failed verification' "$output"

printf '%064d\n' 0 | tr 0 d >"$source_file"
printf '%064d\n' 0 | tr 0 d >"$product_source_file"
if "${preview_env[@]}" GF_PREVIEW_MALICIOUS_ARCHIVE=true \
  "$repo_root/tool/gf" preview moon-path >"$output" 2>&1; then
  echo 'preview accepted a symlink in the returned archive' >&2
  exit 1
fi
grep -Fq 'link or special file' "$output"

echo 'gf browser preview tests passed'
