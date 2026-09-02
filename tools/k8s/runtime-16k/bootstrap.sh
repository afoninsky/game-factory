#!/usr/bin/env bash
set -euo pipefail

contract=/opt/games-factory-runtime/runtime-16k.json
cache_root=/cache

fail() {
  echo "runtime bootstrap error: $*" >&2
  exit 1
}

for command_name in curl find flock jq sha1sum sha256sum stat unzip; do
  command -v "$command_name" >/dev/null 2>&1 ||
    fail "$command_name is unavailable in the pinned bootstrap image"
done
[[ -f "$contract" ]] || fail "runtime contract is missing"
jq -e '.schemaVersion == 1 and (.archives | length) == 4 and
  (.installedFiles | length) >= 1' "$contract" >/dev/null ||
  fail "runtime contract has an unsupported shape"

cache_contract_sha="$(sha256sum "$contract" | awk '{print $1}')"
[[ "$cache_contract_sha" =~ ^[0-9a-f]{64}$ ]] ||
  fail "invalid cache-contract checksum"
runtime_root="$cache_root/runtime/$cache_contract_sha"
sdk_root="$runtime_root/sdk"
downloads="$cache_root/downloads"
lock_root="$cache_root/locks"
lock_file="$lock_root/bootstrap-$cache_contract_sha.lock"
mkdir -p "$cache_root/runtime" "$downloads" "$lock_root"

verify_sdk() {
  local root="$1" path expected actual
  while IFS=$'\t' read -r path expected; do
    [[ "$path" =~ ^[A-Za-z0-9._/-]+$ && "$path" != /* &&
      "$path" != *../* && "$expected" =~ ^[0-9a-f]{64}$ ]] ||
      fail "unsafe installed-file entry in the runtime contract"
    [[ -f "$root/$path" ]] || return 1
    actual="$(sha256sum "$root/$path" | awk '{print $1}')"
    [[ "$actual" == "$expected" ]] || return 1
  done < <(jq -r '.installedFiles[] | [.path, .sha256] | @tsv' "$contract")
}

cache_ready() {
  [[ -f "$runtime_root/bootstrap-receipt.json" ]] && verify_sdk "$sdk_root" &&
    jq -e --arg checksum "$cache_contract_sha" \
      '.cacheContractSha256 == $checksum and .cacheReady == true' \
      "$runtime_root/bootstrap-receipt.json" >/dev/null
}

if cache_ready; then
  printf 'runtime-cache=hit\ncache-contract-sha256=%s\n' "$cache_contract_sha"
  exit 0
fi

# Multiple game deliveries may reach first-use together. Exactly one Job owns
# population; peers wait only for that one-time cache mutation, then verify and
# reuse its immutable result. The kernel releases this lock on every exit path.
exec 9>"$lock_file"
flock --wait 2700 9 || fail "timed out waiting for runtime cache bootstrap"

if cache_ready; then
  printf 'runtime-cache=hit-after-lock\ncache-contract-sha256=%s\n' "$cache_contract_sha"
  exit 0
fi

stage="$cache_root/runtime/.${cache_contract_sha}.partial.$$"
[[ "$stage" == /cache/runtime/.*.partial.* ]] || fail "unsafe staging path"
rm -rf -- "$stage"
mkdir -p "$stage/sdk"
cleanup() {
  [[ "$stage" == /cache/runtime/.*.partial.* ]] && rm -rf -- "$stage"
}
trap cleanup EXIT INT TERM

while IFS=$'\t' read -r archive_id target url size sha1 sha256 source_sha; do
  [[ "$archive_id" =~ ^[a-z0-9._-]+$ ]] || fail "unsafe archive ID"
  [[ "$target" =~ ^[A-Za-z0-9._/-]+$ && "$target" != /* &&
    "$target" != *../* ]] || fail "unsafe archive target"
  [[ "$url" == https://dl.google.com/android/repository/* ]] ||
    fail "archive URL is outside the pinned Android repository"
  [[ "$size" =~ ^[1-9][0-9]*$ && "$sha1" =~ ^[0-9a-f]{40}$ &&
    "$sha256" =~ ^[0-9a-f]{64}$ &&
    "$source_sha" =~ ^[0-9a-f]{64}$ ]] ||
    fail "invalid archive integrity metadata"

  archive="$downloads/$sha256.zip"
  valid=false
  if [[ -f "$archive" && "$(stat -c %s "$archive")" == "$size" &&
    "$(sha1sum "$archive" | awk '{print $1}')" == "$sha1" &&
    "$(sha256sum "$archive" | awk '{print $1}')" == "$sha256" ]]; then
    valid=true
  fi
  if [[ "$valid" != true ]]; then
    partial="$downloads/.${sha256}.partial.$$"
    rm -f -- "$partial"
    curl --fail --location --proto '=https' --tlsv1.2 \
      --retry 5 --retry-all-errors --output "$partial" "$url"
    [[ "$(stat -c %s "$partial")" == "$size" ]] ||
      fail "downloaded size mismatch for $archive_id"
    printf '%s  %s\n' "$sha1" "$partial" | sha1sum --check --status ||
      fail "downloaded SHA-1 mismatch for $archive_id"
    printf '%s  %s\n' "$sha256" "$partial" | sha256sum --check --status ||
      fail "downloaded SHA-256 mismatch for $archive_id"
    mv -f -- "$partial" "$archive"
  fi

  unpack="$stage/unpacked-$archive_id"
  mkdir -p "$unpack"
  unzip -q "$archive" -d "$unpack"
  matches=()
  while IFS= read -r properties; do
    if [[ "$(sha256sum "$properties" | awk '{print $1}')" == "$source_sha" ]]; then
      matches+=("$(dirname "$properties")")
    fi
  done < <(find "$unpack" -type f -name source.properties -print)
  ((${#matches[@]} == 1)) ||
    fail "archive $archive_id did not contain one pinned package root"
  destination="$stage/sdk/$target"
  mkdir -p "$(dirname "$destination")"
  [[ ! -e "$destination" ]] || fail "duplicate archive target: $target"
  mv -f -- "${matches[0]}" "$destination"
  rm -rf -- "$unpack"
done < <(
  jq -r '.archives[] |
    [.id, .target, .url, (.sizeBytes | tostring), .sha1, .sha256,
      .sourcePropertiesSha256] | @tsv' "$contract"
)

verify_sdk "$stage/sdk" || fail "installed runtime files failed SHA-256 verification"
jq -n \
  --arg cacheContractSha256 "$cache_contract_sha" \
  --arg image "$(jq -r .baseImage "$contract")" \
  --arg createdAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{schemaVersion: 1, cacheReady: true,
    cacheContractSha256: $cacheContractSha256, baseImage: $image,
    createdAt: $createdAt}' > "$stage/bootstrap-receipt.json"

if [[ -e "$runtime_root" ]]; then
  [[ "$runtime_root" == /cache/runtime/[0-9a-f]* ]] ||
    fail "unsafe existing runtime path"
  rm -rf -- "$runtime_root"
fi
mv -f -- "$stage" "$runtime_root"
stage=""
trap - EXIT INT TERM
printf 'runtime-cache=populated\ncache-contract-sha256=%s\n' \
  "$cache_contract_sha"
