#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
schema="$repo_root/schemas/release-state.schema.json"
direct_state="$repo_root/games/program-pulse/docs/releases/0.1.1/release-state.json"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

jq empty "$schema" || fail "release-state schema is not valid JSON"

candidate_review_rule="$(jq -c '
  [.allOf[] |
    select(.if.properties.state.enum? | index("CANDIDATE_QUALIFIED")) |
    select(.then.properties.evidence.properties.candidateReview? != null) |
    .then.properties.evidence.properties.candidateReview] |
  if length == 1 then .[0] else error("expected one qualified candidate-review rule") end
' "$schema")" || fail "cannot locate qualified candidate-review schema rule"
jq -e '
  (.oneOf | length == 2) and
  any(.oneOf[]; .type? == "null") and
  any(.oneOf[]; .["$ref"]? == "#/$defs/evidencePointer")
' <<<"$candidate_review_rule" >/dev/null ||
  fail "qualified states do not permit the validated unchanged-approved-source alternative"

# Locate the lifecycle rule that applies to CLOSED_TEST_STARTED and later states.
closed_rule="$(jq -c '
  [.allOf[] |
    select(.if.properties.state.enum? | index("CLOSED_TEST_STARTED")) |
    select(.then.properties.external? != null) |
    .then.properties.external] |
  if length == 1 then .[0] else error("expected one closed-state external rule") end
' "$schema")" || fail "cannot locate the closed-state schema rule"

jq -e '
  (.required | index("generatedApks") | not) and
  (.required | index("internalTrack") != null) and
  (.required | index("closedTrack") != null) and
  (.properties.internalTrack.properties.status.enum == ["pending", "completed"]) and
  (.oneOf | length == 2) and
  any(.oneOf[];
    .properties.internalTrack.properties.status.const == "pending" and
    .not.required == ["generatedApks"]) and
  any(.oneOf[];
    .properties.internalTrack.properties.status.const == "completed" and
    .required == ["generatedApks"])
' <<<"$closed_rule" >/dev/null ||
  fail "closed-state schema does not encode direct and diagnostic alternatives"

jq -e '
  .state == "CLOSED_TEST_STARTED" and
  .external.internalTrack.status == "pending" and
  (.external | has("generatedApks") | not) and
  .external.closedTrack.name == "alpha" and
  .external.closedTrack.status == "completed"
' "$direct_state" >/dev/null ||
  fail "canonical direct-closed evidence no longer matches the direct alternative"

echo "release-state schema direct-closed alternatives: PASS"
