# Game delivery and release workflow

The Obsidian note
`Work/GamesFactory/05 Game release execution runbook template.md` is portfolio
guidance and an outcome checklist. It is read-only unless the owner explicitly
authorizes an update. Repository code, commands, game-specific decisions, and
the machine-readable release state here are authoritative for execution. A
per-release Markdown log may explain deviations, but it must not duplicate or
override machine state.

## Authority model

Use these labels rather than the overloaded words “approval”, “blocked”, or
“manual”:

| Label | Meaning | Typical examples |
| --- | --- | --- |
| `HUMAN_DECISION` | A person chooses product direction or accepts a material, difficult-to-reverse boundary. | Approve the mechanic and prototype contract; GO/PIVOT/KILL after device feedback; approve a different package, audience, monetization/data scope, or public production release. |
| `HUMAN_ASSIST` | A person supplies temporary access without making a new product choice. | Complete MFA/account verification, restore ADB trust or a secure device unlock after an exceptional OS security event, establish the approved HTTPS privacy surface while no hosting adapter exists, or operate a Console-only control using already-approved values when no authenticated agent path exists. The configured Pixel's normal always-on path is agent-managed and is not an assistance gate. |
| `AUTO_WITHIN_CONTRACT` | The release contract already authorizes the agent to execute and verify the action. | Hardening, review, signing, internal/closed Play changes, tester-group assignment, API-supported listing/details/assets and Data Safety submission, declaration drafts, evidence capture, and monitoring. |
| `WAIT_EXTERNAL` | Time or an outcome is controlled by an external party. | Tester opt-in and feedback, a required elapsed testing period, Play review, or a production-access decision. |

A CLI `--confirm` value is a machine safety assertion: it binds an operation to
an exact package, version, candidate hash, track, status, tester group, and
release contract. It is not another human approval. Validate-only is mandatory
for planning and diagnostics. A mutating command must validate the exact
temporary Play edit immediately before committing that same edit; do not upload
the same AAB/assets into a second discarded edit merely to repeat validation.

Local conventional commits that preserve an approved decision, structured
review, release-state transition, or immutable candidate are routine agent work.
They are not a human confirmation gate. This authority does not include a
remote push/merge, history rewrite, or destructive Git operation.

## Release contract

The fixed interaction contract is two product decisions and one terminal
delivery notification:

1. approve the game design and its prototype contract before game-specific
   implementation;
2. test the independently reviewed prototype on the configured device and give
   GO, PIVOT, or KILL. The APK already uses the inactive proposed publisher
   identity. A GO approves that exact name/package, audience, free/paid posture,
   capability profile, and autonomous path through `CLOSED_TEST_STARTED`.

3. the agent reports that the exact version is delivered to the contract-bound
   closed track and is active or waiting for Play review. This is a handoff, not
   a request for another approval.

`HUMAN_ASSIST` may interrupt this path only when an authentication/security
challenge or an unsupported Console form is actually blocking the next
mutation. Bundle all currently known Console-only fields into one packet and
ask at the point of use; never turn already-approved values into a sequence of
confirmation questions.

Reversible choices inside the contract—balance tuning, copy, asset selection,
layout polish, recovery, and testing-track details—are agent-owned best-effort
work. Record them and revise from evidence; do not pause merely because they can
be improved later.

The second decision activates a tracked `automationContract` in the per-version
`games/<slug>/docs/releases/<version>/release-state.json`. Portfolio defaults
live in `config/release-automation.json`; the schema rejects an implicit or
over-broad contract. At minimum the contract records:

- the package and `authorizedThrough` boundary, while the containing release
  state binds the game and version;
- allowed tracks, one exact per-version tester group, and allowed actions;
- the approved capability profile plus `productProfile.appName`,
  `supportEmail`, `commercialModel`, `audiencePolicy`, `targetAgeGroups`,
  `marketPolicy`, `defaultLanguage`, and `locales`, plus exact Play
  category/tags, child-directed, ads, and app-access posture used by listings
  and declarations;
- `capabilityPolicy.releaseProfileSha256`,
  `capabilityPolicy.androidProfileSha256`, and the positive
  `allowedDirectDependencies` ceiling for that profile; and
- prohibited actions. The containing state separately records
  `currentHumanDecision`, `humanAssist`, and `externalWait`.

`testerGroup: null` is only a bootstrap placeholder. It never means
“use whatever group is currently in portfolio configuration.” Before the
contract can authorize tester assignment, the exact Google Group address must
be committed into that version's contract. Creating the group is
`HUMAN_ASSIST` while no authenticated creation adapter exists; if null remains
after GO, that assistance blocks tester mutation. Choosing a different group is
a contract change. There is no runtime fallback.

The product identity, language surface, contact address, capability profile,
both selected-profile hashes, and positive dependency allowlist are frozen by
the contract. Policy/configuration drift or a new direct dependency fails
closed instead of silently broadening the already-approved game.

Pre-GO `DESIGN_PENDING`, `DESIGN_APPROVED`, and `PROTOTYPE_READY` states retain
an inactive contract so status and defaults remain machine-readable without
authorizing a Play app, signing key, declaration, or other durable external
mutation. `PROTOTYPE_ACCEPTED` is the earliest state that may activate it;
`STOPPED` revokes it again.

`game create` derives a proposed package from the configured publisher prefix
and writes the proposed app name/capability profile while leaving the game
publishing-ineligible. `release init` turns those proposals and the explicit
portfolio defaults into a complete inactive schema-v2 state. The core-design
decision recorder may then make that exact package locally eligible after an
APPROVE while the contract remains inactive. Building the integrated prototype
under the proposed package avoids a post-review package migration: GO either
activates the exact reviewed identity/profile or PIVOT/KILL leaves external
authority inactive.

The default closed-testing contract has eight mandatory prohibitions: production
publication; paid-service enablement; free/paid changes; package replacement;
audience or market expansion; new SDK, data, or permission scope; invented
declaration facts; and recruiting or impersonating testers. Any material scope
change reopens `HUMAN_DECISION`; prohibited or externally controlled facts are
never inferred from a broad goal. First-time Play Console controls can be
`HUMAN_ASSIST` only after their durable choices are already bound in the
contract.

With the current `consoleAutomation: human_assist` configuration, a new game
has two distinct Play-app lifecycle assists after prototype GO. First, the
owner operates
the Console **Create app** flow using the already-approved identity; the agent
records its Draft app ID and Play App Signing certificate before provisioning
the upload key. Later, after the exact candidate has been uploaded as Draft,
the owner operates the first Draft-to-Published control with the prepared
declarations. These are not extra product decisions, but they cannot be
collapsed into one late session because the signer and candidate path needs the
created app identity first.

## Implemented boundary

The Flutter/Flame toolchain, Kubernetes execution path, isolated Android signer,
Google/1Password host interface, Play testing-track publishing, generated-APK
download and runtime qualification, API-supported listing/assets/Data Safety and
tester synchronization, and immutable
release-plan interface are implemented. Per-version `release-state.json`,
queried through `release status`, is the only source for a game's current
candidate, last-verified Play tracks, assistance, external waits, and next
action. Mutating commands revalidate the external facts they consume.

Debug prototypes need no Google authentication, registered Play app, signing
key, or active external authority. They do use the proposed publisher-prefix
identity so an accepted build does not need a package migration. Factory
readiness must nevertheless be checked before a game is promised an autonomous
closed-test path.

## Target flow

Use named outcomes instead of translating between unrelated S/G numbers:

| Outcome | Exit evidence and owner interaction |
| --- | --- |
| `DESIGN_PENDING` | Factory readiness and inactive release-state initialization may run, but game-specific implementation and external release work are not authorized. |
| `DESIGN_APPROVED` | `HUMAN_DECISION`: mechanic, player promise, prototype scope, non-goals, and behavioral success/kill criteria. The proposed package/profile remain inactive until prototype GO. |
| `PROTOTYPE_READY` | Cheap deterministic grey-box proves the rules, meaningful decisions, challenge, failure/retry, and completion path. Do not add persistence, store assets, broad settings, or production integrations merely to reach this outcome. |
| `PROTOTYPE_ACCEPTED` | Integrated Android prototype passes independent contract/accessibility/lifecycle/fallback review, then one bounded physical-device review of the exact proposed-identity APK ends in `HUMAN_DECISION` GO/PIVOT/KILL. GO approves and activates that exact release contract. |
| `MVP_FROZEN` | Approved loop is hardened; product, capability, asset, save/lifecycle, layout, and fallback inventories agree; independent review passes before freeze. |
| `CANDIDATE_QUALIFIED` | Clean committed source is retained immutably; the exact AAB is built and signed once; its build receipt proves the deterministic source hash and upload certificate; package/version/hash/ABI/16-KB evidence are bound in a release plan with no drift. |
| `INTERNAL_DRAFT_PREPARED` | New Play app only: the exact candidate is retained on the internal track as a Draft. The earlier Create App assist and bootstrap receipt already established identity/signing; a later `HUMAN_ASSIST` may be required for approved Console-only setup and the first Draft-to-Published transition. A rerun reconciles live Play state and resumes. |
| `INTERNAL_QUALIFIED` | Exact candidate is on internal testing and the version's app-signing certificate and generated metadata match. The Play-generated APK passes retained launch→play→result→replay runtime evidence; when Play reports automatic protection and its protected universal APK is therefore not sideload-runnable, the exact source AAB's retained full-scenario runtime PASS is used together with static verification of the Play-generated APK and signing identity. |
| `CLOSED_TEST_PREPARED` | External closed-track/version inputs exist, but activation prerequisites may still be `AUTO_PENDING` or `HUMAN_ASSIST`; only `release doctor` with `ready: true` means ready to start. Migrated legacy evidence may have this state without satisfying today's `INTERNAL_QUALIFIED` standard. |
| `CLOSED_TEST_STARTED` | The exact contract-bound Google Group is attached, the qualified version is submitted to the closed track, and the opt-in path is ready or awaiting Play review. Report the exact version/status and stop the initial runbook here. |
| `STOPPED` | The owner killed the product or an explicit policy decision ended this release; preserved evidence explains why. |

The schema may retain `CLOSED_TEST_OBSERVING` and `CLOSED_TEST_COMPLETE` for
legacy evidence or a separately requested tester-operations task. They are not
steps in the delivery runbook. Recruiting testers, collecting participation,
waiting out eligibility periods, applying for production access, and production
publication all begin outside this runbook.

A material gameplay change after `PROTOTYPE_ACCEPTED` reopens the earliest
affected product outcome. After `MVP_FROZEN`, any changed source, binary,
capability, declaration, or external configuration invalidates only the evidence
and downstream outcomes that depend on it. A listing-text correction does not
invalidate an unchanged binary, while a package, SDK/data/permission, or runtime
change does.

State labels are conclusions, not shortcuts. `CANDIDATE_QUALIFIED` and every
later state require a concrete candidate plus its exact independent review.
`CLOSED_TEST_STARTED` and later additionally require a reproducible candidate,
retained runtime proof, the exact non-null contract tester group, matching
completed internal and closed tracks for the same version, verified
Play-generated APK and Console-readiness evidence, and a non-empty external
wait. Historical Console observations remain integrity-checked after they age;
freshness is rechecked only when a new mutation consumes them.

## Execution budget and proof reuse

The normal post-GO path should complete in hours of compute plus genuine
external review time, not days of agent/user ping-pong. Use these rules:

- run targeted tests while code is changing, then one canonical full
  `./tool/gf check <game>` for the exact candidate source;
- automatically delegate prototype and candidate assessment to an independent
  agent. The owner is never asked to authorize the reviewer or invoke a skill.
  The reviewer inspects source/spec and runs only targeted probes; the
  orchestrator's candidate verification owns the one full suite;
- `gf verify <game> --profile candidate --review ...` owns that full check and
  binds its PASS to the clean source/contract. `release snapshot` revalidates
  the binding, and `release advance` reuses it instead of rerunning the full
  suite before build;
- reuse immutable build, signing, runtime, listing, and Play receipts when their
  bound inputs have not changed. Rerun only the invalidated proof and its
  dependants;
- do not run optional platforms, broad soak tests, or cosmetic investigations
  unless they can expose a defect on the required Android path; and
- give progress updates on state changes, failures, or required action. A
  healthy long-running command does not need repeated process inspection.

Any changed source bytes, contract, toolchain, failed receipt, or unexplained
external drift invalidates the relevant reuse and restores the fail-closed
check. Documentation-only release-state commits do not invalidate an exact
product-source review.

### Critical-path orchestration

| Window | Run concurrently | Join or serialized dependency |
| --- | --- | --- |
| Design approval → prototype handoff | Deterministic gameplay/tests; UI integration; inactive runner/Pixel/KVM doctor; off-tree drafts for listing, privacy, support, and declarations. | Join at independent prototype review and the exact device build. Do not change the reviewed tree while owner feedback is pending. |
| Immediately after prototype GO | Product hardening; store/compliance/privacy inputs; Play-app bootstrap/Console access; signer, Google, runner, and KVM readiness. | Join before candidate review. `review_source_sha` covers the game's publishing inputs and signer identity in `game.yaml`, so late commits would deliberately invalidate review. |
| Frozen candidate | Independent source/spec assessment, the game-specific full check, and non-mutating infrastructure probes may overlap. Other games continue on separate runner Pods. | Join the exact review/check evidence, then snapshot → Android build/sign → runtime for this game. Different games' signing and KVM runtime Jobs remain independent. |
| Exact internal upload | Prepare the already-approved Console packet and inspect listing/tester diffs while Play processes the bundle. | Per-game mutations remain serialized and reconciled. Join exact listing/Console evidence, completed internal status, and Play-generated APK runtime proof before closed promotion. |
| Closed delivery | Tester-group reconciliation and promotion use one immutable plan. | Verify the exact closed version/group/opt-in status, notify the owner, and stop. |

Use separate working state for off-tree preparation during the owner's device
review; the inspected APK and its source guard must remain untouched. Do not
parallelize commands that mutate the same release state, Play edit, signing
journal, or artifact pointer. Those locks are game/package-scoped, so they do
not block another game. The configured physical device is the only
portfolio-wide exclusive lane.

## Parallel game worktrees

Create one long-lived linked Git worktree and branch per active game, then bind
it before any game-scoped command:

```bash
git worktree add /absolute/path/to/<game>-worktree -b aafoninskiy/<game>
cd /absolute/path/to/<game>-worktree
./tool/gf worktree bind <game>
```

All game arguments are explicit. A linked worktree without a binding fails
closed, and a bound worktree rejects another game before build, device,
credential, or Play access. The ignored `.gf` tree remains private to that
game's worktree; keep the worktree until closed testing because its immutable
binary/release evidence is needed for retries and tester-feedback updates.

Three isolated Kubernetes runner Pods allow three game checks/builds at once.
Signer and 16-KB runtime Jobs have request-bound names and different games may
use them concurrently. Release/Play coordination is per game/package. While
one game owns the Pixel and its owner-review handoff, every non-device lane for
other games continues.

## Parallel work after prototype GO

After `PROTOTYPE_ACCEPTED`, run independent lanes concurrently and join them at
`MVP_FROZEN`:

| Lane | Work |
| --- | --- |
| Product hardening | Persistence/migration, lifecycle, offline behavior, accessibility, supported layouts, feedback, replay/soak, fallback correctness, and placeholder removal. |
| Release infrastructure | Permanent identity validation, early Play-app bootstrap evidence, signer/key readiness, release preflight, Android artifact requirements, and cached 16-KB runtime capability. |
| Store and closed-test preparation | Reusable tester group, support/privacy surfaces, listing/assets, capability-derived declarations, Play app/setup, and closed-track prerequisites. |
| Independent qualification | Spec traceability, package/orientation, data/permission inventory, asset provenance, UI overflow, save corruption, generator fallback, and release-only checks. |

Do not sign successive works in progress. Test the signer with a throwaway key
early, then build/sign the exact release candidate only after the product lane
freezes. Run independent review before the owner-facing prototype and again
before candidate freeze so avoidable findings do not cause repeated owner review
or signing cycles. Once candidate source is stable, run its source/contract
review in parallel with signer and KVM readiness. Those independent
infrastructure lanes join before candidate qualification; neither should delay
the other merely to preserve a linear checklist.

## Capability profiles

Each game declares the smallest truthful capability profile. Route Forge uses
`local_only_no_sdk`: no account, network service, ads, billing, analytics,
attribution, remote configuration, or personal-data collection. Ads, billing,
network, account, analytics, or child-directed SDK behavior are opt-in
capabilities with their own adapters, inventory, failure-path tests, declarations,
and renewed human scope decision.

Checklists and automation must select only applicable branches. An ad-free local
game does not spend a release cycle checking fake ad placements, purchases,
consent flows, or `app-ads.txt`; it proves the absence of those dependencies and
permissions once. Do not expose a Sound or Haptics setting until on-device output
has been verified through the real media/vibration path.

Selecting a capability profile freezes the canonical release-profile hash, the
Android enforcement-profile hash, and the sorted positive direct-dependency
allowlist in the release contract. A blacklist remains defense in depth; it is
not authority for an unrecognized package. The support email, default Play
language, and complete locale set are frozen at the same boundary, and the
default language must be a member of the locale set.

## Readiness and immutable candidates

Start every new game through the machine lifecycle instead of hand-authoring a
release state:

```bash
./tool/gf game create <game> --title "<proposed public name>"
./tool/gf release init <game>
./tool/gf release decision-record <game> \
  --evidence /absolute/path/to/core-design-decision.json
```

`init` is idempotent. It rejects a disposable/wrong-prefix/duplicate package,
an Android namespace mismatch, an unknown capability profile, or a conflicting
existing state. It creates only inactive local authority. The decision input
must follow `schemas/release-decision-receipt.schema.json` and bind the exact
brief and owner outcome; the recorder stores it content-addressed and never
infers approval from a state label.

After recording, keep the approved brief byte-stable. Do not edit a Markdown
status line to mirror lifecycle progress: `release-state.json` and immutable
receipts own that state. A changed mechanic/contract brief deliberately
invalidates its prior decision and requires renewed owner direction; ordinary
implementation and later disposition evidence live elsewhere.

After implementation, an independent agent supplies the structured assessment
to `verify --review`; the owner-review handoff comes from the device command:

```bash
./tool/gf verify <game> --profile prototype \
  --review /absolute/path/to/independent-assessment.json
./tool/gf device review <game>
./tool/gf release decision-record <game> \
  --evidence /absolute/path/to/prototype-disposition.json
# Agent commits the scoped receipt + release-state update, then replays the
# same command once to consume the device handoff guard.
./tool/gf release decision-record <game> \
  --evidence /absolute/path/to/prototype-disposition.json
```

`device review` accepts the canonical current-source runner artifact and its
checksum, then the NAS issues an exact host qualification after independently
verifying checksum, source, package, version, and pinned debug signer. Only that
privately staged, host-qualified APK may reach ADB. The command verifies the
configured Pixel identity, foreground/semantic marker, and fatal-log boundary,
then retains a content-bound handoff manifest plus UI XML, screenshot, and
bounded app log. The disposition must name that exact manifest, artifact,
host-qualification receipt, independent-review receipt, and device identity.
The owner supplies only the qualitative GO/PIVOT/KILL; capture and receipt
construction are agent work. Routine recovery may reconnect and retry, but it
must never uninstall the app or clear its data automatically.
While feedback is pending, a persistent guard prevents any install, smoke, or
second review from replacing the inspected APK. The first `decision-record`
live-verifies that exact installed build and writes the immutable disposition
and state, but deliberately leaves the guard active. The agent makes the normal
scoped local commit and replays the exact command; only that committed replay
archives consumption and clears the guard. A crash before or after the commit is
therefore recoverable without asking the owner to test again.

Run the non-mutating closed-test doctor immediately after `release init`, while
the game is still `DESIGN_PENDING`. In inactive mode it probes factory, Pixel,
runner, signer, KVM, portfolio tester-group proposal, store-input, and assistance
readiness without authenticating to Play or granting mutation authority. Rerun
it as soon as prototype GO creates and commits the active per-version contract,
before hardening/signing lanes accumulate work:

```bash
./tool/gf release doctor <game> --profile closed-test
./tool/gf release status <game>
```

The doctor makes no retained product, track, listing, or credential change. It
aggregates runner/KVM, signer isolation, configured 1Password attachment read and
identity verification, Google auth and Play app access, the exact contract
tester group, permanent identity, listing inputs, tool paths, and release-state
consistency. Safe probes
may create and delete a disposable Play edit or Kubernetes workload. It reports
`PASS`, `WARN`, technical `FAIL`, `HUMAN_ASSIST`, and agent-owned `AUTO_PENDING`
separately; `release status` reports any `WAIT_EXTERNAL` already recorded in
release state.

After the remaining `HUMAN_ASSIST` and `AUTO_PENDING` items are resolved, the
preferred resumable path is one command:

```bash
./tool/gf release play-bootstrap-record <game> \
  --evidence /absolute/path/to/play-app-bootstrap-observation.json
./tool/gf signer provision <game> # idempotent, only when doctor reports AUTO_PENDING
./tool/gf verify <game> --profile candidate \
  --review /absolute/path/to/independent-candidate-assessment.json
./tool/gf release advance <game> --until closed-testing
```

Signer provisioning automatically records the verified non-secret manifest
references; the agent makes the resulting scoped local commit before candidate
qualification. Candidate source review may run in parallel.
For an app with an already recorded bootstrap, the command is an exact
idempotent replay.
For a new app, it follows the early Create App `HUMAN_ASSIST` and validates a
schema-v1 `owner_assisted_console` observation against the committed active
contract, package, public name, commercial posture, and exact configured Play
developer account ID. It accepts only Draft overall state, a numeric Play app
ID, active Play App Signing with its classical SHA-256 certificate, a
non-future timestamp, and a content-addressed immutable redacted capture. It
then records only non-secret app identity/status fields in `game.yaml` and the
release state's external evidence pointer. This breaks the otherwise circular
dependency in which signer provisioning needs a Play app ID but no canonical
command could record that ID before signing.
The candidate review is agent-owned and records the exact current-source receipt
required to enter `MVP_FROZEN`; it is not another owner approval and can run in
parallel with signer/KVM readiness. `advance` reports all readiness categories
together and resumes from canonical state. When a new candidate is required
after `MVP_FROZEN`, it reuses the review-bound full check, snapshots, builds and
signs once, runs the exact AAB
through the full retained 16-KB runtime smoke, plans/applies internal testing,
uses a Draft release when the Play app has not yet completed its first
publication, records the resumable `INTERNAL_DRAFT_PREPARED` state, and bundles
any remaining approved Console-only controls into one assistance packet.
External listing reconciliation is deliberately deferred until the exact
candidate has reached the internal track; missing listing/hosting work cannot
serialize the independent snapshot, signer, KVM, and internal-upload lane. At
`INTERNAL_DRAFT_PREPARED`, or before closed-test readiness for an already
published app, `advance` reconciles approved API-supported listing text,
graphics, screenshots, and Data Safety input and returns their failures with
the full doctor result. After that transition, rerunning the same command
reconciles the live track and
downloads the exact Play-generated universal APK, verifies its app-signing
certificate, runs that APK through the same full semantic runtime path,
reconciles the exact contract tester group, and promotes the same version to
closed testing.

The lower-level candidate-to-internal audit/recovery sequence is explicit:

```bash
./tool/gf release snapshot <game>
./tool/gf build <game> android-bundle
./tool/gf release validate-build-receipt <game> \
  --receipt /absolute/path/to/app-release.aab.receipt.json \
  --artifact /absolute/path/to/app-release.aab
./tool/gf runtime-smoke-16k run <game> \
  --artifact /absolute/path/to/app-release.aab
./tool/gf release plan <game> --track internal \
  --artifact /absolute/path/to/app-release.aab
./tool/gf release apply /absolute/path/to/plan.json
```

Use the `plan` path returned by the command verbatim. `apply` accepts only the
canonical nonsymlink file at
`.gf/releases/<game>/<versionCode>/plans/<requestedTrack>-<artifactSha256>.json`;
a copied, renamed, edited, or symlinked plan is not authority. One per-game
release lock serializes planning, application, reconciliation, and state writes.
Concurrent retries therefore converge on one external commit and one immutable
result rather than racing two Play edits.

The read-only build-receipt validator is the single provenance gate reused by
planning and the runtime lane. It checks the complete schema, current contract,
snapshot/archive, unsigned input and checksum, signing request, isolated
transfer, signer receipt, policy/capability inspection, signed bytes, canonical
paths, and timestamps. A retained content-addressed copy may differ in pathname
from the original artifact, but it must have identical bytes and its own exact
adjacent checksum/receipt; partial legacy-shaped JSON is never accepted.

Resume with `release advance` after the internal apply; it owns the plan-bound
Play APK download/runtime proof and closed-track plan. The corresponding Google
download is deliberately an internal primitive, not a command for which an
agent invents `GF_RELEASE_PLAN`.

`snapshot` refuses a dirty worktree and records a clean commit plus retained,
content-addressed source archive. Local immutable manifests and artifacts live
under ignored `.gf/releases/<slug>/<versionCode>/`; canonical non-secret state
lives at `games/<slug>/docs/releases/<version>/release-state.json`. An internal
plan accepts only the exact signed AAB path and build receipt emitted for the
snapshot's deterministic source hash, then copies both into content-addressed
release storage. A plan binds that source, the exact artifact SHA-256,
upload-certificate evidence through the retained receipt, version, track, tester
group, and active contract. Play-generated qualification records the separate
app-signing certificate after upload. The plan-bound Play download is retained
under `.gf/releases/<slug>/<versionCode>/evidence/play-generated/`; its runtime
PASS is retained under
`.gf/evidence/<game>/runtime-16k/play-apk/<apk-sha>/<execution-contract-sha>/`.
Metadata or certificate inspection without installing and exercising that APK
cannot establish `INTERNAL_QUALIFIED`. `apply` and
`advance` revalidate all inputs and external state before mutation and stop on
drift. After a successful or safely recovered external action, they atomically
advance `release-state.json`. The CLI never commits Git: the agent reviews and
commits the coherent non-secret state/evidence update before a later candidate
snapshot. No release command has an implicit production path.

When a historical version code is already consumed on Play but lacks today's
reproducible candidate or Play-delivered runtime proof, do not mutate or
overclaim the old evidence. `release advance` invokes the explicit recovery
primitive below (it can also be run directly):

```bash
./tool/gf release supersede <game>
```

It verifies the consumed code against live Play, selects `max(live version
codes) + 1`, creates a patch-version successor at `PROTOTYPE_ACCEPTED`, preserves
the approved contract, leaves the historical state byte-for-byte unchanged,
and updates `pubspec.yaml`. The generated successor is `AUTO_PENDING`: the
agent commits it, runs and records the candidate source review, commits that
receipt/state transition, and reruns `release advance --until closed-testing`.
No owner reapproval is needed unless product or contract scope changed.

If a reproducible candidate has already been uploaded as an unpublished Draft
but a policy or compliance defect is discovered before the first publication,
do not publish the defective version merely to advance its lifecycle. An
explicitly authorized remediation may instead use:

```bash
./tool/gf release supersede <game> \
  --qualified-remediation '<single-line evidence-based reason>'
```

This narrow form accepts only `INTERNAL_DRAFT_PREPARED` with the exact candidate
still on the internal track as a Draft. It records the remediation reason in the
successor while preserving the historical state. The no-argument command still
rejects automatic replacement of a qualified reproducible candidate.

The normal Kubernetes runner emits an explicit unsigned release AAB. The NAS
first performs the same package/version/target/ABI/permission/capability/16-KB
inspection used after signing, and proves that the runner output is unsigned.
It then binds that artifact to the active contract and current clean snapshot in
an immutable content-addressed signing request. The signer validates that
request and the runner checksum sidecar before any 1Password or Kubernetes
access. It makes and repeatedly hash-checks a private read-only copy before
streaming that exact input. It retrieves the key only into tmpfs, streams the
inputs to the memory-only, network-denied Job, removes credential inputs before
the Job signals completion, compares the signed and unsigned non-signature
payload entries, and retains content-addressed transfer and signing receipts.
The final schema-defined build receipt binds the request, transfer, signer
receipt, snapshot, Android policy, capability inventory, unsigned input, and
signed output. Exact retries reuse the complete retained chain without a runner
rebuild, credential read, or new signature; partial or drifting evidence fails
closed. Replay first deletes and proves absence of any residual signer Job, but
does not read 1Password or start a new signer workload. This boundary is described by
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md).
Release builds never fall back to debug signing.

## Play execution and external waits

Within an active contract, agents may prepare or commit internal and closed
tracks, attach the exact contract-bound Google Group, sync API-supported main
listing details/text/images and the exact versioned Data Safety CSV plus its canonical
local declaration model, prepare an exact evidence-backed IARC questionnaire,
record only the regional ratings and certificate reference actually returned by
Play, verify and exercise Play-generated
artifacts, and monitor state. The API/CLI does not complete initial Create App,
category/tags, content rating, target-audience/child-directed, ads, app-access,
privacy-policy, or initial Draft→Published Console controls. Missing approved
repository files such as graphics, screenshots, Data Safety declarations, or a
content-rating questionnaire are `AUTO_PENDING`. Establishing and controlling
the public HTTPS privacy-policy surface is `HUMAN_ASSIST` until a health-checked
hosting adapter exists; it is not mislabeled as an agent-owned missing file.
Operating any other unsupported Console control with prepared values is also
`HUMAN_ASSIST`, not another product gate. Because Play exposes neither a read
method nor edit-scoped validation for Data Safety, validate-only records a local
preflight rather than claiming Play acceptance. That preflight parses the
official five-column CSV structure and requires its derived facts to match the
companion declaration JSON, active release contract, capability policy, and
fresh dependency/source/permission inventory before authentication. Commit
retains an immutable receipt only after a successful POST; the receipt binds
the CSV, canonical declaration, contract, policy, inventory, and request-body
hashes and supports safe retry of only that exact content after an ambiguous
response. The current mapper automates the reviewed no-data capability profile
and fails closed for collecting/sharing profiles until their full semantic and
package-wide active-version model is implemented.

Content rating is never represented by a bare completion flag. The committed
store manifest points first to a raw-SHA-named questionnaire declaration and,
after the Console assistance, to a raw-SHA-named result observation. The latter
binds the questionnaire raw SHA-256 and canonical answer-array SHA-256, exact
regional ratings, certificate reference, nonfuture timestamps, and redacted
content-hashed submission/result captures. Every prepared answer has a stable
unique question ID and repository evidence or a concise factual basis. A changed Console answer,
missing result, inferred rating, stale identity, uncommitted file, unknown key,
or secret-like field fails the closed-test readiness gate. Preparing and
recording these facts is agent-owned; only operating the currently unsupported
questionnaire UI is `HUMAN_ASSIST`.

Validate the repository questionnaire/result pair independently whenever it is
prepared or recorded:

```bash
./tool/gf content-rating validate <game> --require questionnaire
./tool/gf content-rating validate <game> --require result
```

For a new app with no authenticated browser adapter, perform the approved
Console Create App flow immediately after prototype GO. Prepare a bootstrap
observation that binds the exact active contract hash, package, public app name,
free/paid posture, configured Play developer account ID, numeric Play app ID,
Draft overall state, active Play App Signing status and classical certificate
SHA-256, observation time, reference, and an immutable redacted capture. Record
it before signer provisioning:

```bash
./tool/gf release play-bootstrap-record <game> \
  --evidence /absolute/path/to/play-app-bootstrap-observation.json
```

The recorder performs no Google mutation. It rejects inactive or uncommitted
authority, wrong identity/contract/certificate/capture, future evidence,
symlinks, and conflicting replays. The accepted receipt and state/manifest
update are committed together by the agent. Only then can the idempotent signer
provisioner bind its upload-key backup to the canonical Play app ID.

After the exact Draft candidate upload, prepare a separate readiness observation
packet containing the exact approved privacy URL, category, tags, content
rating, target-age groups, child-directed posture, ads posture, app-access
posture, first-publication state, and a sanitized DOM capture or redacted
screenshot. Bind it to the game, package, Play app ID, version code, approved
input hash, observation time, and capture SHA-256, then record it with:

```bash
./tool/gf release console-record <game> \
  --evidence /absolute/path/to/play-console-readiness-observation.json
```

The command rejects missing/extra controls, a wrong approved-input hash, capture
or identity mismatch, future evidence, and observations older than 30 days. It
copies accepted evidence to the versioned, content-addressed game release packet
and updates canonical state atomically. A prose claim or draft-track status is
not proof that the app completed its first publication. This later
Draft-to-Published assistance is separate from Create App because candidate
signing and upload occur between them.

### Reliable Play Console fallback

API operations remain the primary route. A browser adapter is acceptable only
when it is health-checked and uses an isolated, authenticated Chromium profile
controlled by Playwright. It must:

- allowlist only the configured Play developer account, package,
  internal/closed tracks, and contract-authorized actions;
- derive every value from the committed contract/declarations, use stable
  accessible labels or testable semantic locators, and observe the current page
  before acting;
- retain redacted before/after screenshots or sanitized DOM, reconcile the
  result through the Publisher API where possible, and make exact retries
  idempotent;
- stop on login, MFA, CAPTCHA, unexpected questions, policy warnings, prompt
  injection, changed identity, or any production/price/audience/package/data
  expansion; and
- hand back one bundled `HUMAN_ASSIST` packet with the exact page, fields,
  expected result, and remaining agent-owned continuation when it cannot finish
  after one safe recovery attempt or ten minutes.

Password entry, MFA, CAPTCHA, and unresolved policy questions stay under direct
user control. Once authenticated, final submission of an internal/closed action
already authorized by the exact active contract is agent-owned after the
adapter has validated the complete form and captured its before-state; it is not
a new confirmation gate. The current `consoleAutomation: human_assist`
configuration has no browser adapter, so it must use the bundled fallback and
must not claim browser autonomy.

Start the closed test on the first fully qualified candidate rather than
waiting for production polish. When the exact version is submitted/active on
the closed track with the exact tester group and opt-in path, report whether it
is active or waiting for Play review and stop. Tester participation, elapsed
time, production access, and production release are not runbook steps.

## Closed-test replacement updates

Tester feedback starts a new bounded update task under the same active contract.
For a defect that does not change the approved mechanic or contract, the agent
starts the successor with:

```bash
./tool/gf release supersede <game> \
  --closed-test-update '<single-line evidence-based feedback reason>'
```

The command accepts only an exact qualified `CLOSED_TEST_STARTED` version,
selects `max(live codes)+1`, preserves the active contract and prior product
decisions, and resets only candidate/track evidence. The agent then implements
the smallest fix, runs targeted regression checks, performs one independent
candidate review/full check, builds and qualifies one new AAB, and runs the same
resumable advance path to the existing closed track. It reports the replacement
version and Play status and stops again. No design or device-approval gate is
reopened unless the fix materially changes the reviewed experience. Unchanged
app-level Console controls must be reconciled or re-observed by automation; ask
for one bundled Console assist only if the current evidence model genuinely
blocks promotion.

## Evidence and repository ownership

- Revalidate volatile Play/Android requirements from current official sources
  when the related doctor or mutation runs; do not encode changing tester,
  policy, or rollout facts as timeless CLI constants.
- Record commit, version/build number, source/archive and artifact SHA-256,
  upload/app-signing certificate references, device/API/page size, contract
  SHA-256 and schema version, external configuration date, and meaningful
  logs/screenshots.
- Android is the required product and release target. Web/Linux builds are
  optional diagnostics and block only when they expose a defect that also
  affects Android.
- Git source, orchestration, formatting, physical-device ADB, release plans,
  and cheap preflights stay on the NAS. Dependency resolution, analysis, tests,
  compilation, and KVM emulator work run on Kubernetes; there is no silent NAS
  fallback.
- Retained `.gf/evidence` and `.gf/releases` objects are release records, not
  disposable caches. Until a configured durable object store mirrors them,
  losing the NAS copy invalidates any gate that depends on those bytes; Git
  metadata alone is not a substitute for retained device or binary evidence.
- Treat `.envrc` and every credential-bearing file as opaque. Use only scoped,
  redacted Google/signer diagnostics; never inspect or print credential files
  with generic commands. If any credential reaches a log or task transcript,
  stop authenticated work and revoke and replace that exact credential before
  reuse.
- The active Markdown release log is explanatory history. Machine-readable
  `release-state.json` owns current state, authority, candidate identity,
  human assistance, and external wait. README files describe stable behavior,
  not volatile release status.
- `./tool/gf check <game>` is the canonical exact-source proof: it runs all offline
  shell/tooling suites on the NAS before the selected game's Flutter checks on
  Kubernetes. Run it once through candidate review and reuse its content-bound
  receipt during release advance. `./tool/gf tooling-test` is the focused
  tooling-only diagnostic.
