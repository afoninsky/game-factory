#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture_root="$(mktemp -d /tmp/gf-workflow-test.XXXXXXXX)"
trap 'find "$fixture_root" -depth -delete' EXIT
chmod 0700 "$fixture_root"
sentinel="$fixture_root/.gf-workflow-test-sentinel"
install -m 0600 /dev/null "$sentinel"
printf '%s\n' 'games-factory-workflow-test:v1' > "$sentinel"

repo="$fixture_root/repo"
state_root="$fixture_root/state"
preview="$fixture_root/preview"
mkdir -p "$repo/tool" "$repo/schemas" "$repo/games" "$state_root"
cp "$source_root/tool/gf-workflow" "$repo/tool/gf-workflow"
cp "$source_root/schemas/game-workflow-goal.schema.json" \
  "$repo/schemas/game-workflow-goal.schema.json"
cp "$source_root/schemas/game-workflow-authority.schema.json" \
  "$repo/schemas/game-workflow-authority.schema.json"
cp "$source_root/schemas/game-workflow-decision.schema.json" \
  "$repo/schemas/game-workflow-decision.schema.json"
cp "$source_root/schemas/game-workflow-feedback.schema.json" \
  "$repo/schemas/game-workflow-feedback.schema.json"
cp "$source_root/schemas/game-workflow-verification.schema.json" \
  "$repo/schemas/game-workflow-verification.schema.json"
install -m 0700 /dev/null "$preview"
cat > "$preview" <<'PREVIEW'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == status && "$3" == --json ]]
game="$2"
source_sha="$(<"$GF_WORKFLOW_REPO_ROOT/games/$game/.preview-source-sha")"
product_sha="$(<"$GF_WORKFLOW_REPO_ROOT/games/$game/.preview-product-source-sha")"
current_product_sha="$(<"$GF_WORKFLOW_REPO_ROOT/games/$game/.web-product-source-sha")"
source_current=false
[[ "$product_sha" != "$current_product_sha" ]] || source_current=true
artifact="$GF_WORKFLOW_REPO_ROOT/.gf/artifacts/$game/$source_sha/web/web-release.tar.gz"
sha="$(sha256sum "$artifact" | awk '{print $1}')"
jq -n --arg game "$game" --arg path "$artifact" --arg sha "$sha" \
  --arg sourceSha "$source_sha" --arg productSha "$product_sha" \
  --argjson sourceCurrent "$source_current" \
  '{game:$game,status:"SERVING",
    health:(if $sourceCurrent then "healthy" else "stale-source" end),
    sourceCurrent:$sourceCurrent,sourceSha256:$sourceSha,
    productSourceSha256:$productSha,
    artifact:{path:$path,sha256:$sha,health:"verified"},
    url:"http://127.0.0.1:49152"}'
PREVIEW
chmod 0700 "$preview"

k8s="$fixture_root/gf-k8s"
cat > "$k8s" <<'K8S'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  product-source-sha)
    case "$3" in
      product) cat "$GF_WORKFLOW_REPO_ROOT/games/$2/.product-source-sha" ;;
      web) cat "$GF_WORKFLOW_REPO_ROOT/games/$2/.web-product-source-sha" ;;
      *) exit 1 ;;
    esac
    ;;
  runtime-smoke-16k)
    [[ "$2" == scenario && -n "${3:-}" ]]
    [[ "${GF_WORKFLOW_RUNTIME_MISSING:-}" != "$3" ]] || exit 9
    jq -n '{sha256:("a" * 64),version:1,
      coverage:"launch-play-result-replay",stepCount:4}'
    ;;
  *) exit 1 ;;
esac
K8S
chmod 0700 "$k8s"

release="$fixture_root/release"
cat > "$release" <<'RELEASE'
#!/usr/bin/env bash
set -euo pipefail
[[ ( "$1" == status || "$1" == catalogue-status ) && "$3" == --json ]]
game="$2"
version="$(sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\)+[0-9][0-9]*[[:space:]]*$/\1/p' \
  "$GF_WORKFLOW_REPO_ROOT/games/$game/pubspec.yaml" | head -1)"
state_file="$GF_WORKFLOW_REPO_ROOT/games/$game/docs/releases/$version/release-state.json"
if jq -e '.state == "INVALID"' "$state_file" >/dev/null; then
  echo 'canonical fixture release state is invalid' >&2
  exit 1
fi
jq '.sourceSha256 = ("b" * 64) | .package = "org.test.game" | .uploadCertificateSha256 = ("c" * 64)' "$state_file"
RELEASE
chmod 0700 "$release"

knowledge="$fixture_root/knowledge"
cat > "$knowledge" <<'KNOWLEDGE'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == verify && "$3" == --json ]]
game="$2"
status_file="$GF_WORKFLOW_REPO_ROOT/games/$game/.knowledge-status"
status="$(<"$status_file")"
case "$status" in
  VALID_CURRENT)
    jq -n --arg game "$game" \
      '{schemaVersion:1,game:$game,status:"VALID_CURRENT",valid:true,current:true,
        documents:[
          {noteId:("games-factory:" + $game + ":design-brief"),
           pointer:("games/" + $game + "/docs/design/brief.md"),
           bodySha256:"dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"},
          {noteId:("games-factory:" + $game + ":feedback"),
           pointer:("games/" + $game + "/docs/feedback/latest.md"),
           bodySha256:"eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"}
        ],issues:[]}'
    ;;
  CHANGED)
    jq -n --arg game "$game" \
      '{schemaVersion:1,game:$game,status:"CHANGED",valid:false,current:false,
        documents:[],issues:[{code:"BODY_CHANGED",message:"fixture body changed"}]}'
    exit 3
    ;;
  CONFLICT)
    jq -n --arg game "$game" \
      '{schemaVersion:1,game:$game,status:"CONFLICT",valid:false,current:false,
        documents:[],issues:[{code:"DIVERGED_FROM_COMMON_BASE",message:"fixture conflict"}]}'
    exit 4
    ;;
  *)
    jq -n --arg game "$game" \
      '{schemaVersion:1,game:$game,status:"INVALID",valid:false,current:false,
        documents:[],issues:[{code:"INVALID_FIXTURE",message:"fixture invalid"}]}'
    exit 2
    ;;
esac
KNOWLEDGE
chmod 0700 "$knowledge"

export GF_WORKFLOW_TEST_SENTINEL="$sentinel"
export GF_WORKFLOW_REPO_ROOT="$repo"
export GF_WORKFLOW_STATE_ROOT="$state_root"
export GF_WORKFLOW_PREVIEW_COMMAND="$preview"
export GF_WORKFLOW_RELEASE_COMMAND="$release"
export GF_WORKFLOW_KNOWLEDGE_COMMAND="$knowledge"
export GF_WORKFLOW_K8S_COMMAND="$k8s"
workflow="$repo/tool/gf-workflow"

sha() {
  local digit="$1"
  printf '%064d' "$digit" | tr ' ' 0
}

make_game() {
  local game="$1" state="$2" version="${3:-0.2.0}" version_code="${4:-2}"
  local default_sha=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
  mkdir -p "$repo/games/$game/docs/releases/$version" "$repo/games/$game/lib" \
    "$repo/games/$game/docs/evidence/workflow" \
    "$repo/.gf/artifacts/$game/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/web"
  printf 'name: %s\nversion: %s+%s\n' "${game//-/_}" "$version" "$version_code" > \
    "$repo/games/$game/pubspec.yaml"
  printf 'void main() { /* %s */ }\n' "$game" >"$repo/games/$game/lib/main.dart"
  printf '%s\n' "$default_sha" >"$repo/games/$game/.product-source-sha"
  printf '%s\n' "$default_sha" >"$repo/games/$game/.web-product-source-sha"
  printf '%s\n' "$default_sha" >"$repo/games/$game/.preview-product-source-sha"
  printf '%s\n' "$default_sha" >"$repo/games/$game/.preview-source-sha"
  printf '%s\n' VALID_CURRENT >"$repo/games/$game/.knowledge-status"
  printf 'compiled %s\n' "$game" > \
    "$repo/.gf/artifacts/$game/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/web/web-release.tar.gz"
  jq -n --arg game "$game" --arg version "$version" --arg state "$state" \
    --argjson versionCode "$version_code" \
    '{game:$game,versionName:$version,versionCode:$versionCode,state:$state,evidence:{}}' > \
    "$repo/games/$game/docs/releases/$version/release-state.json"
}

set_knowledge_status() {
  printf '%s\n' "$2" >"$repo/games/$1/.knowledge-status"
}

mark_superseded_from() {
  local game="$1" version="$2" previous_version="$3" previous_code="$4"
  local state_file="$repo/games/$game/docs/releases/$version/release-state.json" temporary
  temporary="$(mktemp "$repo/games/$game/docs/releases/$version/.state.XXXXXXXX")"
  jq --arg previousVersion "$previous_version" --argjson previousCode "$previous_code" '
      .external.supersededFrom={versionName:$previousVersion,
        versionCode:$previousCode,state:"CLOSED_TEST_STARTED"}
    ' "$state_file" >"$temporary"
  mv "$temporary" "$state_file"
}

typed_ref() {
  local kind="$1" path="$2" digest
  digest="$(sha256sum "$repo/$path")"
  printf '%s:%s:%s\n' "$kind" "$path" "${digest%% *}"
}

preview_evidence_for() {
  local source_sha
  source_sha="$(<"$repo/games/$1/.preview-source-sha")"
  typed_ref preview-artifact \
    ".gf/artifacts/$1/$source_sha/web/web-release.tar.gz"
}

goal_value() {
  jq -r "$2" "$state_root/$1.json"
}

decision_evidence_for() {
  local game="$1" version path digest state_file temporary
  version="$(sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\)+.*/\1/p' "$repo/games/$game/pubspec.yaml")"
  path="games/$game/docs/releases/$version/evidence/decisions/core.json"
  mkdir -p "$repo/$(dirname "$path")"
  jq -n --arg game "$game" \
    '{schemaVersion:1,game:$game,kind:"core-design-decision",outcome:"APPROVE"}' >"$repo/$path"
  digest="$(sha256sum "$repo/$path" | awk '{print $1}')"
  state_file="$repo/games/$game/docs/releases/$version/release-state.json"
  temporary="$(mktemp "$repo/games/$game/docs/releases/$version/.state.XXXXXXXX")"
  jq --arg path "$path" --arg sha "$digest" \
    '.evidence.designDecision={path:$path,sha256:$sha}' "$state_file" >"$temporary"
  mv "$temporary" "$state_file"
  typed_ref decision-receipt "$path"
}

workflow_decision_evidence_for() {
  "$workflow" record-decision "$1" --outcome APPROVE \
    --observation 'Owner approved the exact focused mechanic and prototype contract.'
}

product_binding_for() {
  local game="$1" record path receipt_sha fingerprint web_fingerprint
  record="$(jq -c '[.activeGoal.evidence[] | select(
      .conclusion == "IMPLEMENTED" and .kind == "product-source")] | last' \
    "$state_root/$game.json")"
  path="$(jq -r .path <<<"$record")"
  receipt_sha="$(jq -r .sha256 <<<"$record")"
  fingerprint="$(jq -r .productSourceSha256 "$repo/$path")"
  web_fingerprint="$(jq -r .webSourceSha256 "$repo/$path")"
  jq -cn --arg path "$path" --arg receiptSha256 "$receipt_sha" \
    --arg productSourceSha256 "$fingerprint" --arg webSourceSha256 "$web_fingerprint" \
    '{receiptPath:$path,receiptSha256:$receiptSha256,
      productSourceSha256:$productSourceSha256,webSourceSha256:$webSourceSha256}'
}

preview_binding_for() {
  local game="$1" record source_sha product_sha
  record="$(jq -c '[.activeGoal.evidence[] | select(
      .conclusion == "WEB_VALIDATED" and .kind == "preview-artifact")] | last' \
    "$state_root/$game.json")"
  source_sha="$(<"$repo/games/$game/.preview-source-sha")"
  product_sha="$(<"$repo/games/$game/.preview-product-source-sha")"
  jq -cn --arg sourceSha256 "$source_sha" --arg productSourceSha256 "$product_sha" \
    --arg artifactPath "$(jq -r .path <<<"$record")" \
    --arg artifactSha256 "$(jq -r .sha256 <<<"$record")" \
    '{sourceSha256:$sourceSha256,productSourceSha256:$productSourceSha256,
      artifactPath:$artifactPath,artifactSha256:$artifactSha256}'
}

feedback_evidence_for() {
  local game="$1" outcome="$2"
  "$workflow" record-feedback "$game" --outcome "$outcome" \
    --provenance game-owner --note-id "games-factory:$game:feedback" \
    --observation 'Focused owner browser feedback recorded.'
}

verification_evidence_for() {
  local game="$1"
  local tests_path="games/$1/docs/evidence/workflow/targeted-tests.txt"
  local review_path="games/$1/docs/evidence/workflow/scoped-review.txt"
  local tests_sha review_sha criteria
  printf '%s\n' 'targeted tests: PASS' >"$repo/$tests_path"
  printf '%s\n' 'scoped review: PASS' >"$repo/$review_path"
  tests_sha="$(sha256sum "$repo/$tests_path" | awk '{print $1}')"
  review_sha="$(sha256sum "$repo/$review_path" | awk '{print $1}')"
  "$workflow" record-verification "$game" \
    --check "targeted-tests:$tests_path:$tests_sha" \
    --check "scoped-review:$review_path:$review_sha"
}

classify_for() {
  local game="$1" class="$2" facets="$3"
  local criteria="${4:-dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd}"
  "$workflow" classify "$game" --change-class "$class" --facets "$facets" \
    --success-criteria-sha256 "$criteria" --json
}

android_evidence_for() {
  local game="$1" version path digest state_file temporary
  version="$(sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\)+.*/\1/p' "$repo/games/$game/pubspec.yaml")"
  path="games/$game/docs/releases/$version/evidence/decisions/android.json"
  mkdir -p "$repo/$(dirname "$path")"
  jq -n --arg game "$game" \
    '{schemaVersion:1,game:$game,kind:"prototype-disposition",outcome:"GO",
      binding:{reviewedArtifact:{kind:"debug-apk",sha256:"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"}}}' >"$repo/$path"
  digest="$(sha256sum "$repo/$path" | awk '{print $1}')"
  state_file="$repo/games/$game/docs/releases/$version/release-state.json"
  temporary="$(mktemp "$repo/games/$game/docs/releases/$version/.state.XXXXXXXX")"
  jq --arg path "$path" --arg sha "$digest" \
    '.evidence.prototypeDisposition={path:$path,sha256:$sha}' "$state_file" >"$temporary"
  mv "$temporary" "$state_file"
  typed_ref android-decision-receipt "$path"
}

release_evidence_for() {
  local game="$1" version path
  version="$(sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\)+.*/\1/p' "$repo/games/$game/pubspec.yaml")"
  path="games/$game/docs/releases/$version/release-state.json"
  typed_ref release-state "$path"
}

assert_route() {
  local json="$1" skill="$2" action="$3"
  jq -e --arg skill "$skill" --arg action "$action" \
    '.nextAction.skill == $skill and .nextAction.action == $action' \
    <<<"$json" >/dev/null
}

# A fresh delivery request starts a successor, and all worktrees must retain its revision.
make_game new-release CLOSED_TEST_STARTED
result="$($workflow begin new-release --intent deliver --request-summary 'Publish the new design.' --json)"
jq -e '.activeGoal.change.classification == "unclassified" and
  .activeGoal.releaseTarget == null and
  (.activeGoal.requestedProductSourceSha256 | test("^[0-9a-f]{64}$"))' <<<"$result" >/dev/null
original_product="$(cat "$repo/games/new-release/.product-source-sha")"
if $workflow assert-release-target new-release 0.2.0+2 >/dev/null 2>&1; then
  echo 'new release accepted its consumed predecessor version' >&2; exit 1
fi
if $workflow assert-release-target new-release 0.2.1+3 >/dev/null 2>&1; then
  echo 'publication accepted an unbound successor' >&2; exit 1
fi
# Represent the target binding that HANDOFF_READY records after qualification.
jq '.activeGoal.releaseTarget = {versionName:"0.2.1",versionCode:3}' \
  "$state_root/new-release.json" > "$state_root/new-release.tmp"
mv "$state_root/new-release.tmp" "$state_root/new-release.json"
$workflow assert-release-target new-release 0.2.1+3
printf '%s\n' "$(sha 999)" > "$repo/games/new-release/.product-source-sha"
if $workflow assert-release-target new-release 0.2.1+3 >/dev/null 2>&1; then
  echo 'new release accepted another worktree source' >&2; exit 1
fi
result="$($workflow status new-release --json)"
jq -e '.nextAction.action == "restore-requested-revision" and .targetReached == false' <<<"$result" >/dev/null
printf '%s\n' "$original_product" > "$repo/games/new-release/.product-source-sha"
$workflow assert-release-target new-release 0.2.1+3
# A manifest-only version bump does not replace the goal or bind the old version.
sed -i 's/version: 0.2.0+2/version: 0.2.1+3/' "$repo/games/new-release/pubspec.yaml"
retry="$($workflow begin new-release --intent deliver --request-summary 'Publish the new design.' --json)"
jq -e --arg id "$(jq -r .activeGoal.id <<<"$result")" '.activeGoal.id == $id and .activeGoal.releaseTarget == {versionName:"0.2.1",versionCode:3}' <<<"$retry" >/dev/null
echo 'workflow release revision guard tests passed'

# Repeating a completed publication request is a no-op; a different explicit
# version must still be validated rather than silently returning the old goal.
make_game new-release CLOSED_TEST_STARTED 0.2.1 3
jq '.activeGoal.status = "COMPLETED" | .activeGoal.outcome = "closed-test-delivered"' \
  "$state_root/new-release.json" > "$state_root/new-release.tmp"
mv "$state_root/new-release.tmp" "$state_root/new-release.json"
completed_retry="$($workflow begin new-release --intent deliver --request-summary 'Publish the new design.' --json)"
jq -e --arg id "$(jq -r .activeGoal.id <<<"$retry")" '.activeGoal.id == $id and .status == "COMPLETED"' <<<"$completed_retry" >/dev/null
if $workflow begin new-release --intent deliver --request-summary 'Publish the new design.' \
  --release-version 0.2.2+4 --json >/dev/null 2>&1; then
  echo 'completed retry ignored a different explicitly requested version' >&2; exit 1
fi

# Delivery extensions retain their own idempotency identity after completion.
jq '.activeGoal.extensions = [{requestSha256:("Publish the verified revision." | @base64),
  requestSummary:"Publish the verified revision.",fromTarget:"playable-verified",
  toTarget:"closed-test-delivered",extendedAt:.activeGoal.startedAt}]' \
  "$state_root/new-release.json" > "$state_root/new-release.tmp"
extension_sha="$(printf 'Publish the verified revision.' | sha256sum | awk '{print $1}')"
jq --arg sha "$extension_sha" '.activeGoal.extensions[0].requestSha256=$sha' \
  "$state_root/new-release.tmp" > "$state_root/new-release.json"
result="$($workflow extend new-release --goal closed-test-delivered \
  --request-summary 'Publish the verified revision.' --json)"
jq -e '.status == "COMPLETED"' <<<"$result" >/dev/null
result="$($workflow begin new-release --intent deliver \
  --request-summary 'Publish the verified revision.' --json)"
jq -e --arg id "$(jq -r .activeGoal.id <<<"$completed_retry")" \
  '.activeGoal.id == $id and .status == "COMPLETED"' <<<"$result" >/dev/null

# A first-release scaffold is not pinned before gameplay has been implemented.
make_game first-delivery DESIGN_PENDING
result="$($workflow begin first-delivery --intent deliver --request-summary 'Develop and release the approved game.' --json)"
jq -e '.activeGoal.requestedProductSourceSha256 == null and .activeGoal.releaseTarget == null' <<<"$result" >/dev/null

# A material replacement with validated owner waiver routes to handoff, while
# the same change without a waiver still requires Android acceptance.
make_game waived-routing PROTOTYPE_ACCEPTED
$workflow begin waived-routing --intent improve --goal closed-test-delivered \
  --change-class defect-presentation --request-summary 'Release the new airport design.' --json >/dev/null
classify_for waived-routing defect-presentation presentation-assets,material-experience >/dev/null
$workflow progress waived-routing --phase IMPLEMENTED --json >/dev/null
$workflow progress waived-routing --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for waived-routing)" --json >/dev/null
result="$($workflow progress waived-routing --phase VERIFIED \
  --evidence "$(verification_evidence_for waived-routing)" --json)"
assert_route "$result" games-factory-development obtain-android-experience-acceptance
waived_path="$repo/games/waived-routing/docs/releases/0.2.0/release-state.json"
jq '.external.closedTestUpdate.deviceReviewWaiver = {authorizedByRole:"product_owner"}' \
  "$waived_path" > "$waived_path.tmp"
mv "$waived_path.tmp" "$waived_path"
result="$($workflow status waived-routing --json)"
assert_route "$result" games-factory-development prepare-delivery-handoff

# A stale baseline must be repaired and superseded before asking for a device
# build. Restoring its canonical evidence does not switch the requested source.
jq '.state="INVALID"' "$waived_path" > "$waived_path.tmp"
mv "$waived_path.tmp" "$waived_path"
result="$($workflow status waived-routing --json)"
assert_route "$result" games-factory-delivery repair-release-state
jq '.activeGoal.releaseBaseline.state="INVALID"' "$state_root/waived-routing.json" > "$state_root/waived-routing.tmp"
mv "$state_root/waived-routing.tmp" "$state_root/waived-routing.json"
make_game waived-routing CLOSED_TEST_STARTED
result="$($workflow status waived-routing --json)"
assert_route "$result" games-factory-development open-bounded-successor

# A changed tooling/product fingerprint cannot extend old verification; a new
# explicit catalogue request retains the historical goal and starts fresh.
jq '.activeGoal.target="playable-verified" | .activeGoal.outcome="playable-verified" |
  .activeGoal.status="COMPLETED"' "$state_root/waived-routing.json" > "$state_root/waived-routing.tmp"
mv "$state_root/waived-routing.tmp" "$state_root/waived-routing.json"
printf '%s\n' "$(sha 777)" > "$repo/games/waived-routing/.product-source-sha"
result="$($workflow begin waived-routing --intent deliver --goal catalogue-published \
  --request-summary 'Publish changed tooling with the accepted design.' --json)"
assert_route "$result" games-factory-development classify-change
jq -e '.history[-1].status == "COMPLETED"' "$state_root/waived-routing.json" >/dev/null

# Catalogue is an independent publication target and never claims Play delivery.
make_game catalogue-no-preview CLOSED_TEST_STARTED
$workflow begin catalogue-no-preview --intent deliver --goal catalogue-published \
  --request-summary 'Publish the independently reviewed update.' --json >/dev/null
classify_for catalogue-no-preview defect-presentation presentation-assets,product-source >/dev/null
result="$($workflow progress catalogue-no-preview --phase IMPLEMENTED --json)"
assert_route "$result" games-factory-development verify-revision
printf '%s\n' "$(sha 888)" > "$repo/games/catalogue-no-preview/.preview-product-source-sha"
result="$($workflow progress catalogue-no-preview --phase VERIFIED \
  --evidence "$(verification_evidence_for catalogue-no-preview)" --json)"
assert_route "$result" games-factory-development open-bounded-successor
# Explicit feedback and core mechanics retain the browser gate.
for gated_class in feedback core; do
  make_game "catalogue-$gated_class-gate" PROTOTYPE_ACCEPTED
  $workflow begin "catalogue-$gated_class-gate" --intent deliver --goal catalogue-published \
    --change-class defect-presentation --request-summary 'Retain required product gates.' --json >/dev/null
  classify_for "catalogue-$gated_class-gate" defect-presentation presentation-assets,feedback-required >/dev/null
  $workflow progress "catalogue-$gated_class-gate" --phase IMPLEMENTED --json >/dev/null
  if [[ "$gated_class" == core ]]; then
    jq '.activeGoal.change.classification="core-mechanic" | .activeGoal.change.facets=["product-source"]' \
      "$state_root/catalogue-$gated_class-gate.json" > "$state_root/gate.tmp"
    mv "$state_root/gate.tmp" "$state_root/catalogue-$gated_class-gate.json"
  fi
  if $workflow progress "catalogue-$gated_class-gate" --phase VERIFIED \
    --evidence "$(verification_evidence_for "catalogue-$gated_class-gate")" --json >/dev/null 2>&1; then
    echo 'catalogue skipped a required core/feedback gate' >&2; exit 1
  fi
done
make_game catalogue-route CANDIDATE_QUALIFIED
result="$($workflow begin catalogue-route --intent deliver --goal catalogue-published \
  --request-summary 'Deploy this game to catalogue.' --json)"
assert_route "$result" games-factory publish-catalogue
jq -e '.activeGoal.releaseTarget.versionName == "0.2.0" and
  .activeGoal.requestedProductSourceSha256 != null and .observed.preview == null' <<<"$result" >/dev/null
if $workflow transition catalogue-route --status COMPLETED --outcome catalogue-published \
  --evidence "$(release_evidence_for catalogue-route)" --json >/dev/null 2>&1; then
  echo 'catalogue accepted release state without publication readback' >&2; exit 1
fi
catalogue_dir="$repo/.gf/catalogue/catalogue-route/$(printf 'b%.0s' {1..64})"
mkdir -p "$catalogue_dir"
printf 'qualified catalogue artifact\n' > "$catalogue_dir/artifact"
catalogue_sha="$(sha256sum "$catalogue_dir/artifact" | awk '{print $1}')"
jq -n --arg path "$catalogue_dir/artifact" --arg sha "$catalogue_sha" '
  {ok:true,game:"catalogue-route",version:"0.2.0",versionCode:2,sourceSha256:("b"*64),
   signingIdentity:{uploadCertificateSha256:("c"*64)},
   artifacts:{aab:{path:$path,sha256:$sha},apk:{path:$path,sha256:$sha},web:{path:$path,sha256:$sha}},
   catalogue:{playEligible:true,playAccessed:false,readback:{ok:true,release:{sourceSha256:("b"*64),
     version:"0.2.0",versionCode:2,playEligible:true,playPublicationAction:{enabled:true,label:"Publish to Google Play"},
     playArtifact:{versionName:"0.2.0",versionCode:2,sha256:$sha,packageName:"org.test.game",uploadCertificateSha256:("c"*64)},
     apk:{sha256:$sha},web:{sha256:$sha}}}}}' > "$catalogue_dir/publication.json"
result="$($workflow transition catalogue-route --status COMPLETED --outcome catalogue-published \
  --evidence "$(typed_ref catalogue-receipt "${catalogue_dir#"$repo"/}/publication.json")" --json)"
jq -e '.status == "COMPLETED" and .activeGoal.outcome == "catalogue-published"' <<<"$result" >/dev/null
result="$($workflow begin catalogue-route --intent deliver --goal catalogue-published \
  --request-summary 'Deploy this game to catalogue.' --json)"
jq -e '.status == "COMPLETED" and .activeGoal.occurrence == 1' <<<"$result" >/dev/null
printf 'corrupted artifact\n' > "$catalogue_dir/artifact"
result="$($workflow status catalogue-route --json)"
jq -e '.status == "BLOCKED" and .targetReached == false' <<<"$result" >/dev/null
printf 'qualified catalogue artifact\n' > "$catalogue_dir/artifact"
jq '.elapsedMs = 1' "$catalogue_dir/publication.json" > "$catalogue_dir/publication.next.json"
mv "$catalogue_dir/publication.next.json" "$catalogue_dir/publication.json"
result="$($workflow transition catalogue-route --status COMPLETED --outcome catalogue-published \
  --evidence "$(typed_ref catalogue-receipt "${catalogue_dir#"$repo"/}/publication.json")" --json)"
jq -e '.status == "COMPLETED" and .activeGoal.occurrence == 1 and
  ([.activeGoal.evidence[] | select(.conclusion == "CATALOGUE_PUBLISHED")] | length == 1)' <<<"$result" >/dev/null
make_game catalogue-version-drift CANDIDATE_QUALIFIED
$workflow begin catalogue-version-drift --intent deliver --goal catalogue-published \
  --request-summary 'Publish exact qualified catalogue candidate.' --json >/dev/null
make_game catalogue-version-drift CANDIDATE_QUALIFIED 0.2.1 3
result="$($workflow status catalogue-version-drift --json)"
assert_route "$result" games-factory reconcile-release-version-drift
make_game catalogue-replaces-legacy CANDIDATE_QUALIFIED
$workflow begin catalogue-replaces-legacy --intent deliver --request-summary 'Old Play request.' --json >/dev/null
result="$($workflow begin catalogue-replaces-legacy --intent deliver --goal catalogue-published \
  --request-summary 'Deploy to catalogue only.' --json)"
assert_route "$result" games-factory publish-catalogue
jq -e '.history[-1].status == "STOPPED"' "$state_root/catalogue-replaces-legacy.json" >/dev/null

if [[ "${1:-}" == --release-intent-only ]]; then exit 0; fi

# New game: the create default continues to closed testing, starting at scaffold.
result="$($workflow begin new-path --intent create \
  --request-summary 'Create a compact replayable game and deliver it to closed testing.' --json)"
jq -e '.activeGoal.target == "closed-test-delivered"' <<<"$result" >/dev/null
jq -e '.activeGoal.change.classification == "core-mechanic" and
  (.activeGoal.requestSummary | contains("compact replayable"))' <<<"$result" >/dev/null
assert_route "$result" games-factory-development scaffold-game

# Early browser feedback is a resumable pause, not a release state.
make_game early-pivot DESIGN_APPROVED
result="$($workflow begin early-pivot --intent create \
  --request-summary 'Validate the steering concept in the browser before Android.' --json)"
assert_route "$result" games-factory-development classify-change
result="$(classify_for early-pivot core-mechanic rules,controls)"
assert_route "$result" games-factory-development obtain-core-mechanic-decision
result="$($workflow progress early-pivot --phase DECISION_APPROVED \
  --evidence "$(workflow_decision_evidence_for early-pivot)" --json)"
assert_route "$result" games-factory-development implement-bounded-revision
result="$($workflow progress early-pivot --phase IMPLEMENTED --json)"
assert_route "$result" games-factory-preview publish-and-smoke

# ITERATE cannot advance by re-recording an unchanged implementation.
make_game iterate-source PROTOTYPE_ACCEPTED
$workflow begin iterate-source --intent improve --change-class minor-mechanic \
  --request-summary 'Iterate a represented timing mechanic.' --json >/dev/null
classify_for iterate-source minor-mechanic rules,feedback-required >/dev/null
$workflow progress iterate-source --phase IMPLEMENTED --json >/dev/null
$workflow progress iterate-source --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for iterate-source)" --json >/dev/null
$workflow progress iterate-source --phase FEEDBACK_REVIEWED \
  --evidence "$(feedback_evidence_for iterate-source ITERATE)" --json >/dev/null
if $workflow progress iterate-source --phase IMPLEMENTED --json >/dev/null 2>&1; then
  echo 'workflow accepted an unchanged product fingerprint for ITERATE' >&2
  exit 1
fi
printf '%s\n' bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  >"$repo/games/iterate-source/.product-source-sha"
$workflow progress iterate-source --phase IMPLEMENTED --json >/dev/null
jq -e '
    [.activeGoal.evidence[] | select(.conclusion == "IMPLEMENTED" and
      .kind == "product-source")] | length == 1 and
    (.[0].path | startswith("games/early-pivot/docs/evidence/workflow/"))
  ' <<<"$result" >/dev/null
source_receipt="$(jq -r '.activeGoal.evidence[] |
  select(.conclusion == "IMPLEMENTED").path' <<<"$result")"
jq -e '.kind == "product-source-fingerprint" and .platform == "product" and
  (.productSourceSha256 | test("^[a-f0-9]{64}$")) and
  (.webSourceSha256 | test("^[a-f0-9]{64}$"))' \
  "$repo/$source_receipt" >/dev/null
source_receipt_sha="$(sha256sum "$repo/$source_receipt" | awk '{print $1}')"
if $workflow progress early-pivot --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for early-pivot)" \
  --evidence "product-source:$source_receipt:$source_receipt_sha" \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted multiple evidence references for one conclusion' >&2
  exit 1
fi
result="$($workflow progress early-pivot --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for early-pivot)" --json)"
assert_route "$result" games-factory-development collect-browser-feedback
if $workflow progress early-pivot --phase VERIFIED \
  --evidence "$(verification_evidence_for early-pivot)" --json >/dev/null 2>&1; then
  echo 'workflow skipped required browser feedback' >&2
  exit 1
fi

# A declared workflow smoke test keeps the two product decisions but does not
# manufacture a browser observation or stop at an extra feedback gate.
make_game smoke-route DESIGN_APPROVED
result="$($workflow begin smoke-route --intent create \
  --validation-mode workflow-smoke \
  --request-summary 'Exercise the factory with delegated intermediate acceptance.' --json)"
result="$(classify_for smoke-route core-mechanic rules,controls,feedback-required)"
jq -e '.activeGoal.beginParameters.validationMode == "workflow-smoke" and
  (.activeGoal.change.facets | index("feedback-required") | not)' <<<"$result" >/dev/null
$workflow progress smoke-route --phase DECISION_APPROVED \
  --evidence "$(workflow_decision_evidence_for smoke-route)" --json >/dev/null
$workflow progress smoke-route --phase IMPLEMENTED --json >/dev/null
$workflow progress smoke-route --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for smoke-route)" --json >/dev/null
result="$($workflow status smoke-route --json)"
assert_route "$result" games-factory-development verify-revision
$workflow progress smoke-route --phase VERIFIED \
  --evidence "$(verification_evidence_for smoke-route)" --json >/dev/null
result="$($workflow status smoke-route --json)"
assert_route "$result" games-factory-development obtain-android-experience-acceptance

# Explicit owner delegation is a distinct normal-mode authority. It records the
# exact grant, permits an agent core decision, and stops at local verification
# without manufacturing player feedback or Android/release authority.
make_game delegated-route DESIGN_PENDING
result="$($workflow begin delegated-route --intent create --goal playable-verified \
  --request-summary 'Create a local playable chosen by the delegated agent.' --json)"
authorization='Choose the exact mechanic and prototype without intermediate decisions; stop at the first owner APK review.'
authorization_sha="$(printf '%s' "$authorization" | sha256sum | awk '{print $1}')"
result="$($workflow delegate-development delegated-route \
  --authorization-text "$authorization" --authorization-sha256 "$authorization_sha" --json)"
jq -e --arg authorizationSha "$authorization_sha" '
    .activeGoal.beginParameters.validationMode == "normal" and
    .activeGoal.target == "playable-verified" and
    .activeGoal.delegatedDevelopmentAuthority.authorizationSha256 == $authorizationSha and
    (.activeGoal.change.facets | index("feedback-required") | not)
  ' <<<"$result" >/dev/null
authority_path="$(jq -r .activeGoal.delegatedDevelopmentAuthority.path <<<"$result")"
authority_receipt_sha="$(jq -r .activeGoal.delegatedDevelopmentAuthority.sha256 <<<"$result")"
[[ "$(sha256sum "$repo/$authority_path" | awk '{print $1}')" == "$authority_receipt_sha" ]]
jq -e --arg authorization "$authorization" --arg authorizationSha "$authorization_sha" '
    .authorizationText == $authorization and .authorizationSha256 == $authorizationSha and
    .authorizedByRole == "game-owner" and .delegatedToRole == "agent" and
    .scope == {target:"playable-verified",coreDesignDecision:true,
      browserFeedbackRequired:false,playerExperience:"unknown",
      androidDisposition:false,releaseContract:false,externalMutation:false}
  ' "$repo/$authority_path" >/dev/null
result="$(classify_for delegated-route core-mechanic rules,controls,feedback-required)"
jq -e '.activeGoal.beginParameters.validationMode == "normal" and
  (.activeGoal.change.facets | index("feedback-required") | not)' <<<"$result" >/dev/null
delegated_decision="$($workflow record-decision delegated-route --outcome APPROVE \
  --observation 'Agent approves the exact current mechanic and bounded prototype contract.')"
delegated_decision_path="$(cut -d: -f2 <<<"$delegated_decision")"
jq -e --arg authorityPath "$authority_path" --arg authoritySha "$authority_receipt_sha" '
    .decisionMaker == {identity:"Games Factory development agent",role:"agent"} and
    .provenance == "native-delegated" and .outcome == "APPROVE" and
    .workflowAuthority == {path:$authorityPath,sha256:$authoritySha} and
    all(.checks[]; .result == "APPROVED")
  ' "$repo/$delegated_decision_path" >/dev/null
$workflow progress delegated-route --phase DECISION_APPROVED \
  --evidence "$delegated_decision" --json >/dev/null
$workflow progress delegated-route --phase IMPLEMENTED --json >/dev/null
$workflow progress delegated-route --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for delegated-route)" --json >/dev/null
result="$($workflow status delegated-route --json)"
assert_route "$result" games-factory-development verify-revision
$workflow progress delegated-route --phase VERIFIED \
  --evidence "$(verification_evidence_for delegated-route)" --json >/dev/null
result="$($workflow status delegated-route --json)"
jq -e '.targetReached == true and
  ([.activeGoal.evidence[].conclusion] | index("FEEDBACK_REVIEWED") | not)' \
  <<<"$result" >/dev/null

make_game delegated-too-far DESIGN_PENDING
$workflow begin delegated-too-far --intent create --goal android-accepted \
  --request-summary 'Try to delegate through Android acceptance.' --json >/dev/null
if $workflow delegate-development delegated-too-far \
  --authorization-text "$authorization" --json >/dev/null 2>&1; then
  echo 'workflow delegated authority beyond playable-verified' >&2
  exit 1
fi

make_game delegated-reject DESIGN_PENDING
$workflow begin delegated-reject --intent create --goal design-approved \
  --request-summary 'Let the delegated agent reject an unsuitable design.' --json >/dev/null
$workflow delegate-development delegated-reject \
  --authorization-text "$authorization" --json >/dev/null
classify_for delegated-reject core-mechanic rules >/dev/null
delegated_reject="$($workflow record-decision delegated-reject --outcome REJECT \
  --observation 'Agent rejects the current design against its bounded criteria.')"
delegated_reject_path="$(cut -d: -f2 <<<"$delegated_reject")"
jq -e '.decisionMaker.role == "agent" and .provenance == "native-delegated" and
  .outcome == "REJECT" and all(.checks[]; .result == "REJECTED")' \
  "$repo/$delegated_reject_path" >/dev/null
if $workflow progress delegated-reject --phase DECISION_APPROVED \
  --evidence "$delegated_reject" --json >/dev/null 2>&1; then
  echo 'workflow treated a delegated REJECT as design approval' >&2
  exit 1
fi

# A journal that claims delegation must never fall back to owner provenance when
# the bound authority receipt has drifted or disappeared.
make_game delegated-invalid-classify DESIGN_PENDING
$workflow begin delegated-invalid-classify --intent create --goal playable-verified \
  --request-summary 'Reject stale authority while classifying.' --json >/dev/null
invalid_result="$($workflow delegate-development delegated-invalid-classify \
  --authorization-text "$authorization" --json)"
invalid_authority="$(jq -r .activeGoal.delegatedDevelopmentAuthority.path <<<"$invalid_result")"
jq '.scope.externalMutation = true' "$repo/$invalid_authority" > "$repo/$invalid_authority.tmp"
mv "$repo/$invalid_authority.tmp" "$repo/$invalid_authority"
if classify_for delegated-invalid-classify core-mechanic rules >/dev/null 2>&1; then
  echo 'workflow classified a goal with invalid delegated authority' >&2
  exit 1
fi

make_game delegated-invalid-decision DESIGN_PENDING
$workflow begin delegated-invalid-decision --intent create --goal playable-verified \
  --request-summary 'Reject stale authority while recording a decision.' --json >/dev/null
invalid_result="$($workflow delegate-development delegated-invalid-decision \
  --authorization-text "$authorization" --json)"
classify_for delegated-invalid-decision core-mechanic rules >/dev/null
invalid_authority="$(jq -r .activeGoal.delegatedDevelopmentAuthority.path <<<"$invalid_result")"
jq '.scope.externalMutation = true' "$repo/$invalid_authority" > "$repo/$invalid_authority.tmp"
mv "$repo/$invalid_authority.tmp" "$repo/$invalid_authority"
if $workflow record-decision delegated-invalid-decision --outcome APPROVE \
  --observation 'This must fail instead of fabricating an owner decision.' >/dev/null 2>&1; then
  echo 'workflow fell back to owner provenance for invalid delegated authority' >&2
  exit 1
fi
result="$($workflow transition early-pivot --status FEEDBACK_REQUESTED \
  --outcome web-feedback-ready --reason 'Review the represented mechanic in browser.' \
  --json)"
jq -e '.status == "FEEDBACK_REQUESTED" and (.targetReached | not)' \
  <<<"$result" >/dev/null
$workflow resume early-pivot --json >/dev/null
result="$($workflow progress early-pivot --phase FEEDBACK_REVIEWED \
  --evidence "$(feedback_evidence_for early-pivot PIVOT)" --json)"
assert_route "$result" games-factory-development reclassify-feedback-pivot
if $workflow progress early-pivot --phase IMPLEMENTED --json >/dev/null 2>&1; then
  echo 'workflow treated PIVOT as an iteration' >&2
  exit 1
fi

# Presentation-only feedback keeps the default improvement target bounded.
make_game clearer-hud CLOSED_TEST_STARTED
result="$($workflow begin clearer-hud --intent improve \
  --change-class defect-presentation \
  --request-summary 'Increase HUD contrast without changing rules or controls.' --json)"
jq -e '.activeGoal.target == "playable-verified"' <<<"$result" >/dev/null
assert_route "$result" games-factory-development classify-change
result="$(classify_for clearer-hud defect-presentation presentation-assets)"
assert_route "$result" games-factory-development implement-bounded-revision
result="$($workflow progress clearer-hud --phase IMPLEMENTED --json)"
assert_route "$result" games-factory-preview publish-and-smoke
result="$($workflow progress clearer-hud --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for clearer-hud)" --json)"
assert_route "$result" games-factory-development verify-revision
result="$($workflow progress clearer-hud --phase VERIFIED \
  --evidence "$(verification_evidence_for clearer-hud)" --json)"
jq -e '.targetReached == true' <<<"$result" >/dev/null

# A minor mechanic change reuses the same bounded revision worker.
make_game risk-score CLOSED_TEST_STARTED
result="$($workflow begin risk-score --intent improve \
  --change-class minor-mechanic \
  --request-summary 'Add a bounded risky-route score bonus.' --json)"
assert_route "$result" games-factory-development classify-change
result="$(classify_for risk-score minor-mechanic rules)"
assert_route "$result" games-factory-development implement-bounded-revision

# A core mechanic change reopens the focused product decision.
make_game live-steering CLOSED_TEST_STARTED
result="$($workflow begin live-steering --intent improve \
  --goal closed-test-delivered --change-class core-mechanic \
  --request-summary 'Replace tap steering with continuous drag steering and release it.' --json)"
jq -e '.activeGoal.releaseTarget == null' <<<"$result" >/dev/null
assert_route "$result" games-factory-development classify-change
result="$(classify_for live-steering core-mechanic rules,controls)"
assert_route "$result" games-factory-development obtain-core-mechanic-decision
result="$($workflow progress live-steering --phase DECISION_APPROVED \
  --evidence "$(workflow_decision_evidence_for live-steering)" --json)"
assert_route "$result" games-factory-development implement-bounded-revision
result="$($workflow progress live-steering --phase IMPLEMENTED --json)"
assert_route "$result" games-factory-preview publish-and-smoke
result="$($workflow progress live-steering --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for live-steering)" --json)"
assert_route "$result" games-factory-development collect-browser-feedback
agent_feedback="$($workflow record-feedback live-steering --outcome PASS \
  --provenance agent-review --observation 'Agent review alone passed.')"
if $workflow progress live-steering --phase FEEDBACK_REVIEWED \
  --evidence "$agent_feedback" --json >/dev/null 2>&1; then
  echo 'workflow accepted agent review as required human feedback' >&2
  exit 1
fi
result="$($workflow progress live-steering --phase FEEDBACK_REVIEWED \
  --evidence "$(feedback_evidence_for live-steering PASS)" --json)"
assert_route "$result" games-factory-development verify-revision
if $workflow progress live-steering --phase IMPLEMENTED --json >/dev/null 2>&1; then
  echo 'workflow treated PASS as an iteration' >&2
  exit 1
fi
result="$($workflow progress live-steering --phase VERIFIED \
  --evidence "$(verification_evidence_for live-steering)" --json)"
assert_route "$result" games-factory-development open-core-successor
make_game live-steering DESIGN_PENDING 0.2.1 3
mark_superseded_from live-steering 0.2.1 0.2.0 2
result="$($workflow status live-steering --json)"
assert_route "$result" games-factory-development import-goal-decision
make_game live-steering DESIGN_APPROVED 0.2.1 3
mark_superseded_from live-steering 0.2.1 0.2.0 2
result="$($workflow status live-steering --json)"
assert_route "$result" games-factory-development obtain-android-experience-acceptance
result="$($workflow progress live-steering --phase ANDROID_ACCEPTED \
  --evidence "$(android_evidence_for live-steering)" --json)"
assert_route "$result" games-factory-development prepare-delivery-handoff
make_game live-steering MVP_FROZEN 0.2.1 3
set_knowledge_status live-steering CHANGED
if $workflow progress live-steering --phase HANDOFF_READY \
  --evidence "$(release_evidence_for live-steering)" --json >/dev/null 2>&1; then
  echo 'workflow created a handoff from changed high-level knowledge' >&2
  exit 1
fi
set_knowledge_status live-steering VALID_CURRENT
if GF_WORKFLOW_RUNTIME_MISSING=live-steering \
  $workflow progress live-steering --phase HANDOFF_READY \
  --evidence "$(release_evidence_for live-steering)" --json >/dev/null 2>&1; then
  echo 'workflow created a handoff without a committed runtime scenario' >&2
  exit 1
fi
result="$($workflow progress live-steering --phase HANDOFF_READY \
  --evidence "$(release_evidence_for live-steering)" --json)"
jq -e '.activeGoal.releaseTarget == {versionName:"0.2.1",versionCode:3}' \
  <<<"$result" >/dev/null
handoff_path="$(jq -r '[.activeGoal.evidence[] | select(.conclusion == "HANDOFF_READY")][0].path' <<<"$result")"
jq -e '.schemaVersion == 2 and
  .runtimeScenario.coverage == "launch-play-result-replay" and
  .runtimeScenario.stepCount == 4 and
  (.runtimeScenario.sha256 | test("^[0-9a-f]{64}$"))' \
  "$repo/$handoff_path" >/dev/null ||
  fail 'accepted-game handoff did not bind the validated runtime scenario'
assert_route "$result" games-factory-delivery advance
make_game live-steering CLOSED_TEST_STARTED 0.2.1 3
result="$($workflow status live-steering --json)"
jq -e '.targetReached == true and .nextAction.action == "record-completion"' \
  <<<"$result" >/dev/null

# A subsequent accepted release enters delivery without replaying development.
make_game next-release MVP_FROZEN 0.3.0
result="$($workflow begin next-release --intent deliver \
  --request-summary 'Deliver the accepted 0.3.0 build to closed testing.' --json)"
jq -e '.activeGoal.releaseTarget == {versionName:"0.3.0",versionCode:2}' \
  <<<"$result" >/dev/null
assert_route "$result" games-factory-delivery qualify-candidate

# Unresolved high-level knowledge routes to the exact storage worker and
# cannot be consumed as a product or delivery conclusion.
make_game knowledge-delivery MVP_FROZEN
set_knowledge_status knowledge-delivery CONFLICT
result="$($workflow begin knowledge-delivery --intent deliver \
  --request-summary 'Deliver only after the knowledge conflict is reconciled.' --json)"
jq -e '.status == "BLOCKED" and
  .observed.knowledge.status == "CONFLICT" and
  .nextAction.skill == "games-factory-knowledge" and
  .nextAction.action == "reconcile-knowledge-conflict"' <<<"$result" >/dev/null

make_game knowledge-iteration PROTOTYPE_ACCEPTED
set_knowledge_status knowledge-iteration CHANGED
result="$($workflow begin knowledge-iteration --intent improve \
  --change-class defect-presentation \
  --request-summary 'Continue a classified visual fix while note impact is pending.' --json)"
jq -e '.status == "BLOCKED" and .observed.knowledge.status == "CHANGED" and
  .nextAction.skill == "games-factory-knowledge" and
  .nextAction.action == "classify-note-changes" and
  any(.warnings[]; contains("High-level game knowledge is not current"))' \
  <<<"$result" >/dev/null
if $workflow progress knowledge-iteration --phase IMPLEMENTED --json >/dev/null 2>&1; then
  echo 'workflow consumed a product conclusion from changed knowledge' >&2
  exit 1
fi

# Assistance is preserved exactly and can later resume.
make_game mfa-needed MVP_FROZEN
$workflow begin mfa-needed --intent deliver \
  --request-summary 'Resume the approved closed-test delivery.' --json >/dev/null
result="$($workflow transition mfa-needed --status HUMAN_ASSIST \
  --reason 'Complete MFA for the already-approved Play operation.' --json)"
jq -e '.status == "HUMAN_ASSIST" and
  .nextAction.action == "resume-after-assist" and
  (.nextAction.reason | contains("MFA"))' <<<"$result" >/dev/null
$workflow resume mfa-needed --json >/dev/null

# BLOCKED is a resumable unfinished run condition, not permission to replace
# the durable goal with a different request.
make_game blocked-entry MVP_FROZEN
result="$($workflow begin blocked-entry --intent deliver \
  --request-summary 'Deliver after repairing the recorded local blocker.' --json)"
blocked_id="$(jq -r .activeGoal.id <<<"$result")"
$workflow transition blocked-entry --status BLOCKED \
  --reason 'Repair the recorded local prerequisite.' --json >/dev/null
repeat="$($workflow begin blocked-entry --intent deliver \
  --request-summary 'Deliver after repairing the recorded local blocker.' --json)"
jq -e --arg id "$blocked_id" \
  '.status == "BLOCKED" and .activeGoal.id == $id' <<<"$repeat" >/dev/null
if $workflow begin blocked-entry --intent deliver \
  --request-summary 'Silently replace the blocked goal.' --json >/dev/null 2>&1; then
  echo 'workflow replaced a blocked unfinished goal' >&2
  exit 1
fi
$workflow resume blocked-entry --json >/dev/null

# A failed/restarted delivery reuses the qualified candidate and resumes at Play.
make_game evidence-retry CANDIDATE_QUALIFIED
result="$($workflow begin evidence-retry --intent deliver \
  --constraint 'Keep the existing closed-track audience.' \
  --constraint 'Reuse the qualified candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' --json)"
assert_route "$result" games-factory-delivery resume-closed-test-delivery
repeat="$($workflow begin evidence-retry --intent deliver \
  --constraint 'Reuse the qualified candidate.' \
  --constraint 'Keep the existing closed-track audience.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' --json)"
[[ "$(jq -r .activeGoal.id <<<"$repeat")" == \
  "$(jq -r .activeGoal.id <<<"$result")" ]]

# Normalized equivalent parameters keep an active retry idempotent. Any
# material constraint, classification, or intended-version drift is rejected.
repeat="$($workflow begin evidence-retry --intent deliver \
  --release-version 0.2.0+2 \
  --constraint 'Keep the existing closed-track audience.' \
  --constraint 'Reuse the qualified candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' --json)"
[[ "$(jq -r .activeGoal.id <<<"$repeat")" == \
  "$(jq -r .activeGoal.id <<<"$result")" ]]
if $workflow begin evidence-retry --intent deliver \
  --release-version 0.2.1+3 \
  --constraint 'Keep the existing closed-track audience.' \
  --constraint 'Reuse the qualified candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' \
  --json >/dev/null 2>&1; then
  echo 'workflow ignored a changed active release target' >&2
  exit 1
fi

make_game fresh-version-mismatch CANDIDATE_QUALIFIED
if $workflow begin fresh-version-mismatch --intent deliver \
  --release-version 0.9.0+9 \
  --request-summary 'Deliver an unallocated version.' \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted an unallocated fresh delivery version' >&2
  exit 1
fi

make_game version-drift CANDIDATE_QUALIFIED
$workflow begin version-drift --intent deliver \
  --request-summary 'Deliver the allocated candidate.' --json >/dev/null
make_game version-drift CLOSED_TEST_STARTED 0.2.1 3
result="$($workflow status version-drift --json)"
jq -e '.status == "BLOCKED" and .targetReached == false and
  .nextAction.skill == "games-factory-delivery" and
  .nextAction.action == "reconcile-release-version-drift"' \
  <<<"$result" >/dev/null
if $workflow begin evidence-retry --intent deliver \
  --change-class minor-mechanic \
  --constraint 'Keep the existing closed-track audience.' \
  --constraint 'Reuse the qualified candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' \
  --json >/dev/null 2>&1; then
  echo 'workflow ignored a changed active change class' >&2
  exit 1
fi
if $workflow begin evidence-retry --intent deliver \
  --constraint 'Use a replacement candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' \
  --json >/dev/null 2>&1; then
  echo 'workflow ignored changed active constraints' >&2
  exit 1
fi
if $workflow begin evidence-retry --intent deliver --goal playable-verified \
  --constraint 'Keep the existing closed-track audience.' \
  --constraint 'Reuse the qualified candidate.' \
  --request-summary 'Retry the unchanged qualified closed-test candidate.' \
  --json >/dev/null 2>&1; then
  echo 'workflow ignored a changed active target' >&2
  exit 1
fi

if $workflow begin evidence-retry --intent deliver \
  --request-summary 'Replace the candidate with a different request.' --json >/dev/null 2>&1; then
  echo 'workflow replaced an unfinished non-equivalent goal' >&2
  exit 1
fi

# A later goal resumes from canonical design/prototype conclusions instead of
# replaying the approved mechanic decision.
make_game resumed-design DESIGN_APPROVED
decision_evidence_for resumed-design >/dev/null
result="$($workflow begin resumed-design --intent deliver \
  --request-summary 'Continue the approved design through implementation and delivery.' --json)"
jq -e '.activeGoal.change == null' <<<"$result" >/dev/null
assert_route "$result" games-factory-development build-first-playable-slice

make_game resumed-prototype PROTOTYPE_READY
result="$($workflow begin resumed-prototype --intent deliver \
  --request-summary 'Continue the verified prototype through browser feedback and delivery.' --json)"
jq -e '.activeGoal.change == null' <<<"$result" >/dev/null
assert_route "$result" games-factory-development obtain-android-experience-acceptance

# Successor versions are allocated by the typed release supersession command;
# intake must not persist an exact improvement target that command cannot honor.
make_game version-bound CLOSED_TEST_STARTED
if $workflow begin version-bound --intent improve \
  --goal closed-test-delivered --change-class minor-mechanic \
  --release-version 0.9.0+9 \
  --request-summary 'Ship the bounded revision specifically as 0.9.0+9.' \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted an unsupported explicit improvement release version' >&2
  exit 1
fi

# Typed proof drift is detected on resume and reopens only downstream evidence.
make_game stale-proof PROTOTYPE_ACCEPTED
$workflow begin stale-proof --intent improve --change-class defect-presentation \
  --request-summary 'Adjust the score label spacing.' --json >/dev/null
classify_for stale-proof defect-presentation presentation-assets >/dev/null
$workflow progress stale-proof --phase IMPLEMENTED --json >/dev/null
$workflow progress stale-proof --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for stale-proof)" --json >/dev/null
$workflow progress stale-proof --phase VERIFIED \
  --evidence "$(verification_evidence_for stale-proof)" --json >/dev/null
printf '\n' >>"$repo/games/stale-proof/docs/evidence/workflow/targeted-tests.txt"
result="$($workflow status stale-proof --json)"
jq -e '.status == "BLOCKED" and .observed.evidenceCurrent == false and
  .nextAction.action == "invalidate-stale-evidence"' <<<"$result" >/dev/null
result="$($workflow invalidate stale-proof --stale \
  --reason 'A verification check input changed after it was recorded.' --json)"
assert_route "$result" games-factory-development verify-revision
jq -e '.observed.evidenceCurrent == true and
  (.activeGoal.evidence | length) == 2 and
  .activeGoal.change.phase == "WEB_VALIDATED"' <<<"$result" >/dev/null
result="$($workflow progress stale-proof --phase VERIFIED \
  --evidence "$(verification_evidence_for stale-proof)" --json)"
jq -e '.targetReached == true' <<<"$result" >/dev/null

# A source fingerprint change invalidates IMPLEMENTED and its exact downstream
# preview and verification closure, while leaving earlier decisions reusable.
make_game source-drift PROTOTYPE_ACCEPTED
$workflow begin source-drift --intent improve --change-class defect-presentation \
  --request-summary 'Adjust one gameplay presentation detail.' --json >/dev/null
classify_for source-drift defect-presentation presentation-assets >/dev/null
$workflow progress source-drift --phase IMPLEMENTED --json >/dev/null
$workflow progress source-drift --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for source-drift)" --json >/dev/null
$workflow progress source-drift --phase VERIFIED \
  --evidence "$(verification_evidence_for source-drift)" --json >/dev/null
printf '%s\n' bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  >"$repo/games/source-drift/.product-source-sha"
printf '%s\n' bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  >"$repo/games/source-drift/.web-product-source-sha"
printf '%s\n' 'void main() { /* changed represented source */ }' \
  >"$repo/games/source-drift/lib/main.dart"
result="$($workflow status source-drift --json)"
jq -e '.status == "BLOCKED" and .observed.evidenceCurrent == false and
  .nextAction.action == "invalidate-stale-evidence"' <<<"$result" >/dev/null
result="$($workflow invalidate source-drift --stale \
  --reason 'The represented product source changed.' --json)"
jq -e '.activeGoal.change.phase == "ASSESSED" and
  (.activeGoal.evidence | length) == 0' <<<"$result" >/dev/null
assert_route "$result" games-factory-development implement-bounded-revision

# Android-only inputs participate in the workflow product fingerprint but not
# the web fingerprint. They stale IMPLEMENTED while the unchanged healthy web
# artifact remains reusable after the implementation receipt is refreshed.
make_game android-source-drift PROTOTYPE_ACCEPTED
$workflow begin android-source-drift --intent improve --change-class minor-mechanic \
  --request-summary 'Correct an Android lifecycle integration detail.' --json >/dev/null
classify_for android-source-drift minor-mechanic platform-lifecycle-save >/dev/null
$workflow progress android-source-drift --phase IMPLEMENTED --json >/dev/null
unchanged_preview="$(preview_evidence_for android-source-drift)"
$workflow progress android-source-drift --phase WEB_VALIDATED \
  --evidence "$unchanged_preview" --json >/dev/null
$workflow progress android-source-drift --phase VERIFIED \
  --evidence "$(verification_evidence_for android-source-drift)" --json >/dev/null
printf '%s\n' bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  >"$repo/games/android-source-drift/.product-source-sha"
printf '%s\n' 'android lifecycle source changed' \
  >"$repo/games/android-source-drift/android-change.txt"
result="$($workflow status android-source-drift --json)"
jq -e '.status == "BLOCKED" and .observed.evidenceCurrent == false and
  .observed.preview.sourceCurrent == true and
  .observed.preview.health == "healthy"' <<<"$result" >/dev/null
result="$($workflow invalidate android-source-drift --stale \
  --reason 'An Android-only product input changed.' --json)"
jq -e '.activeGoal.change.phase == "ASSESSED" and
  (.activeGoal.evidence | length) == 0' <<<"$result" >/dev/null
$workflow progress android-source-drift --phase IMPLEMENTED --json >/dev/null
result="$($workflow progress android-source-drift --phase WEB_VALIDATED \
  --evidence "$unchanged_preview" --json)"
jq -e '.activeGoal.change.phase == "WEB_VALIDATED" and
  .observed.preview.sourceCurrent == true' <<<"$result" >/dev/null

# Replacing the hosted preview receipt for unchanged product source reopens
# only browser validation, feedback, and later verification.
make_game preview-drift PROTOTYPE_ACCEPTED
$workflow begin preview-drift --intent improve --change-class minor-mechanic \
  --request-summary 'Validate a bounded timing adjustment with browser feedback.' \
  --json >/dev/null
$workflow classify preview-drift --change-class minor-mechanic \
  --facets feedback-required,rules \
  --success-criteria-sha256 dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd \
  --json >/dev/null
$workflow progress preview-drift --phase IMPLEMENTED --json >/dev/null
$workflow progress preview-drift --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for preview-drift)" --json >/dev/null
valid_feedback="$(feedback_evidence_for preview-drift PASS)"
feedback_rest="${valid_feedback#*:}"
feedback_path="${feedback_rest%:*}"
bad_feedback_payload="$(jq -cS \
  '.preview.sourceSha256 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"' \
  "$repo/$feedback_path")"
bad_feedback_sha="$(printf '%s\n' "$bad_feedback_payload" | sha256sum | awk '{print $1}')"
bad_feedback_path="$(dirname "$feedback_path")/feedback-$bad_feedback_sha.json"
printf '%s\n' "$bad_feedback_payload" >"$repo/$bad_feedback_path"
if $workflow progress preview-drift --phase FEEDBACK_REVIEWED \
  --evidence "feedback-receipt:$bad_feedback_path:$bad_feedback_sha" \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted feedback bound to a different preview receipt' >&2
  exit 1
fi
$workflow progress preview-drift --phase FEEDBACK_REVIEWED \
  --evidence "$valid_feedback" --json >/dev/null
$workflow progress preview-drift --phase VERIFIED \
  --evidence "$(verification_evidence_for preview-drift)" --json >/dev/null
new_preview_source=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
mkdir -p "$repo/.gf/artifacts/preview-drift/$new_preview_source/web"
printf '%s\n' 'replacement preview artifact' > \
  "$repo/.gf/artifacts/preview-drift/$new_preview_source/web/web-release.tar.gz"
printf '%s\n' "$new_preview_source" >"$repo/games/preview-drift/.preview-source-sha"
result="$($workflow status preview-drift --json)"
jq -e '.status == "BLOCKED" and .observed.evidenceCurrent == false' \
  <<<"$result" >/dev/null
result="$($workflow invalidate preview-drift --stale \
  --reason 'The hosted preview receipt changed.' --json)"
jq -e '.activeGoal.change.phase == "IMPLEMENTED" and
  ([.activeGoal.evidence[] | select(.conclusion == "IMPLEMENTED")] | length == 1)' \
  <<<"$result" >/dev/null
assert_route "$result" games-factory-preview publish-and-smoke

# Invalid historical release state warns but does not force unrelated product
# iteration through delivery repair.
make_game visual-only INVALID
result="$($workflow begin visual-only --intent improve \
  --change-class defect-presentation \
  --request-summary 'Fix a visual alignment defect only.' --json)"
assert_route "$result" games-factory-development classify-change
result="$(classify_for visual-only defect-presentation presentation-assets)"
assert_route "$result" games-factory-development implement-bounded-revision
jq -e '.warnings | length == 1' <<<"$result" >/dev/null

# Release-contract changes are detected but intentionally have no generic
# executable successor: a separately scoped migration decision is required.
make_game contract-change CLOSED_TEST_STARTED
result="$($workflow begin contract-change --intent improve \
  --goal closed-test-delivered --change-class release-contract \
  --request-summary 'Change the package and closed-test audience contract.' --json)"
jq -e '.status == "HUMAN_DECISION" and (.targetReached | not) and
  .nextAction.skill == "games-factory" and
  .nextAction.action == "scope-release-contract-migration" and
  (.nextAction.reason | contains("separate migration"))' <<<"$result" >/dev/null
if $workflow progress contract-change --phase DECISION_APPROVED \
  --evidence "$(decision_evidence_for contract-change)" \
  --json >/dev/null 2>&1; then
  echo 'workflow advanced a release-contract change with a core-design receipt' >&2
  exit 1
fi
make_game contract-change MVP_FROZEN
if $workflow progress contract-change --phase HANDOFF_READY \
  --evidence "$(release_evidence_for contract-change)" \
  --json >/dev/null 2>&1; then
  echo 'workflow advanced a release-contract change directly to handoff' >&2
  exit 1
fi

# An old same-game decision cannot approve a new core successor.
make_game old-decision CLOSED_TEST_STARTED
$workflow begin old-decision --intent improve --change-class core-mechanic \
  --request-summary 'Change the core timing loop.' --json >/dev/null
make_game old-decision DESIGN_PENDING 0.2.1 3
mark_superseded_from old-decision 0.2.1 0.2.0 2
classify_for old-decision core-mechanic rules,controls >/dev/null
old_path="games/old-decision/docs/releases/0.2.0/evidence/decisions/old.json"
mkdir -p "$repo/$(dirname "$old_path")"
jq -n '{schemaVersion:1,game:"old-decision",kind:"core-design-decision",outcome:"APPROVE"}' \
  >"$repo/$old_path"
if $workflow progress old-decision --phase DECISION_APPROVED \
  --evidence "$(typed_ref decision-receipt "$old_path")" --json >/dev/null 2>&1; then
  echo 'workflow accepted a predecessor design decision for a new core change' >&2
  exit 1
fi

if $workflow classify stale-proof --change-class defect-presentation \
  --facets invented-facet \
  --success-criteria-sha256 dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted a facet outside the canonical vocabulary' >&2
  exit 1
fi
if $workflow classify stale-proof --change-class defect-presentation \
  --facets presentation-assets --success-criteria-sha256 "$(sha 7)" \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted success criteria absent from current knowledge' >&2
  exit 1
fi

wrong_sha="$(sha 9)"
if $workflow begin hash-mismatch --intent create \
  --request-summary 'Exact resumable request.' --request-sha256 "$wrong_sha" \
  --json >/dev/null 2>&1; then
  echo 'workflow accepted a request hash that does not match its summary' >&2
  exit 1
fi

# A completed goal is bound to its requested typed terminal evidence.
result="$($workflow transition clearer-hud --status COMPLETED \
  --outcome playable-verified --json)"
jq -e '
    .status == "COMPLETED" and .targetReached == true and
    any(.activeGoal.evidence[]; .conclusion == "VERIFIED" and
      .kind == "verification-receipt")
  ' <<<"$result" >/dev/null
completed_id="$(jq -r .activeGoal.id <<<"$result")"
completed_occurrence="$(jq -r .activeGoal.occurrence <<<"$result")"
result="$($workflow begin clearer-hud --intent improve \
  --change-class defect-presentation \
  --request-summary 'Increase HUD contrast without changing rules or controls.' --json)"
new_id="$(jq -r .activeGoal.id <<<"$result")"
[[ "$new_id" != "$completed_id" ]]
jq -e --arg completedId "$completed_id" \
  --argjson completedOccurrence "$completed_occurrence" '
    .activeGoal.occurrence == ($completedOccurrence + 1) and
    .activeGoal.status == "ACTIVE" and
    .activeGoal.id != $completedId
  ' <<<"$result" >/dev/null
jq -e --arg completedId "$completed_id" \
  --arg newId "$new_id" '
    .history[-1].id == $completedId and .history[-1].status == "COMPLETED" and
    .activeGoal.id == $newId and .nextOccurrence == 3
  ' "$state_root/clearer-hud.json" >/dev/null
repeat="$($workflow begin clearer-hud --intent improve \
  --change-class defect-presentation \
  --request-summary 'Increase HUD contrast without changing rules or controls.' --json)"
[[ "$(jq -r .activeGoal.id <<<"$repeat")" == "$new_id" ]]

# A completed design decision extends to delivery in the same occurrence and
# resumes at implementation rather than asking for the decision again.
make_game extend-design CLOSED_TEST_STARTED
$workflow begin extend-design --intent improve --goal design-approved \
  --change-class core-mechanic \
  --request-summary 'Approve a focused replacement control mechanic.' --json >/dev/null
classify_for extend-design core-mechanic rules,controls >/dev/null
$workflow progress extend-design --phase DECISION_APPROVED \
  --evidence "$(workflow_decision_evidence_for extend-design)" --json >/dev/null
$workflow transition extend-design --status COMPLETED \
  --outcome design-approved --json >/dev/null
extend_design_id="$(goal_value extend-design .activeGoal.id)"
extend_design_occurrence="$(goal_value extend-design .activeGoal.occurrence)"
result="$($workflow extend extend-design --goal closed-test-delivered \
  --request-summary 'Continue the approved mechanic through closed testing.' --json)"
jq -e --arg id "$extend_design_id" --argjson occurrence "$extend_design_occurrence" '
  .activeGoal.id == $id and .activeGoal.occurrence == $occurrence and
  .activeGoal.change.phase == "DECISION_APPROVED" and
  ([.activeGoal.evidence[] | select(.conclusion == "DECISION_APPROVED")] | length == 1) and
  .nextAction.action == "implement-bounded-revision"' <<<"$result" >/dev/null

# A completed browser outcome likewise keeps its exact decision, implementation,
# preview evidence, goal ID, and occurrence when delivery is requested later.
make_game extend-web CLOSED_TEST_STARTED
$workflow begin extend-web --intent improve --goal web-feedback-ready \
  --change-class core-mechanic \
  --request-summary 'Validate a focused replacement timing mechanic in browser.' --json >/dev/null
classify_for extend-web core-mechanic rules,controls >/dev/null
$workflow progress extend-web --phase DECISION_APPROVED \
  --evidence "$(workflow_decision_evidence_for extend-web)" --json >/dev/null
$workflow progress extend-web --phase IMPLEMENTED --json >/dev/null
$workflow progress extend-web --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for extend-web)" --json >/dev/null
$workflow transition extend-web --status COMPLETED \
  --outcome web-feedback-ready --json >/dev/null
extend_web_id="$(goal_value extend-web .activeGoal.id)"
extend_web_occurrence="$(goal_value extend-web .activeGoal.occurrence)"
extend_web_evidence_count="$(goal_value extend-web '.activeGoal.evidence | length')"
result="$($workflow extend extend-web --goal closed-test-delivered \
  --request-summary 'Continue the browser-proved mechanic through closed testing.' --json)"
jq -e --arg id "$extend_web_id" --argjson occurrence "$extend_web_occurrence" \
  --argjson count "$extend_web_evidence_count" '
  .activeGoal.id == $id and .activeGoal.occurrence == $occurrence and
  .activeGoal.change.phase == "WEB_VALIDATED" and
  (.activeGoal.evidence | length) == $count and
  .nextAction.action == "collect-browser-feedback"' <<<"$result" >/dev/null

# A no-change preview continuation is completed from canonical release and
# preview state; it does not fabricate a change classification or phase receipt.
make_game extend-no-change-web PROTOTYPE_READY
printf '%s\n' bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb \
  >"$repo/games/extend-no-change-web/.preview-product-source-sha"
result="$($workflow begin extend-no-change-web --intent deliver \
  --goal web-feedback-ready \
  --request-summary 'Expose the already verified prototype in browser.' --json)"
jq -e '.activeGoal.change == null' <<<"$result" >/dev/null
assert_route "$result" games-factory-preview publish
printf '%s\n' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
  >"$repo/games/extend-no-change-web/.preview-product-source-sha"
result="$($workflow status extend-no-change-web --json)"
jq -e '.targetReached == true and .activeGoal.change == null' <<<"$result" >/dev/null
$workflow transition extend-no-change-web --status COMPLETED \
  --outcome web-feedback-ready \
  --evidence "$(preview_evidence_for extend-no-change-web)" --json >/dev/null
no_change_id="$(goal_value extend-no-change-web .activeGoal.id)"
result="$($workflow extend extend-no-change-web --goal closed-test-delivered \
  --request-summary 'Continue the unchanged verified prototype to closed testing.' --json)"
jq -e --arg id "$no_change_id" '
  .activeGoal.id == $id and .activeGoal.change == null and
  .nextAction.action == "obtain-android-experience-acceptance"' <<<"$result" >/dev/null

# A later delivery request extends a proved local revision without replaying
# product stages or falsely accepting the older closed release.
make_game deferred-delivery CLOSED_TEST_STARTED
$workflow begin deferred-delivery --intent improve --change-class defect-presentation \
  --request-summary 'Improve one local presentation detail.' --json >/dev/null
classify_for deferred-delivery defect-presentation presentation-assets >/dev/null
$workflow progress deferred-delivery --phase IMPLEMENTED --json >/dev/null
$workflow progress deferred-delivery --phase WEB_VALIDATED \
  --evidence "$(preview_evidence_for deferred-delivery)" --json >/dev/null
$workflow progress deferred-delivery --phase VERIFIED \
  --evidence "$(verification_evidence_for deferred-delivery)" --json >/dev/null
$workflow transition deferred-delivery --status COMPLETED \
  --outcome playable-verified --json >/dev/null
deferred_id="$(goal_value deferred-delivery .activeGoal.id)"
deferred_evidence_count="$(goal_value deferred-delivery '.activeGoal.evidence | length')"
if $workflow begin deferred-delivery --intent deliver \
  --request-summary 'Deliver the proved local revision.' --json >/dev/null 2>&1; then
  echo 'workflow replaced an undelivered proved product goal' >&2
  exit 1
fi
result="$($workflow extend deferred-delivery --goal closed-test-delivered \
  --request-summary 'Deliver the proved local revision.' --json)"
jq -e --arg id "$deferred_id" --argjson count "$deferred_evidence_count" '
  .activeGoal.id == $id and .activeGoal.status == "ACTIVE" and
  .activeGoal.target == "closed-test-delivered" and
  (.activeGoal.evidence | length) == $count and
  (.activeGoal.extensions | length) == 1 and
  .nextAction.action == "open-bounded-successor"' <<<"$result" >/dev/null

echo 'Games Factory workflow tests passed'
