#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-catalogue-test.XXXXXXXX)"
trap 'rm -r -- "$fixture"' EXIT
source_sha="$(printf 'a%.0s' {1..64})"
certificate='CF:40:D4:F9:E1:AB:77:47:7E:C5:F7:DE:11:FC:A8:50:82:4E:9E:51:F0:53:29:5D:7B:C7:E7:44:04:EC:A0:15'

mkdir -p "$fixture/tool" "$fixture/bin" "$fixture/games/test-game/docs/releases/1.2.3"
cp "$repo_root/tool/gf-catalogue" "$fixture/tool/gf-catalogue"
chmod +x "$fixture/tool/gf-catalogue"
printf '.gf/\n*.out\n' >"$fixture/.gitignore"
printf 'name: test_game\nversion: 1.2.3+7\n' >"$fixture/games/test-game/pubspec.yaml"
printf '{"state":"PROTOTYPE_ACCEPTED"}\n' >"$fixture/games/test-game/docs/releases/1.2.3/release-state.json"

cat >"$fixture/tool/gf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state_file="$root/games/test-game/docs/releases/1.2.3/release-state.json"
source="$(printf 'a%.0s' {1..64})"
certificate='CF:40:D4:F9:E1:AB:77:47:7E:C5:F7:DE:11:FC:A8:50:82:4E:9E:51:F0:53:29:5D:7B:C7:E7:44:04:EC:A0:15'
mkdir -p "$root/.gf"
printf '%s\n' "$*" >>"$root/.gf/calls"
case "$*" in
  'workflow assert-release-target test-game 1.2.3+7')
    [[ "${GF_TEST_WRONG_REVISION:-false}" != true ]] || { echo wrong-requested-revision >&2; exit 1; }
    ;;
  'workflow transition test-game --status COMPLETED --outcome catalogue-published --evidence '* )
    sleep "${GF_TEST_WORKFLOW_DELAY:-0}"
    journal="$root/.git/games-factory/workflows/test-game.json"
    spec="${9}"
    jq --arg sha "${spec##*:}" '.activeGoal.status="COMPLETED" |
      .activeGoal.evidence=[{conclusion:"CATALOGUE_PUBLISHED",kind:"catalogue-receipt",sha256:$sha}]' \
      "$journal" >"$journal.tmp"
    mv "$journal.tmp" "$journal"
    ;;
  'release catalogue-status test-game --json'|'release catalogue-status test-game --json --allow-release-state-dirty')
    [[ "${GF_TEST_CONSUMED:-false}" != true ]] ||
      { echo 'error: version code 7 is already consumed; next: allocate a successor' >&2; exit 1; }
    [[ "${GF_TEST_CHANGED_SOURCE:-false}" != true ]] ||
      { echo 'error: current product source differs; next: approve the changed source' >&2; exit 1; }
    state="$(jq -r .state "$state_file")"
    dirty=false
    git -C "$root" diff --quiet -- "$state_file" || dirty=true
    jq -n --arg state "$state" --arg source "$source" --arg cert "$certificate"       --argjson dirty "$dirty"       '{ok:true,state:$state,versionName:"1.2.3",versionCode:7,
        stateFile:"unused",sourceSha256:(if $state=="CANDIDATE_QUALIFIED" then $source else null end),
        package:"com.example.test",uploadCertificateSha256:$cert,
        releaseStateDirty:$dirty,playAccessed:false}'
    ;;
  'release freeze-approved-source test-game')
    jq '.state="MVP_FROZEN"' "$state_file" >"$state_file.tmp"; mv "$state_file.tmp" "$state_file"
    ;;
  'release snapshot test-game')
    printf '{"buildSourceSha256":"%s"}\n' "$source"
    ;;
  'release validate-build-receipt test-game --receipt '*)
    [[ -f "$root/.gf/artifacts/test-game/$source/android-bundle/app-release.aab.receipt.json" ]]
    ;;
  'runner status')
    [[ "${GF_TEST_RUNNER_FAIL:-false}" != true ]] || { echo runner-unavailable >&2; exit 1; }
    ;;
  'signer doctor') ;;
  'signer credential-doctor test-game')
    [[ "${GF_TEST_SIGNING_FAIL:-false}" != true ]] || { echo signing-credential-invalid >&2; exit 1; }
    ;;
  'runtime-smoke-16k preflight') ;;
  'build test-game android'|'build test-game web'|'build test-game android-bundle')
    platform="${3}"; printf '%s\n' "$platform" >>"$root/.gf/build-calls"
    dir="$root/.gf/artifacts/test-game/$source"; mkdir -p "$dir/android" "$dir/web" "$dir/android-bundle"
    case "$platform" in
      android)
        artifact="$dir/android/app-debug.apk"; printf apk >"$artifact"
        sha="$(sha256sum "$artifact"|awk '{print $1}')"
        printf '%s  %s\n' "$sha" "${artifact#"$root"/}" >"$artifact.sha256"
        jq -n --arg source "$source" --arg sha "$sha"           '{schemaVersion:1,kind:"games-factory-debug-apk-host-qualification",
            game:"test-game",sourceSha256:$source,versionName:"1.2.3",
            versionCode:7,artifactSha256:$sha}' >"$artifact.receipt.json"
        ;;
      web)
        artifact="$dir/web/web-release.tar.gz"; printf web >"$artifact"
        sha="$(sha256sum "$artifact"|awk '{print $1}')"
        printf '%s  %s\n' "$sha" "${artifact#"$root"/}" >"$artifact.sha256"
        ;;
      android-bundle)
        artifact="$dir/android-bundle/app-release.aab"; printf aab >"$artifact"
        sha="$(sha256sum "$artifact"|awk '{print $1}')"
        printf '%s  %s\n' "$sha" "${artifact#"$root"/}" >"$artifact.sha256"
        printf '{}\n' >"$artifact.receipt.json"
        printf '%s\n' signed >>"$root/.gf/sign-calls"
        ;;
    esac
    ;;
  'runtime-smoke-16k run test-game --artifact '*)
    if [[ -f "$root/.gf/runtime-pass" ]]; then echo '16 KB runtime evidence: reused verified PASS'
    else
      : >"$root/.gf/runtime-pass"
      aab_sha="$(sha256sum "$root/.gf/artifacts/test-game/$source/android-bundle/app-release.aab" | awk '{print $1}')"
      mkdir -p "$root/.gf/evidence/test-game/runtime-16k/$aab_sha/fixture"
      printf '{}\n' >"$root/.gf/evidence/test-game/runtime-16k/$aab_sha/fixture/receipt.json"
      printf '%s\n' runtime >>"$root/.gf/runtime-calls"
      echo PASS
    fi
    ;;
  'release plan test-game --track closed --artifact '*)
    if [[ "${GF_TEST_PLAN_NOT_QUALIFIED:-false}" != true ]]; then
      jq '.state="CANDIDATE_QUALIFIED"' "$state_file" >"$state_file.tmp"; mv "$state_file.tmp" "$state_file"
    fi
    # Match the real producer: lifecycle state is persisted, not in its response.
    jq -n --arg file "$state_file" '{schemaVersion:1,game:"test-game",
      versionCode:7,requestedTrack:"closed",releaseStatus:"completed",releaseState:$file}'
    ;;
  *) echo "unexpected gf call: $*" >&2; exit 2 ;;
esac
EOF
chmod +x "$fixture/tool/gf"

cat >"$fixture/bin/game-catalogue" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
root="$GF_CATALOGUE_TEST_ROOT"; source="$(printf 'a%.0s' {1..64})"
printf '%s\n' "$*" >>"$root/.gf/catalogue-calls"
dir="$root/.gf/artifacts/test-game/$source"
case "$*" in
  'doctor --json')
    [[ "${GF_TEST_CATALOGUE_DOCTOR_FAIL:-false}" != true ]] || exit 1
    printf '{"ok":true,"tokenConfigured":true,"health":{"status":"ok"}}\n'
    ;;
  publish*'--dry-run --json')
    printf '{"ok":true,"dryRun":true,"release":{"sourceSha256":"%s"}}\n' "$source"
    ;;
  publish*'--json')
    [[ "${GF_TEST_CATALOGUE_FAIL:-false}" != true ]] || exit 1
    : >"$root/.gf/catalogue-present"
    [[ "${GF_TEST_RESPONSE_LOST:-false}" != true ]] || exit 1
    printf '{"ok":true,"sourceSha256":"%s"}\n' "$source"
    ;;
  "show test-game $source --json")
    [[ -f "$root/.gf/catalogue-present" ]] || exit 1
    aab="$(sha256sum "$dir/android-bundle/app-release.aab"|awk '{print $1}')"
    apk="$(sha256sum "$dir/android/app-debug.apk"|awk '{print $1}')"
    web="$(sha256sum "$dir/web/web-release.tar.gz"|awk '{print $1}')"
    cert='CF:40:D4:F9:E1:AB:77:47:7E:C5:F7:DE:11:FC:A8:50:82:4E:9E:51:F0:53:29:5D:7B:C7:E7:44:04:EC:A0:15'
    jq -n --arg source "$source" --arg aab "$aab" --arg apk "$apk" --arg web "$web" --arg cert "$cert" \
      --argjson eligible "$([[ "${GF_TEST_READBACK_BAD:-false}" == true ]] && echo false || echo true)" \
      --argjson published "$([[ "${GF_TEST_ALREADY_PUBLISHED:-false}" == true ]] && echo true || echo false)" \
      '{ok:true,release:{sourceSha256:$source,version:"1.2.3",versionCode:7,
        playEligible:true,
        playPublication:(if $published then {status:"succeeded",sourceSha256:$source,
          artifactSha256:$aab,packageName:"com.example.test",versionName:"1.2.3",
          versionCode:7,track:"alpha",releaseStatus:"completed"} else null end),
        playPublicationAction:{enabled:($eligible and ($published|not)),
          label:(if $published then "Published to Google Play" else "Publish to Google Play" end),reason:null},
        playArtifact:{sha256:$aab,packageName:"com.example.test",versionName:"1.2.3",
          versionCode:7,uploadCertificateSha256:$cert},
        apk:{sha256:$apk},web:{sha256:$web}}} |
        if env.GF_TEST_REMOTE_VERSION_DRIFT=="true" then
          .release.playArtifact.versionName="9.9.9" else . end'
    ;;
  *) echo "unexpected catalogue call: $*" >&2; exit 2 ;;
esac
EOF
chmod +x "$fixture/bin/game-catalogue"

git -C "$fixture" init -q
git -C "$fixture" config user.email test@example.invalid
git -C "$fixture" config user.name 'Catalogue Test'
git -C "$fixture" add .
git -C "$fixture" commit -qm base
base="$(git -C "$fixture" rev-parse HEAD)"

reset_case() {
  git -C "$fixture" reset -q --hard "$base"
  rm -rf -- "$fixture/.gf"
  mkdir -p "$fixture/.gf"
}

run_release() {
  PATH="$fixture/bin:$PATH" GF_CATALOGUE_TEST_ROOT="$fixture"     "$fixture/tool/gf-catalogue" publish-candidate test-game --json
}

# Clean cold path: each expensive phase exactly once and all three builds overlap
# logically through one orchestration call.
reset_case
cold="$(run_release)"
jq -e '.ok and .catalogue.playEligible and .catalogue.publishToGooglePlayEnabled and
  (.catalogue.alreadyPublished|not) and
  .catalogue.playAccessed==false and (.phaseTimings|length>=10) and
  (.elapsedMs|type=="number") and .version=="1.2.3" and .versionCode==7 and
  (.sourceSha256|test("^[0-9a-f]{64}$")) and
  (.signingIdentity.uploadCertificateSha256|length)>0 and
  (.artifacts.aab.sha256|test("^[0-9a-f]{64}$")) and
  (.artifacts.apk.sha256|test("^[0-9a-f]{64}$")) and
  (.artifacts.web.sha256|test("^[0-9a-f]{64}$")) and
  (.sourceSha256 as $source | .releaseDirectory|endswith($source))' <<<"$cold" >/dev/null
[[ "$(sort "$fixture/.gf/build-calls"|uniq|wc -l)" -eq 3 ]]
[[ "$(wc -l <"$fixture/.gf/sign-calls")" -eq 1 ]]
[[ "$(wc -l <"$fixture/.gf/runtime-calls")" -eq 1 ]]
! grep -Eq '(^| )(verify|check|device|browser|google play)( |$)' "$fixture/.gf/calls"
! grep -Eq 'play-publication|google' "$fixture/.gf/catalogue-calls"

# Warm path: no review, tests, signing, builds, runtime, or infrastructure probes.
receipt_sha="$(sha256sum "$fixture/.gf/catalogue/test-game/$source_sha/publication.json")"
: >"$fixture/.gf/calls"; : >"$fixture/.gf/catalogue-calls"
warm_start="$(date +%s)"
warm="$(run_release)"
warm_elapsed=$(( $(date +%s)-warm_start ))
((warm_elapsed < 120))
jq -e '(.reusedPhases|index("signed-aab"))!=null and
  (.reusedPhases|index("debug-apk"))!=null and (.reusedPhases|index("web"))!=null and
  (.reusedPhases|index("runtime-16k"))!=null' <<<"$warm" >/dev/null
! grep -Eq '^(build|runner|signer|runtime-smoke-16k)' "$fixture/.gf/calls"
! grep -Eq '^(publish|doctor)' "$fixture/.gf/catalogue-calls"
[[ "$(sha256sum "$fixture/.gf/catalogue/test-game/$source_sha/publication.json")" == "$receipt_sha" ]]
[[ "$(wc -l <"$fixture/.gf/catalogue-calls")" -eq 1 ]]
jq -e '.ok and .sourceSha256=="'"$source_sha"'"' \
  "$fixture/.gf/catalogue/test-game/$source_sha/publication.json" >/dev/null

# Publication completes an active catalogue goal and repairs lost completion
# evidence on the same goal, without reuploading or repeating intact completion.
mkdir -p "$fixture/.git/games-factory/workflows"
goal_file="$fixture/.git/games-factory/workflows/test-game.json"
printf '{"activeGoal":{"target":"catalogue-published","status":"ACTIVE","evidence":[]}}\n' >"$goal_file"
  : >"$fixture/.gf/calls"
completed="$(GF_TEST_WORKFLOW_DELAY=0.3 run_release)"
jq -e '(.phaseTimings[] | select(.name=="workflow-completion") | .durationMs) >= 300 and
  (.elapsedMs >= ([.phaseTimings[].durationMs] | add))' <<<"$completed" >/dev/null
grep -q '^workflow transition ' "$fixture/.gf/calls"
: >"$fixture/.gf/calls"
run_release >/dev/null
! grep -q '^workflow transition ' "$fixture/.gf/calls"
rm "$fixture/.gf/catalogue/test-game/$source_sha/publication.json"
: >"$fixture/.gf/calls"; : >"$fixture/.gf/catalogue-calls"
run_release >/dev/null
grep -q '^workflow transition ' "$fixture/.gf/calls"
! grep -q '^publish ' "$fixture/.gf/catalogue-calls"
rm "$goal_file"

# A lost upload response resumes by remote identity, even without a completed journal.
reset_case
if GF_TEST_RESPONSE_LOST=true run_release >"$fixture/response-lost.out" 2>&1; then exit 1; fi
: >"$fixture/.gf/catalogue-calls"
run_release >/dev/null
! grep -Eq '^publish' "$fixture/.gf/catalogue-calls"

# A partial cold resume builds only the missing format. Existing AAB signing
# and runtime proof are reused without probing signer/KVM infrastructure.
jq '.state="MVP_FROZEN"' "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" >"$fixture/state"
mv "$fixture/state" "$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
git -C "$fixture" add games/test-game/docs/releases/1.2.3/release-state.json
git -C "$fixture" commit -qm 'test: resume before qualification commit'
rm -f -- "$fixture/.gf/artifacts/test-game/$source_sha/web/web-release.tar.gz" \
  "$fixture/.gf/artifacts/test-game/$source_sha/web/web-release.tar.gz.sha256"
: >"$fixture/.gf/calls"; : >"$fixture/.gf/build-calls"
partial="$(run_release)"
[[ "$(<"$fixture/.gf/build-calls")" == web ]]
! grep -Eq '^(signer|runtime-smoke-16k preflight)' "$fixture/.gf/calls"
jq -e '(.executedPhases|index("web"))!=null and
  (.reusedPhases|index("signed-aab"))!=null and
  (.reusedPhases|index("runtime-16k"))!=null' <<<"$partial" >/dev/null

# Catalogue interruption resumes from qualified artifacts without rebuilding.
reset_case
if GF_TEST_CATALOGUE_FAIL=true run_release >"$fixture/fail.out" 2>&1; then exit 1; fi
grep -Fq 'next: restore catalogue access' "$fixture/fail.out"
before="$(wc -l <"$fixture/.gf/build-calls")"
run_release >/dev/null
[[ "$(wc -l <"$fixture/.gf/build-calls")" -eq "$before" ]]

# Changed source and consumed version fail before any build.
for mode in CHANGED_SOURCE CONSUMED; do
  reset_case
  variable="GF_TEST_$mode"
  if env "$variable=true" PATH="$fixture/bin:$PATH" GF_CATALOGUE_TEST_ROOT="$fixture"     "$fixture/tool/gf-catalogue" publish-candidate test-game --json >"$fixture/$mode.out" 2>&1; then exit 1; fi
  [[ ! -f "$fixture/.gf/build-calls" ]]
  grep -Fq 'next:' "$fixture/$mode.out"
done

# A wrong requested revision stops before catalogue reads, writes or builds.
reset_case
if GF_TEST_WRONG_REVISION=true run_release >"$fixture/wrong-revision.out" 2>&1; then exit 1; fi
grep -Fq 'wrong-requested-revision' "$fixture/wrong-revision.out"
[[ ! -e "$fixture/.gf/catalogue-calls" && ! -e "$fixture/.gf/build-calls" ]]

# Stale exact-source evidence is rejected, not overwritten.
reset_case
jq '.state="MVP_FROZEN"' "$fixture/games/test-game/docs/releases/1.2.3/release-state.json" >"$fixture/state"
mv "$fixture/state" "$fixture/games/test-game/docs/releases/1.2.3/release-state.json"
git -C "$fixture" add . && git -C "$fixture" commit -qm frozen
mkdir -p "$fixture/.gf/artifacts/test-game/$source_sha/web"
printf stale >"$fixture/.gf/artifacts/test-game/$source_sha/web/web-release.tar.gz"
printf bad >"$fixture/.gf/artifacts/test-game/$source_sha/web/web-release.tar.gz.sha256"
if run_release >"$fixture/stale.out" 2>&1; then exit 1; fi
grep -Fq 'stale web evidence' "$fixture/stale.out"

# Signing and runner failures stop before builds.
for mode in SIGNING_FAIL RUNNER_FAIL; do
  reset_case
  variable="GF_TEST_$mode"
  if env "$variable=true" PATH="$fixture/bin:$PATH" GF_CATALOGUE_TEST_ROOT="$fixture"     "$fixture/tool/gf-catalogue" publish-candidate test-game --json >"$fixture/$mode.out" 2>&1; then exit 1; fi
  [[ ! -f "$fixture/.gf/build-calls" ]]
  grep -Fq 'next: repair the named blocker' "$fixture/$mode.out"
done

# Local revision validation precedes catalogue authentication.
reset_case
if GF_TEST_CATALOGUE_DOCTOR_FAIL=true run_release >"$fixture/catalogue-doctor.out" 2>&1; then exit 1; fi
! grep -Eq '^(build|runner|signer|runtime-smoke-16k)' "$fixture/.gf/calls"
grep -Fq 'next: restore the approved catalogue credential binding' "$fixture/catalogue-doctor.out"

# Catalogue readback must prove both eligibility and an enabled publication
# action; a successful upload with an ineligible readback is not completion.
reset_case
if GF_TEST_READBACK_BAD=true run_release >"$fixture/readback.out" 2>&1; then exit 1; fi
grep -Fq 'readback lacks the exact Play-eligible build or enabled action' "$fixture/readback.out"
grep -Fq 'next: inspect catalogue state' "$fixture/readback.out"

# A previously completed journal never masks drift in remote artifact identity.
reset_case
run_release >/dev/null
if GF_TEST_REMOTE_VERSION_DRIFT=true run_release >"$fixture/remote-drift.out" 2>&1; then exit 1; fi
grep -Fq 'readback lacks the exact Play-eligible build' "$fixture/remote-drift.out"

# The credential file stays opaque: direnv loads the primary repository even
# when invoking a linked worktree, and already configured callers do not reexec.
reset_case
printf '.envrc\nlinked/\nbin/direnv\n' >>"$fixture/.git/info/exclude"
printf '# opaque test environment\n' >"$fixture/.envrc"
cat >"$fixture/bin/direnv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == exec && "$2" == "$GF_CATALOGUE_TEST_ROOT" ]]
printf 'loaded-primary\n' >>"$GF_CATALOGUE_TEST_ROOT/.gf/environment-calls"
shift 2
export CATALOGUE_URL=https://catalogue.invalid CATALOGUE_TOKEN=fixture-only
exec "$@"
EOF
chmod +x "$fixture/bin/direnv"
if env -u CATALOGUE_URL -u CATALOGUE_TOKEN PATH="$fixture/bin:$PATH" \
  GF_CATALOGUE_TEST_ROOT="$fixture" GF_TEST_WRONG_REVISION=true \
  "$fixture/tool/gf-catalogue" publish-candidate test-game --json \
  >"$fixture/environment-blocked.out" 2>&1; then exit 1; fi
[[ ! -e "$fixture/.gf/environment-calls" ]]
git -C "$fixture" worktree add --quiet --detach "$fixture/linked" HEAD
cp "$repo_root/tool/gf-catalogue" "$fixture/linked/tool/gf-catalogue"
if env -u CATALOGUE_URL -u CATALOGUE_TOKEN PATH="$fixture/bin:$PATH" \
  GF_CATALOGUE_TEST_ROOT="$fixture" GF_TEST_CATALOGUE_DOCTOR_FAIL=true \
  "$fixture/linked/tool/gf-catalogue" publish-candidate test-game --json \
  >"$fixture/environment.out" 2>&1; then exit 1; fi
[[ "$(<"$fixture/.gf/environment-calls")" == loaded-primary ]]
! grep -Fq fixture-only "$fixture/environment.out"
rm "$fixture/.envrc"

# A matching completed Play publication is a stronger terminal readback than
# an enabled action and must make retries idempotently succeed.
reset_case
published="$(GF_TEST_ALREADY_PUBLISHED=true run_release)"
jq -e '.ok and .catalogue.playEligible and
  (.catalogue.publishToGooglePlayEnabled|not) and .catalogue.alreadyPublished' \
  <<<"$published" >/dev/null

# Preview/device lock files are intentionally outside this command's lock set.
# A live same-game catalogue lock is bounded; once its owner exits, the
# abandoned lock file cannot delay a retry.
run_release >/dev/null
: >"$fixture/.gf/preview.lock"; : >"$fixture/.gf/device.lock"
lock_path="$fixture/.git/games-factory/catalogue/test-game.lock"
mkdir -p "$(dirname "$lock_path")"
exec 9>"$lock_path"
flock 9
if GF_CATALOGUE_LOCK_TIMEOUT_SECONDS=1 run_release 9>&- >"$fixture/lock.out" 2>&1; then
  exit 1
fi
grep -Fq 'another release for test-game owns the bounded lock' "$fixture/lock.out"
flock -u 9
exec 9>&-
run_release >/dev/null

other_lock="$fixture/.git/games-factory/catalogue/other-game.lock"
exec 9>"$other_lock"
flock 9
GF_CATALOGUE_LOCK_TIMEOUT_SECONDS=1 run_release 9>&- >/dev/null
if flock -n "$other_lock" true; then
  echo 'other-game lock was not retained during publication' >&2
  exit 1
fi
flock -u 9
exec 9>&-

# The retained journal uses the published schema location and records a
# completed, source-bound run with typed phase outcomes and nonnegative timing.
journal="$fixture/.gf/releases/test-game/7/catalogue-release.json"
jq -e '
  .["$schema"]=="../../../../schemas/catalogue-release-run.schema.json" and
  .schemaVersion==1 and .status=="completed" and .blocker==null and
  (.sourceSha256|test("^[0-9a-f]{64}$")) and .elapsedMs>=0 and
  all(.phases[];
    (.name|test("^[a-z0-9-]+$")) and
    (.outcome=="reused" or .outcome=="executed") and
    .durationMs>=0 and (.detail|length)>0)
' "$journal" >/dev/null

# A successful plan command without its canonical transition cannot publish.
reset_case
if GF_TEST_PLAN_NOT_QUALIFIED=true run_release >"$fixture/unqualified.out" 2>&1; then exit 1; fi
grep -Fq 'candidate plan did not qualify the exact release' "$fixture/unqualified.out"
! grep -q '^publish ' "$fixture/.gf/catalogue-calls"

printf 'gf catalogue streamlined release tests passed (cold=%sms, warm=%sms)\n' \
  "$(jq -r .elapsedMs <<<"$cold")" "$(jq -r .elapsedMs <<<"$warm")"
