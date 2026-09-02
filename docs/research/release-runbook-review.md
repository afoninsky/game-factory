# Release runbook review

Status: historical audit; superseded for operating decisions by
[`docs/development/release-workflow.md`](../development/release-workflow.md) and
the schema-validated per-release state introduced on 2026-09-01.

Audit date: 2026-08-31
Reviewed source: Obsidian `Work/GamesFactory/05 Game release execution runbook template.md`, version 2; remediation verified in version 3
Repository target: Flutter 3.47.2 + Flame 1.38.2, Android phone/tablet publication

All “current”, “now”, device, readiness, and owner-action statements below are
evidence from the 2026-08-31 audit, not present-tense operating instructions.
They are preserved to explain the original v2→v3 remediation. The subsequent
full game run implemented signing and internal upload, changed the default test
device, exposed additional autonomy/reproducibility defects, and replaced the
linear S/G execution model in the repository workflow.

## Outcome

The runbook is a useful release checklist and appropriately keeps publication,
declarations, package choice, and serious risk acceptance with the owner. It is
not authoritative: its sequence mixes product prototyping with release
qualification and would force durable package/signing work before the game loop
has earned production investment. The optimized repository workflow moves that
work after behavioral validation while preserving the release evidence.

There is no framework or prototype-compute blocker. Kubernetes is now the
default for dependency work, checks, tests, and compilation, while the NAS
retains Git and physical-device ADB. Starting game-specific gameplay waits only
on approval of the original core mechanic. Closed-test candidate qualification
still fails closed until the cluster has a deliberately labeled KVM worker and
the configured scheduler-owned device-plugin resource. Permanent package/name,
Play account details, and signing become prerequisites at production commitment,
not during the debug prototype.

## Policy and technical audit

| Area | Current official position | Template/repository consequence |
| --- | --- | --- |
| Target API | From 31 August 2026, new phone/tablet apps and updates must target Android 16 / API 36. This value changes on Google's annual schedule. [Google Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | S1's gate is correct. The current debug artifact targets API 36, matching `docs/development/toolchain.md`. Inspect the *release AAB* rather than accepting the configured value, and revalidate the policy for every submission. |
| 64-bit | Play apps must support 64-bit; native apps must include a corresponding 64-bit ABI for each shipped 32-bit ABI. [Android 64-bit requirement](https://developer.android.com/google/play/requirements/64-bit) | Keep this as a release-artifact gate. Flutter contains native libraries. The debug APK contains `arm64-v8a` and `x86_64`, but that is not evidence for the future release AAB or third-party SDKs. |
| 16 KB pages | The live Android guidance says apps targeting API 35+ must support 16 KB pages on 64-bit devices and currently names 1 February 2027 as the point after which incompatible updates cannot be released. AGP 8.5.1+ supplies correct zip packaging, NDK r28+ compiles 16 KB-aligned code by default, but prebuilts still require inspection and runtime testing. [Android 16 KB guidance](https://developer.android.com/guide/practices/page-sizes) | Replace “where applicable” with an explicit pass for this Flutter app: it targets API 36 and contains native libraries. AGP 9.1 and NDK r28 make the toolchain capable, not proven. Require `bundletool dump config` to report `PAGE_ALIGNMENT_16K`, ELF and `zipalign -c -P 16` checks, and a smoke test where `adb shell getconf PAGE_SIZE` is `16384`. The current API 30 Kubernetes smoke is not this evidence. Treat the enforcement date as volatile and revalidate it instead of copying it into durable workflow text. |
| New-personal-account testing | Personal developer accounts created after 13 November 2023 need at least 12 testers continuously opted into a closed test for the preceding 14 days, followed by an application for production access. The access decision is external, not automatic when day 14 ends. [Play testing requirement](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) | The template's conditional treatment is right, but “recorded once” is too weak. Record Console evidence at S0 and refresh it before production access. Recruit testers in S0 and start the qualifying closed test as soon as a qualified Play build and required app setup exist; run its elapsed wait in parallel with S6 where dependencies allow. Do not postpone discovery of this minimum two-week path until S7. |
| Account device verification | New personal accounts must use the Play Console mobile app on a non-rooted physical Android 10+ device before making an app available. This is an account-owner interaction. [Play device verification](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en) | Historical finding: make this an explicit `HUMAN` prerequisite when the Dashboard shows it, not merely a recorded status. An emulator, Kubernetes, Windows PC, or Mac does not satisfy it. The then-default HONOR MBH-N49 Android 16 phone was only a candidate; the current device and operating procedure are defined in `config/test-devices.yaml` and `docs/development/test-devices.md`. |
| Package registration | Effective 30 September 2026, all Play packages must be registered to a verified developer. Google attempts to auto-register Play apps, but the Console must be checked and some packages require manual key proof. [Registering Play package names](https://support.google.com/googleplay/android-developer/answer/16984799?hl=en) | S0 correctly asks for package-registration status, but this source belongs in S0 rather than a generic “revalidate in S5/S6” footer. The former prototype demonstrated why a disposable identifier must never be registered or uploaded. A permanent package and signing direction must be chosen first; release tooling must fail while `publishing_eligible: false` or a prototype identifier remains. |
| AAB and signing | A developer signs the uploaded AAB with the **upload key**. Play generates optimized APKs and signs those delivered APKs with the **app-signing key**. Play App Signing is configured by the account owner; the two certificate identities can differ. [Flutter Android release guide](https://docs.flutter.dev/deployment/android), [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en) | “Exact signed AAB is installed from the internal track” is technically misleading. Say: “the exact uploaded AAB is delivered through the internal track; Play-generated APKs are installed and verified.” Record AAB SHA-256/upload certificate plus the Play app-signing certificate reference. The repository now rejects missing release signing and never falls back to the debug key. |
| First production rollout | Percentage staged rollout is unavailable for the first production release; starting it publishes to all eligible users in the selected countries. [Prepare and roll out](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en), [staged rollouts](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en) | The runbook is correct on percentage rollout. Country scope is the main Play-side blast-radius control for version one. Record that country selection is based on the user's Play country, not physical location. |
| Managed publishing | Managed publishing cannot be used when an app is being published for the first time; Google recommends making it available on a closed track first when it will be used for a product launch. It also does not hold every kind of change. [Managed publishing](https://support.google.com/googleplay/android-developer/answer/9859654?hl=en) | The S9 narrative makes managed publishing sound unconditional. The runbook's earlier closed-track release should normally make it available, but S8 must record that it is actually enabled and which pending changes it covers. If the product has never been published to any track, do not promise this control. |
| First-release mitigation | A fully rolled-out release can sometimes be halted in favor of a prior version, but the first release on a track cannot be halted because no prior version exists. Unpublishing stops discovery by new users; it does not remove the installed app from existing users. [Halting a release](https://support.google.com/googleplay/android-developer/answer/16285429?hl=en), [unpublishing](https://support.google.com/googleplay/android-developer/answer/9859350?hl=en) | Rename version-one “rollback” expectations to **stop/mitigation/hotfix** expectations. Require conservative countries, remote-safe defaults, support readiness, and a hotfix path. Do not imply that Play can roll back the first production binary. |
| Device and Play-delivered testing | Pre-launch reports automatically crawl uploaded artifacts when capacity permits, but games may need a supplied game loop or custom test, purchases are not exercised, and Google does not guarantee all defects will be found. [Pre-launch report](https://support.google.com/googleplay/android-developer/answer/9842757?hl=en), [report limitations](https://support.google.com/googleplay/android-developer/answer/9844487?hl=en) | Historical finding: S2/S5 correctly required representative device testing in addition to Play reports. The then-default HONOR MBH-N49 Android 16 scaffold smoke proved an early agent-controlled physical-device path; it is not the current default and its 4 KiB page size did not prove 16 KiB compatibility. Current device identity and retained evidence rules live in the repository workflow. |

## Durable gates versus release-time facts

Keep these as durable gates: immutable package selection before first upload;
monotonic version code; upload/app-signing key separation; signed release AAB;
artifact hash and certificate identity; 64-bit and 16 KB artifact/runtime proof;
Play-delivered smoke; truthful SDK/data/permission inventory; representative
device evidence; explicit owner publication; and no secrets in Git or Obsidian.

Revalidate these against Play Console and the linked official source at the
step where they matter: target API number and deadline; 16 KB enforcement text;
account verification tasks; tester count/duration and production-access path;
package registration status; current declarations; review findings; managed
publishing availability; and rollout controls. The footer's blanket “revalidate
in S5/S6” should instead route sources to S0, S1, S5, S6, and S8/S9.

## Historical tooling and workflow disposition

1. **Done now:** `./tool/gf build <game> android` compiles on Kubernetes and
   checksum-returns the debug artifact; `release-check` and `android-bundle`
   stop at the intentionally unimplemented isolated-signer boundary. They do
   not accept `android/key.properties`, an upload key, or debug-signing fallback.
2. **Partly done now:** Google's `bundletool` 1.18.3 is pinned, and
   `inspect-bundle` emits package/version/SDK/ABI/hash/upload-certificate and
   bundle/ELF 16 KB evidence. Generated-APK ZIP alignment and 16 KB runtime
   proof remain production-commitment work after the permanent identity and
   upload key exist.
3. **Scaffold path done; extend with the real loop:** `./tool/gf device smoke`
   builds in Kubernetes, installs/launches on the default physical phone, and
   verifies semantic/fatal-log evidence. Add the bounded deterministic gameplay
   path and lifecycle assertions when the mechanic exists. The persistent
   runner handles dependency work, analysis, tests, and Android/web/Linux
   compilation; the NAS keeps source, formatting, cheap preflights, and ADB.
4. **Started now, complete in S6:** `release-check` is currently a terminal,
   non-mutating guard until the ADR 0002 isolated signer exists. At production
   commitment, extend it with permanent package/version checks and then into a
   publishing-material dry run when the first listing schema/assets exist. Keep
   the first Console release human-driven; add a least-privilege service account
   only after the workflow is proven and the owner explicitly authorizes
   uploads.
5. **Runbook clarification completed in v3:** the closed-test clock is an
   external wait that can overlap eligible store/compliance work. S6 and S7 may
   proceed concurrently after their actual prerequisites while retaining
   independent Results.
6. **Adopt at production commitment:** add a release-time policy snapshot containing source URL, retrieval date,
   applicable Console status, and conclusion. Do not turn volatile policy dates
   into hard-coded repository truth.

Defer production keystore generation, Play app creation, AdMob/Firebase/Billing
configuration, and upload automation until the permanent package, signing
direction, and release contract are approved.

## Historical owner questions (resolved during the first game run)

1. Is the Play account **personal or organization**, when was it created, and
   which identity/device/testing tasks currently appear on its Dashboard?
2. Does the Play Console accept the available HONOR MBH-N49 Android 16 phone for
   any account-device-verification task, and is it confirmed non-rooted?
3. What permanent public game name and Android package should be reserved?
   Until chosen, Play app creation, package registration, production signing,
   and the signed release AAB remain intentionally gated.

The run resolved these for Route Forge: the account/device path was verified,
the package became `com.polarthread.routeforge`, isolated signing passed, and
version code 1 reached internal testing. Do not reuse these numbered questions
as a current gate; `release doctor`, the active release contract, and
`release-state.json` now report the remaining assistance and external waits.

## Template remediation completed

The owner authorized the Obsidian master update. Version 3 now:

- replaces “exact signed AAB is installed” with Play-generated APK delivery and
  record both upload- and app-signing certificate identities;
- distinguishes version-one stop/mitigation/hotfix thresholds from rollback,
  because the first release on a track has no prior binary to restore;
- makes managed publishing a verified S8 capability rather than an assumed
  version-one control;
- refreshes account/testing applicability before production instead of recording
  it only once, and allow the closed-test elapsed wait to overlap eligible S6
  work;
- distinguishes `BLOCKED` from `WAITING_HUMAN`/`WAITING_EXTERNAL` using the
  owner's compute-blocker terminology.

## 2026-09-01 autonomy addendum

The end-to-end run found issues that the original audit did not catch:

- Signal Loom was production-hardened before its mechanic earned investment;
  the replacement workflow separates cheap grey-box value from integrated
  prototype acceptance.
- Factory signer, secret-store, ADB, Play, tester, and 16-KB prerequisites were
  diagnosed serially during the release; the closed-test doctor now checks them
  before candidate work.
- Six Wireless debugging prompts interrupted one review sequence. The configured
  Pixel is now an always-on agent-managed target, so reconnect and device control
  are technical automation and the owner is asked only for prototype feedback.
- Independent review followed owner visual approval, forcing fixes, rebuilding,
  signing, and reapproval; review now precedes the owner-facing prototype and
  candidate freeze.
- The internal AAB came from a dirty-worktree snapshot whose source tar was not
  retained. It remains valid external evidence but is not reproducible from a
  commit; release snapshots now require clean committed source and retained
  manifests before another binary upload.
- Exact API confirmation strings were treated as repeated product approvals.
  The repository now separates `HUMAN_DECISION`, `HUMAN_ASSIST`,
  `AUTO_WITHIN_CONTRACT`, and `WAIT_EXTERNAL`; a standing contract authorizes
  exact internal/closed actions through `CLOSED_TEST_STARTED`, while production
  and material scope expansion remain fresh decisions.
- Mutable Google/signing helpers could previously be reasoned about separately
  from the candidate that authorized them. Low-level tester, upload, promotion,
  provisioning, adoption, and signing mutations now require the committed
  release contract; Play tester/upload/promotion mutations additionally require
  the exact immutable release plan. Production targets fail closed.
- Readiness tools stopped at the first failure, causing several diagnose/fix/run
  cycles. Capability profiles now aggregate independent checks and distinguish
  technical failure, agent-owned pending work, human assistance, and external
  waits. `advance` reports the whole doctor result and defers external listing
  reconciliation until after the exact candidate reaches internal testing, so
  listing or hosting work cannot serialize independent candidate work.
- The initial game scaffold was entangled with a killed experiment. `game create`
  now renders a self-contained `DESIGN_PENDING`, publishing-ineligible
  Flutter/Flame capsule from a generic template; it cannot accidentally inherit
  product behavior or release authority.
- A KVM probe and bundle alignment were being treated as if they were enough
  16-KB evidence. The first retained evidence key also covered configuration but
  not the orchestrator/jobs that produced the result. The pinned runtime path
  now caches verified public toolchains, runs the exact signed AAB at
  `PAGE_SIZE=16384`, and keys semantic/UI/log evidence by artifact plus the full
  config/orchestrator/workload execution contract.
- Generated-APK metadata and a certificate fingerprint were accepted without
  downloading or installing Play's deliverable, so `INTERNAL_QUALIFIED`
  overclaimed runtime behavior. Release automation now downloads the exact
  plan-bound universal APK, verifies its source AAB and app-signing identity,
  and requires a separate retained launch→play→result→replay PASS before closed
  promotion.
- `CLOSED_TEST_PREPARED` was read as “ready to start” even when activation inputs
  were missing. It now means only that external closed-track/version inputs
  exist; aggregated doctor `ready: true` is the start-readiness proof, and
  migrated legacy state need not satisfy today's internal standard.
- Store files were treated as if their presence meant live Play was reconciled,
  and a testing-track listing risked being modeled as private. The versioned
  contract now manages the main listing shared across tracks, exact image scopes,
  and exact Data Safety CSV through content-bound API sync. Data Safety now has
  a companion canonical declaration model and a pre-authentication truth check
  against the approved contract plus current capability inventory; only a
  successful POST produces a receipt bound to CSV, declaration, contract,
  policy, inventory, and request-body hashes. Missing graphics, screenshots,
  the CSV/declaration pair are `AUTO_PENDING` inputs rather than owner
  questions. Public HTTPS privacy hosting/control remains explicit
  `HUMAN_ASSIST` until a health-checked adapter exists, as do unsupported
  Console controls.
- Candidate verification checked signer infrastructure but skipped binary
  readability and identity for the configured credential. It now includes the
  non-mutating tmpfs `credential-doctor`; an absent signing configuration is
  `AUTO_PENDING`, while an unreadable or mismatched configured credential is a
  technical `FAIL`.
- Paths advertised as immutable were overwritten because snapshot manifests and
  deterministic plans contained a new timestamp on every rerun. Existing
  content is now validated and reused exactly; conflicting content fails closed.
- Release transitions could jump from an invalid state directly to upload,
  candidate planning failed to record `CANDIDATE_QUALIFIED`, and replaying an old
  completed plan could downgrade newer state. The state machine now enforces
  ordered entry, records candidate qualification, resumes its immutable plan,
  and makes completed-plan replay monotonic.
- The canonical `gf check` omitted the release/scaffold/device/runtime shell
  suites. It now runs all offline tooling tests on the NAS before dispatching
  Flutter checks to Kubernetes; `gf tooling-test` remains the focused diagnostic.
- Stable README/runbook prose duplicated volatile Play and candidate status.
  Schema-validated `release-state.json` is now canonical; Markdown records
  durable behavior or historical explanation only.

### Further defects found and resolved while implementing the addendum

| Defect | Why it caused delay or unsafe autonomy | Implemented correction |
| --- | --- | --- |
| A new game could not enter schema-v2 without hand-authoring state. | `decision-record` required existing state, while no command created that state; the documented first autonomous transition was impossible. | Idempotent `release init` now derives a complete inactive contract from the scaffold and portfolio defaults, validates package/namespace/profile/uniqueness, and fails on conflicts. |
| Package selection happened conceptually after device approval, but disposition validation required the reviewed APK to already carry that package. | A GO would have forced an unreviewed package migration or a third owner review. | `game create` proposes the publisher-prefix package, app name, and capability profile while leaving them publishing-ineligible. Design approval makes only the local package eligible; prototype GO activates the exact already-reviewed identity and contract. |
| The core-design receipt was coupled to the current source tree. | Normal implementation after design approval invalidated the approval that authorized that implementation. | The receipt binds the immutable brief, pre-implementation proposal, decision, and commit context. Later source changes do not stale it; a material brief change does. |
| The brief was treated as both approval evidence and a mutable lifecycle dashboard. | Editing a status line changed the approved document hash and silently destroyed its own evidence. | Approved briefs are byte-stable. Machine state and content-addressed decision/review receipts own lifecycle and history. |
| Physical-device smoke left no durable bridge from technical checks to owner feedback. | A later GO/PIVOT/KILL could not prove which APK, Pixel identity, screen, semantic state, or independent review the owner actually saw. | `device review` now accepts the canonical runner artifact/checksum, issues a host qualification only after independent source/package/version/debug-signer verification, privately stages that exact APK, controls the always-on Pixel, and retains a schema-validated content-addressed handoff manifest with sanitized UI, screenshot, and bounded log evidence. The disposition receipt must bind that manifest. |
| Device endpoint trust and mutable artifact paths were implicit. | A rotated Wi-Fi endpoint could select the wrong device, and an APK could change between inspection and installation. | The CLI rediscovers the endpoint, verifies pinned hardware identity before mutation, takes a private non-reflink read-only APK snapshot, rehashes it, and holds a per-device lock through the operation. |
| Signer validation did not fully close time-of-check/time-of-use or failed-workload residue. | A credential or input could drift after preflight, and a previous signer Job/Pod could contaminate a replay. | Signing now uses private immutable snapshots with repeated hashes and post-lock checks, cleans residual workloads and secret material before and after execution, and emits provenance-bound receipts. |
| Release commands accepted partial build provenance in different ways. | Plan, apply, runtime, and device paths could disagree about whether the same binary was trustworthy. | One strict validator now proves the complete source archive → runner receipt → unsigned artifact → isolated signer → signed AAB chain and is reused at every consumer boundary. |
| Test-only path and command overrides resembled production escape hatches. | Environment injection could bypass canonical roots or tools outside an obviously isolated test. | Overrides now require a private sentinel-bearing test root with exact ownership/mode and are rejected in production invocation paths. |
| The root CLI still honored `GF_EXECUTION=local` for heavy commands. | A convenient diagnostic switch contradicted the mandatory-runner policy and could silently move analysis, tests, or compilation onto the NAS. | Local heavy execution is no longer a supported mode. The router rejects the variable and fails closed when Kubernetes is unavailable; host-only diagnostics remain explicit commands. |
| Immutable evidence required a clean commit, but commit ownership was unstated. | An otherwise autonomous agent could stop and ask the owner to stage/commit at every decision, review, and candidate boundary. | The project agreement now makes scoped conventional local evidence/source commits agent-owned. Remote push/merge and destructive history changes remain outside that standing authority. |
| Scaffold title validation was looser than both initialization and Play. | A game could pass creation, earn design approval, and fail only when its generated identity reached a later gate. | Scaffolding, schema-v2 initialization/state validation, and listing validation share the current [30-character Play app-name ceiling](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en), with boundary regression tests. |
| Runtime and device evidence could accidentally describe current metadata instead of historical facts. | A legitimate past handoff or candidate would become invalid after a later manifest change, while a forged current marker might be accepted. | Record-time validation compares current metadata; retained receipts validate their own exact historical artifact, package, version, signer, marker, and execution-contract bindings without consulting mutable game metadata. |
| Content rating was represented as `{status: "complete"}` with no submitted answers or observed IARC result. | The workflow could claim Console readiness without proving what was answered, why it was true, or which regional ratings and certificate Play returned. | Store schema v2 uses raw-SHA-named questionnaire and result documents. Exact answer prompts/responses carry stable IDs and per-answer evidence; the result binds the raw questionnaire and canonical answer hashes, redacted submission/result captures, nonfuture timestamps, and observed-only regional ratings/certificate. Console entry remains one `HUMAN_ASSIST`, not a product reapproval. |
| The always-on Pixel path still conflated transient Wi-Fi state with owner access. | Routine reconnects could still turn into confirmation prompts, while real Android security boundaries were not distinguished. | Endpoint discovery, locking, install, launch, smoke, capture, and review setup are agent-owned. Only actual ADB-trust revocation/new pairing or a secure keyguard credential is bounded `HUMAN_ASSIST`; neither is a product decision. |
| A mutable capability profile and denylist were treated as sufficient authority. | Policy edits or an unknown direct dependency could silently broaden an already-approved release, and support/language identity could drift between manifest and listing. | The contract now freezes `releaseProfileSha256`, `androidProfileSha256`, sorted positive `allowedDirectDependencies`, `supportEmail`, `defaultLanguage`, and `locales`. The default must be one of the locales; config drift or an unrecognized dependency fails closed. |
| Tester assignment fell back from a null version contract to a mutable portfolio value. | A release could attach a group that the exact GO contract never authorized. | `testerGroup: null` is only a bootstrap placeholder and becomes explicit `HUMAN_ASSIST` after GO. Closed-test work requires the exact address in the per-version contract; group creation is assistance until an adapter exists and there is no runtime fallback. |
| Advanced lifecycle labels did not require all facts they claimed. | A hand-edited state could overclaim candidate, runtime, track, generated-APK, Console, group, or observation readiness. | `CANDIDATE_QUALIFIED` and later require a concrete candidate and exact review. `CLOSED_TEST_STARTED` and later additionally require reproducibility/runtime proof, exact non-null group, matching completed tracks/version, verified Play APK and Console evidence, and a non-empty external wait. Historical evidence remains integrity-valid while mutation-time freshness is checked separately. |
| Supersession resumed at `MVP_FROZEN` without proving the successor source review. | Recovery could inherit a stale review while appearing ready to build. | The monotonic patch successor now starts at `PROTOTYPE_ACCEPTED`; the agent commits it, runs/records the candidate review, commits that transition, and then resumes `release advance --until closed-testing` without another owner decision. |
| Listing reconciliation ran before candidate/internal work and privacy hosting was called a missing repository input. | An independent binary lane waited on copy/assets/hosting, and the workflow promised automation for a surface it could not create or control. | Candidate review, signer/KVM readiness, snapshot/build/runtime, and internal upload proceed independently. External listing sync is deferred until the candidate reaches internal, with failures returned in the aggregate doctor. Public HTTPS privacy hosting/control is `HUMAN_ASSIST` until a health-checked adapter exists. |
| Candidate review was serialized behind signer and KVM diagnostics. | Reviewable source waited on unrelated infrastructure, lengthening the critical path. | Candidate source/contract review now runs in parallel with signer/KVM readiness and joins those lanes only before qualification. |
| Create App and content-rating hand-backs lacked narrow canonical helpers. | Agents could fall back to prose “done” claims or ad hoc edits, losing account/contract/questionnaire identity. | `release play-bootstrap-record` validates and content-addresses the Draft Play-app/signing observation; `content-rating validate --require questionnaire|result` validates the exact prepared and observed IARC documents. Both remain non-mutating evidence helpers. |
| Credential-bearing local files could be inspected by generic diagnostics, and inherited secret variables could reach unrelated children. | Even a read-only troubleshooting step or diagnostic subprocess could copy a live credential into logs or a task transcript. | Credential files are now opaque: only scoped redacted Google/signer diagnostics may read them. Helpers unset inherited secrets, retain them only as non-exported state, scrub child/release environments, and inject them only into the exact 1Password call. Any transcript/log exposure stops authenticated work and requires revocation and replacement of the exact credential before reuse. |
| Physical-device smoke depended on one flaky system introspection backend. | On the Android 16 Pixel, UiAutomator returned a successful command with `null root node` for both the healthy game and Android Settings. The gate blamed the app, consumed repeated diagnostic cycles, and could have triggered unnecessary rebuilds. | UiAutomator remains primary. Only its exact empty null-root result activates a bounded debug-only Flutter VM-service fallback: PID-scoped loopback discovery, strict URL/port/token/isolate validation, five-second and 1-MiB limits, an ephemeral removed ADB forward, the same foreground/process/marker/log assertions, and node-only redacted retained evidence. A regression covers fallback activation, marker verification, redaction, and forward cleanup; the live Pixel smoke now passes. |

### 2026-09-02 simplification decision

The first Route Forge delivery proved that the internal-track stage and its
pre-promotion Play-generated-APK qualification added latency and failure surface
without improving the intended closed-test outcome. Optimize for shipping more
qualified games and learning from real testers, not for maximizing release
machinery.

Only these delivery improvements remain in scope:

| Priority | Small change | Completion evidence |
| --- | --- | --- |
| P0 | Replace the internal-first orchestrator with direct `CANDIDATE_QUALIFIED` → Alpha/closed delivery. | One pre-release full check, one signed AAB and runtime smoke, one Play edit containing bundle upload, exact tester-group replacement, and the `completed` closed release; live readback; no internal-track prerequisite. |
| P0 | Add bounded transient handling at the Google HTTP boundary. | Safe reads/validation retry only timeout/429/5xx three times with 1/2/4-second delays; uncertain commits are reconciled from the existing journal and live state, never blindly retried; the primary error survives cleanup failures. |
| P1 | Make the successful handoff immediately usable. | `release advance` reports game/version/code, closed track/status, exact group, tester and Console links, current external next action, and three short tester-feedback prompts. |

Explicitly do not add browser automation, a general transaction framework,
background tester monitoring, scoped proof-cache machinery, multiple release
strategies, or new lifecycle states for this optimization. Keep the existing
exact plan, lock, journal, and content-bound receipt reuse. Internal testing is a
named diagnostic fallback only. Console-only first-app setup remains one bundled
`HUMAN_ASSIST`; tester participation and elapsed time remain `WAIT_EXTERNAL`.
Reconsider an adapter only after repeated deliveries show that the same bounded
assist materially dominates elapsed delivery time.

For an already-published game, the target is zero owner interaction from the
qualified candidate to a ready tester link. A new game still has the two product
decisions—core-design approval and prototype GO/PIVOT/KILL—and may need the one
bundled first-app Console assist. Device control, review, hardening, release
qualification, signing, and contract-authorized closed-track work remain
agent-owned.

At the time of the 2026-09-01 addendum, Route Forge's canonical
`release-state.json` recorded `CLOSED_TEST_PREPARED`, a missing
tester group/first-publication assistance, and the non-reproducible legacy
candidate. The fixed findings above are implemented; that statement is
historical, and current state must be read through `release status`. Intentional remaining
boundaries are initial Play Create App, public HTTPS privacy hosting/control,
and Console-only category/rating/audience, ads, app-access, privacy-policy, and
first-publication controls; creation and exact contract binding of the reusable
Google Group where no authenticated agent path exists; real tester
recruitment, consent, opt-in, feedback, elapsed time, and Play review; and every
production decision. These are `HUMAN_ASSIST`, `WAIT_EXTERNAL`, or new
`HUMAN_DECISION` work as applicable, not hidden automation failures.
