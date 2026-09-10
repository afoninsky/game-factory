#!/usr/bin/env bash
set -euo pipefail
script_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
repo_root="$(mktemp -d /tmp/gf-review-rebind-test.XXXXXXXX)"
trap 'rm -rf -- "$repo_root"' EXIT
source <(sed -n '/^candidate_review_allows_release_metadata_delta() {$/,/^}$/p' "$script_root/tool/gf-release")
source <(sed -n '/^record_review_evidence() {$/,/^}$/p' "$script_root/tool/gf-release")
fail() { echo "error: $*" >&2; exit 1; }
validate_automation_config() { :; }
require_current_game_knowledge() { :; }
validate_release_state() {
  [[ "$1" == test-game && "$2" == closedTestUpdateReview ]]
  active_release_state_file="$repo_root/games/test-game/docs/releases/1.2.3/release-state.json"
}
require_release_state_one_of() {
  local state label="$2" allowed
  state="$(jq -r .state "$1")"; shift 2
  for allowed in "$@"; do [[ "$state" != "$allowed" ]] || return 0; done
  fail "$label is unavailable from release state $state"
}
require_clean_source() {
  [[ -z "$(git -C "$repo_root" status --porcelain)" ]] || fail 'source is dirty'
}
validate_review_receipt() {
  [[ "$3" == candidateReview && "$4" == candidate-independent-review ]]
  validated_receipt_file="$repo_root/.gf/candidate.json"
}
review_source_sha_at_commit() {
  python3 "$script_root/tool/gf-review-digest.py" "$repo_root" "$1" --commit "$2"
}
closed_test_update_review_file_valid() { jq -e '.valid == true' "$3" >/dev/null; }
store_content_addressed_receipt() {
  [[ "$3" == reviews ]]
  stored_receipt_relative=games/test-game/docs/releases/1.2.3/evidence/reviews/rebound.json
  stored_receipt_sha="$(sha256sum "$2" | awk '{print $1}')"
  touch "$repo_root/.gf/stored"
}

git -C "$repo_root" init -q
git -C "$repo_root" config user.name Fixture
git -C "$repo_root" config user.email fixture@example.invalid
mkdir -p "$repo_root/.gf" "$repo_root/games/test-game/lib" \
  "$repo_root/games/test-game/docs/releases/1.2.3"
printf '.gf/\n' >"$repo_root/.gitignore"
printf 'reviewed gameplay\n' >"$repo_root/games/test-game/lib/main.dart"
state="$repo_root/games/test-game/docs/releases/1.2.3/release-state.json"
printf '%s\n' '{"state":"MVP_FROZEN","evidence":{"candidateReview":{"path":"retained","sha256":"retained"}}}' >"$state"
git -C "$repo_root" add .
git -C "$repo_root" commit -qm 'reviewed candidate'
reviewed="$(git -C "$repo_root" rev-parse HEAD)"
jq -n --arg commit "$reviewed" --arg sha "$(review_source_sha_at_commit test-game "$reviewed")" \
  '{provenance:"native",binding:{source:{gitCommit:$commit,sourceSha256:$sha}}}' \
  >"$repo_root/.gf/candidate.json"

prepare_review() {
  jq -n --arg commit "$(git -C "$repo_root" rev-parse HEAD)" \
    --arg tree "$(git -C "$repo_root" rev-parse 'HEAD^{tree}')" \
    '{provenance:"native",kind:"closed-test-update-review",valid:true,
      binding:{currentSource:{gitCommit:$commit,gitTree:$tree}}}' \
    >"$repo_root/.gf/rebound.json"
  rm -f "$repo_root/.gf/stored"
}
assert_rejected() {
  local expected="$1" before
  before="$(sha256sum "$state")"
  if (record_review_evidence test-game "$repo_root/.gf/rebound.json") \
    >"$repo_root/.gf/result" 2>&1; then fail 'invalid replacement succeeded'; fi
  grep -Fq "$expected" "$repo_root/.gf/result"
  [[ "$before" == "$(sha256sum "$state")" && ! -e "$repo_root/.gf/stored" ]]
}

mkdir -p "$repo_root/games/test-game/docs/evidence/workflow"
printf 'handoff receipt\n' >"$repo_root/games/test-game/docs/evidence/workflow/handoff.json"
git -C "$repo_root" add .
git -C "$repo_root" commit -qm 'record workflow handoff'
prepare_review
jq '.valid = false' "$repo_root/.gf/rebound.json" >"$repo_root/.gf/invalid.json"
mv "$repo_root/.gf/invalid.json" "$repo_root/.gf/rebound.json"
assert_rejected 'does not bind the exact predecessor'
prepare_review
result="$(record_review_evidence test-game "$repo_root/.gf/rebound.json")"
jq -e '.recorded and .state == "MVP_FROZEN"' <<<"$result" >/dev/null
jq -e '.state == "MVP_FROZEN" and .evidence.candidateReview.path == "retained"' "$state" >/dev/null
git -C "$repo_root" restore -- "${state#"$repo_root"/}"

printf 'unreviewed gameplay\n' >>"$repo_root/games/test-game/lib/main.dart"
git -C "$repo_root" add .
git -C "$repo_root" commit -qm 'change gameplay after freeze'
prepare_review
assert_rejected 'permits only release/workflow metadata changes'

git -C "$repo_root" revert --no-edit HEAD >/dev/null
jq '.state = "CANDIDATE_QUALIFIED"' "$state" >"$repo_root/.gf/state"
mv "$repo_root/.gf/state" "$state"
git -C "$repo_root" add .
git -C "$repo_root" commit -qm 'qualify candidate'
prepare_review
assert_rejected 'unavailable from release state CANDIDATE_QUALIFIED'
echo 'PASS: frozen delta rebind preserves state, rejects gameplay changes and validates replacement evidence'
