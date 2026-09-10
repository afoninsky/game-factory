#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/gf-knowledge-test.XXXXXXXX)"
trap 'rm -rf -- "$test_root"' EXIT
chmod 0700 "$test_root"
sentinel="$test_root/.gf-knowledge-test-sentinel"
install -m 0600 /dev/null "$sentinel"
printf '%s\n' 'games-factory-knowledge-test:v1' >"$sentinel"

fixture="$test_root/repo"
vault="$test_root/vault"
mkdir -p "$fixture/games" "$vault/Work/GamesFactory/Games"
source_sha="$(printf '%064d' 0 | tr 0 a)"

body_sha() {
  printf '%s\n' "$1" | sha256sum | awk '{print $1}'
}

create_pointer() {
  local game="$1" purpose="$2" filename="$3" vault_filename="$4" body="$5"
  local game_design="$fixture/games/$game/docs/design"
  local sync_sha
  sync_sha="$(body_sha "$body")"
  mkdir -p "$game_design"
  cat >"$game_design/$filename" <<EOF
---
type: games-factory-note-pointer
status: migrated
game: $game
gf_note_id: "games-factory:$game:$purpose"
vault_path: "Work/GamesFactory/Games/$game/$vault_filename"
gf_source_content_sha256: "$source_sha"
gf_sync_base_sha256: "$sync_sha"
gf_migrated_body_sha256: "$sync_sha"
---

# $game locator

The owner-reviewable note is stored through the Games Factory knowledge seam.
EOF
}

create_note() {
  local target="$1" game="$2" purpose="$3" pointer_filename="$4" body="$5"
  local storage_status="${6:-}" sync_sha
  sync_sha="$(body_sha "$body")"
  mkdir -p "$(dirname "$target")"
  cat >"$target" <<EOF
---
type: game-design-brief
status: active
project: GamesFactory
game: $game
gf_note_id: "games-factory:$game:$purpose"
gf_repository_pointer: "games/$game/docs/design/$pointer_filename"
gf_source_content_sha256: "$source_sha"
gf_sync_base_sha256: "$sync_sha"
${storage_status:+storage_status: $storage_status}
---

$body
EOF
}

knowledge_env=(
  env
  PYTHONDONTWRITEBYTECODE=1
  GF_KNOWLEDGE_TEST_SENTINEL="$sentinel"
  GF_KNOWLEDGE_REPO_ROOT="$fixture"
  GF_KNOWLEDGE_VAULT_ROOT="$vault"
)

valid_body='# Valid product brief'
create_pointer moon-path design-brief brief.md brief.md "$valid_body"
create_note "$vault/Work/GamesFactory/Games/moon-path/brief.md" \
  moon-path design-brief brief.md "$valid_body"

output="$test_root/output.json"
before="$test_root/before.sha"
after="$test_root/after.sha"
find "$fixture" "$vault" -type f -print0 | sort -z | xargs -0 sha256sum >"$before"
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify moon-path --json >"$output"
find "$fixture" "$vault" -type f -print0 | sort -z | xargs -0 sha256sum >"$after"
cmp -s "$before" "$after" || {
  echo 'knowledge verify changed repository or vault content' >&2
  exit 1
}
jq -e '
  .status == "VALID_CURRENT" and .valid == true and .current == true and
  .documents[0].status == "CURRENT" and
  .documents[0].storageStatus == "VAULT_PRIMARY" and
  .documents[0].activeLocator == "Work/GamesFactory/Games/moon-path/brief.md"
' "$output" >/dev/null

printf '%s\n' 'Direct owner edit' >>"$vault/Work/GamesFactory/Games/moon-path/brief.md"
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify moon-path --json >"$output"
status=$?
set -e
[[ "$status" -eq 3 ]]
jq -e '
  .status == "CHANGED" and .valid == false and
  .documents[0].changedSources == ["vault"] and
  any(.documents[0].issues[]; .code == "BODY_CHANGED")
' "$output" >/dev/null

fallback_body='# Fallback-only brief'
create_pointer fallback-game design-brief brief.md brief.md "$fallback_body"
create_note "$fixture/games/fallback-game/docs/knowledge-fallback/brief.md" \
  fallback-game design-brief brief.md "$fallback_body" fallback-active
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify fallback-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 3 ]]
jq -e '
  .status == "CHANGED" and
  .documents[0].storageStatus == "RECONCILIATION_REQUIRED" and
  any(.documents[0].issues[]; .code == "FALLBACK_PROMOTION_REQUIRED")
' "$output" >/dev/null

env "${knowledge_env[@]:1}" GF_KNOWLEDGE_TEST_VAULT_UNAVAILABLE=true \
  "$repo_root/tool/gf" knowledge verify fallback-game --json >"$output"
jq -e '
  .status == "VALID_CURRENT" and
  .documents[0].storageStatus == "FALLBACK_ACTIVE" and
  .documents[0].activeLocator == "games/fallback-game/docs/knowledge-fallback/brief.md"
' "$output" >/dev/null

conflict_body='# Common conflict base'
create_pointer conflict-game design-brief brief.md brief.md "$conflict_body"
create_note "$vault/Work/GamesFactory/Games/conflict-game/brief.md" \
  conflict-game design-brief brief.md "$conflict_body"
create_note "$fixture/games/conflict-game/docs/knowledge-fallback/brief.md" \
  conflict-game design-brief brief.md "$conflict_body" reconciled
printf '%s\n' 'Vault edit' >>"$vault/Work/GamesFactory/Games/conflict-game/brief.md"
printf '%s\n' 'Fallback edit' >>"$fixture/games/conflict-game/docs/knowledge-fallback/brief.md"
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify conflict-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 4 ]]
jq -e '
  .status == "CONFLICT" and
  .documents[0].storageStatus == "RECONCILIATION_REQUIRED" and
  .documents[0].changedSources == ["vault", "fallback"] and
  (.documents[0].copies.vault.bodySha256 | length) == 64 and
  (.documents[0].copies.fallback.bodySha256 | length) == 64 and
  any(.documents[0].issues[]; .code == "DIVERGED_FROM_COMMON_BASE")
' "$output" >/dev/null

duplicate_body='# Duplicate check'
create_pointer duplicate-game design-brief brief.md brief.md "$duplicate_body"
create_note "$vault/Work/GamesFactory/Games/duplicate-game/brief.md" \
  duplicate-game design-brief brief.md "$duplicate_body"
create_note "$vault/Work/GamesFactory/Games/duplicate-game/copy.md" \
  duplicate-game design-brief brief.md "$duplicate_body"
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify duplicate-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.documents[0].issues[]; .code == "DUPLICATE_VAULT_ID")
' "$output" >/dev/null

mismatch_body='# Mismatch check'
create_pointer mismatch-game design-brief brief.md brief.md "$mismatch_body"
create_note "$vault/Work/GamesFactory/Games/mismatch-game/brief.md" \
  mismatch-game wrong-purpose brief.md "$mismatch_body"
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify mismatch-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.documents[0].issues[]; .code == "FRONTMATTER_MISMATCH")
' "$output" >/dev/null

missing_body='# Missing copy check'
create_pointer missing-game design-brief brief.md brief.md "$missing_body"
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify missing-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.documents[0].issues[]; .code == "MISSING_CANONICAL_NOTE")
' "$output" >/dev/null

mkdir -p "$fixture/games/arbitrary-game/docs/design"
cat >"$fixture/games/arbitrary-game/docs/design/brief.md" <<'EOF'
# An arbitrary repository design

This must not be accepted as canonical high-level content.
EOF
set +e
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify arbitrary-game --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.documents[0].issues[]; .code == "INVALID_POINTER")
' "$output" >/dev/null

set +e
env GF_KNOWLEDGE_REPO_ROOT="$fixture" \
  GF_KNOWLEDGE_VAULT_ROOT="$vault" \
  "$repo_root/tool/gf" knowledge verify moon-path --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.issues[]; .code == "COMMAND_ERROR" and
    (.message | contains("GF_KNOWLEDGE_TEST_SENTINEL")))
' "$output" >/dev/null

# A discovered production vault root is configurable without enabling any
# repository/test override. This fixture vault intentionally lacks the real
# game's note, proving the path was accepted and inspected rather than rejected
# as an unauthorized test hook.
set +e
env PYTHONDONTWRITEBYTECODE=1 GF_KNOWLEDGE_VAULT_ROOT="$vault" \
  "$repo_root/tool/gf-knowledge" verify program-pulse --json >"$output"
status=$?
set -e
[[ "$status" -eq 2 ]]
jq -e '
  .status == "INVALID" and
  any(.documents[].issues[]; .code == "MISSING_CANONICAL_NOTE")
' "$output" >/dev/null

if GF_EXECUTION_CONTEXT=kubernetes "$repo_root/tool/gf" \
  knowledge verify moon-path >/dev/null 2>&1; then
  echo 'knowledge verification was allowed inside Kubernetes' >&2
  exit 1
fi

nested_body='# Nested world history'
create_pointer nested-game world-history history.md world/history.md "$nested_body"
create_note "$vault/Work/GamesFactory/Games/nested-game/world/history.md" \
  nested-game world-history history.md "$nested_body"
"${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify nested-game --json >"$output"
jq -e '.status == "VALID_CURRENT" and
  .documents[0].activeLocator == "Work/GamesFactory/Games/nested-game/world/history.md"' \
  "$output" >/dev/null

for unsafe_path in '../history.md' 'world/../../history.md' 'world//history.md' \
  'world/./history.md' '/history.md' 'world/history.txt'; do
  create_pointer nested-game world-history history.md "$unsafe_path" "$nested_body"
  if "${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify nested-game --json >"$output"; then
    echo "unsafe nested vault path accepted: $unsafe_path" >&2
    exit 1
  fi
  jq -e 'any(.documents[0].issues[]; .code == "INVALID_VAULT_PATH")' "$output" >/dev/null
done

create_pointer nested-game world-history history.md world/history.md "$nested_body"
create_note "$vault/Work/GamesFactory/Games/nested-game/other/history.md" \
  nested-game world-history history.md "$nested_body"
if "${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify nested-game --json >"$output"; then
  echo 'duplicate ID across nested folders accepted' >&2
  exit 1
fi
jq -e 'any(.documents[0].issues[]; .code == "DUPLICATE_VAULT_ID")' "$output" >/dev/null

create_pointer linked-game world-history history.md world/history.md "$nested_body"
mkdir -p "$vault/Work/GamesFactory/Games/linked-game"
ln -s "$vault/Work/GamesFactory/Games/nested-game/world" \
  "$vault/Work/GamesFactory/Games/linked-game/world"
if "${knowledge_env[@]}" "$repo_root/tool/gf" knowledge verify linked-game --json >"$output"; then
  echo 'symlinked nested vault folder accepted' >&2
  exit 1
fi
jq -e '.status == "INVALID" and
  ([.issues[], .documents[].issues[]] | any(.code | contains("UNSAFE")))' "$output" >/dev/null

echo 'gf knowledge tests passed'
