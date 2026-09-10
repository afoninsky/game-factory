# Game delivery and release workflow

Use `.agents/skills/games-factory/SKILL.md` as the public agent entrypoint and
this document plus repository commands/schemas as the technical release
authority. The obsolete Obsidian delivery runbooks and checklist template were
removed. Machine-readable release state and typed receipts are canonical; do
not create a parallel per-release Markdown checklist or reconstruct an old
stage/gate runbook.

## Authority model

Use these labels rather than the overloaded words “approval”, “blocked”, or
“manual”:

| Label | Meaning | Typical examples |
| --- | --- | --- |
| `HUMAN_DECISION` | A person chooses product direction or accepts a material, difficult-to-reverse boundary. | Approve the mechanic and prototype contract; GO/PIVOT/KILL after device feedback; approve a different package, audience, monetization/data scope, or public production release. |
| `HUMAN_ASSIST` | A person supplies temporary access without making a new product choice. | Complete Play sign-in/MFA/account recovery, restore ADB trust, or provide a secure device unlock after an exceptional OS security event. The configured Pixel's normal always-on path is agent-managed and is not an assistance gate. |
| `AUTO_WITHIN_CONTRACT` | The release contract already authorizes the agent to execute and verify the action. | Hardening, review, signing, direct closed-track delivery, optional internal diagnostics, tester-group assignment, API operations, authenticated Play Console app creation/forms/first publication, evidence-derived declarations, and evidence capture. |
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
challenge is actually blocking the next mutation. Open and preserve the intended
browser session, ask the owner only to authenticate, then let the delivery skill
operate every contract-approved Console form and control. Never turn API gaps or
already-approved values into owner instructions or confirmation questions.

Reversible choices inside the contract—balance tuning, copy, asset selection,
layout polish, recovery, and testing-track details—are agent-owned best-effort
work. Record them and revise from evidence; do not pause merely because they can
be improved later.

### Market-name gate

Choose the proposed public name only after the design has defined the core
mechanic, repeated gameplay loop, player verbs, distinguishing decision pattern,
failure/retry cadence, and original value proposition. During mechanic selection,
use a neutral candidate label or working slug. Do not name an early idea and then
force the gameplay to fit that name.

Before `release init` binds the proposed identity and the core-design decision
receipt makes it implementation-ready, the agent must retain a dated naming
screen in the game's Obsidian high-level folder (or its documented filesystem
fallback) and bind its stable ID/hash through the repository pointer. The
screen must:

- derive name candidates from the documented gameplay and player vocabulary;
- assess whether the chosen name is short, pronounceable, easy to spell and
  recall, accessible, and distinctive rather than a generic keyword string;
- search Google Play for every initial target market/locale using the exact
  title, spacing/hyphenation and close spelling or phonetic variants, plus the
  main mechanic/category queries players are likely to use;
- cross-check the exact and close variants on the public web and in the
  applicable official trademark databases for the intended launch regions;
- record the markets/locales, queries, relevant results, rejected conflicts,
  search date, and why the surviving title remains findable and defensible; and
- reject a title that is already used by, dominated by, or likely to be confused
  with a prominent game, franchise, publisher, or product in an intended market.

Searchability is a property of the whole truthful listing, not permission to
stuff the title with keywords. Use a distinctive title and let the short/full
description, category, tags, and localized listing reinforce the mechanic and
player intent. Google Play recommends a unique, accessible title that avoids
common terms, uses listing metadata as discovery signals, and does not imply a
relationship with another product; its current title limit is 30 characters
([search guidance](https://support.google.com/googleplay/android-developer/answer/4448378?hl=en-GB),
[discovery and ranking](https://support.google.com/googleplay/android-developer/answer/9958766?hl=en),
[store-listing guidance](https://support.google.com/googleplay/android-developer/answer/13393723?hl=en-GB),
[impersonation policy](https://support.google.com/googleplay/android-developer/answer/9888374?hl=en)).
The screen is a practical collision check, not legal clearance. If a material
conflict remains uncertain, choose another name or obtain qualified legal review
before activation.

This is agent-owned research inside the existing design packet, not an additional
human gate. The design packet records the screened proposal; prototype GO remains
the owner decision that approves and activates only the exact name/package shown
in the reviewed APK.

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
an unresolved contract fact; if null remains after GO, `HUMAN_DECISION` blocks
tester mutation. Creating the already-bound group is agent-operated through an
authenticated browser. Choosing a different group is a contract change. There
is no runtime fallback.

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
never inferred from a broad goal. First-time Play Console controls are
agent-owned UI operations after their durable choices are bound in the contract.
Only authentication for that local session is `HUMAN_ASSIST`.

There is no generic `gf release supersede` mode for post-delivery contract
changes. Record the exact boundary as `HUMAN_DECISION` and stop; an owner choice
does not make delivery resumable until the distinct package, pricing,
audience/market, or capability migration has separately scoped typed tooling.

`consoleAutomation: authenticated_browser` classifies Console-only operations as
agent-owned `AUTO_PENDING` work. For a new game, the agent performs **Create app**,
records the Draft app ID and Play App Signing certificate before provisioning
the upload key, and later performs the prepared first Draft-to-Published
control. These operations occur at different lifecycle points because signing
needs the created app identity; only sign-in/MFA may interrupt either point.

## Implemented boundary

The Flutter/Flame toolchain, Kubernetes execution path, isolated Android signer,
Google/1Password host interface, direct Play closed-track publishing,
generated-APK download and runtime qualification, API-supported
listing/assets/Data Safety and tester synchronization, and immutable
release-plan interface are implemented. The release orchestrator uses the
direct closed-track flow defined below. Its retained internal-track path exists
only for an explicitly justified Play-delivery diagnostic; it is not a normal
quality gate. Per-version `release-state.json`,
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
| `DESIGN_APPROVED` | `HUMAN_DECISION`: mechanic, player promise, prototype scope, non-goals, and behavioral success/kill criteria. The design packet also records the exact market-screened public-name proposal derived from that gameplay; the proposed identity/profile remain inactive until prototype GO. |
| `PROTOTYPE_READY` | A cheap deterministic slice in the real Flutter/Flame source proves the rules, meaningful decisions, challenge, failure/retry, and completion path. Compile that same source to web for focused early feedback when the interaction is browser-representable; do not add persistence, store assets, broad settings, or production integrations merely to reach this outcome. |
| `PROTOTYPE_ACCEPTED` | Integrated Android prototype passes independent contract/accessibility/lifecycle/fallback review, then one bounded physical-device review of the exact proposed-identity APK ends in `HUMAN_DECISION` GO/PIVOT/KILL. GO approves and activates that exact release contract. |
| `MVP_FROZEN` | Approved loop is hardened; product, capability, asset, save/lifecycle, layout, and fallback inventories agree; independent review passes before freeze. |
| `CANDIDATE_QUALIFIED` | Clean committed source is retained immutably; the exact AAB is built and signed once; its build receipt proves the deterministic source hash and upload certificate; package/version/hash/ABI/16-KB evidence are bound in a release plan with no drift. |
| `INTERNAL_DRAFT_PREPARED` | Legacy/recovery state only. An exact candidate was placed on internal testing to diagnose a Play-specific delivery problem. It is not part of the normal delivery path and creates no prerequisite for closed testing. |
| `INTERNAL_QUALIFIED` | Optional diagnostic conclusion only. The Play-generated internal artifact and app-signing identity were inspected or exercised to answer a concrete delivery question. Do not require this state for closed testing. |
| `CLOSED_TEST_PREPARED` | The exact candidate and closed-track inputs exist, but browser execution or other activation prerequisites may remain `AUTO_PENDING`; an actual authentication challenge is `HUMAN_ASSIST`. Only `release doctor` with `ready: true` means ready to start. |
| `CLOSED_TEST_STARTED` | The exact contract-bound Google Group is attached, the qualified version is submitted directly to the closed track, and live readback shows the intended version/status while the opt-in path is ready or awaiting Play review. Report the exact version/status and stop the initial runbook here. |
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
later state require a concrete candidate plus its exact independent review and
pre-upload release-AAB runtime proof. `CLOSED_TEST_STARTED` and later
additionally require the exact non-null contract tester group, matching live
closed-track version/status, applicable Console-readiness evidence, and a
non-empty external wait. Internal-track state and post-activation
Play-generated-APK runtime evidence are deliberately not prerequisites.
Historical Console observations remain integrity-checked after they age;
freshness is rechecked only when a new mutation consumes them.

## Execution budget and proof reuse

The normal post-GO path should complete in hours of compute plus genuine
external review time, not days of agent/user ping-pong. Use these rules:

- run targeted tests while code is changing, integrate the current shared
  factory/tooling changes, then run one canonical full `./tool/gf check <game>`
  for the exact candidate source;
- validate `./tool/gf runtime-smoke-16k scenario <game>` before candidate review
  or signing so a missing launch/play/result/retry contract cannot waste an AAB;
- automatically delegate prototype and candidate assessment to an independent
  agent. The owner is never asked to authorize the reviewer or invoke a skill.
  The reviewer inspects source/spec and runs only targeted probes; the
  orchestrator's candidate verification owns the one full suite. The unchanged
  owner-approved catalogue path below reuses the prototype review and does not
  create a duplicate candidate assessment;
- use behavior-focused release regressions while repairing a tooling lane; for
  example, `tool/tests/gf-release-test.sh --focus receipt-reuse` proves that a
  post-review workflow commit preserves candidate proof without traversing the
  complete release lifecycle;
- `gf verify <game> --profile candidate --review ...` owns that full check and
  binds its PASS to the clean source/contract. `release snapshot` revalidates
  the binding, and `release advance` reuses it instead of rerunning the full
  suite before build;
- when retained tooling results have identical scripts, fixture inputs, file
  membership/types, host tools, and test environment, combine them with a
  current `gf check-game <game>` result. Share matching suites across games.
  After a failure, rerun only the repaired suite and affected dependents. Retain
  the original result, exact input comparisons, and passing retries as a
  composite proof; record the independently assessed native candidate review
  with `release review-record`. The `gf verify` wrapper currently always runs
  the full check, so replaying it solely to format that receipt is unnecessary;
- reuse immutable build, signing, runtime, listing, and Play receipts when their
  bound inputs have not changed. Rerun only the invalidated proof and its
  dependants;
- do not run Linux builds, broad soak tests, or cosmetic investigations unless
  they can expose a relevant defect. Build web at the bounded feedback points
  selected by development, not as another candidate-grade platform gate; and
- give progress updates on state changes, failures, or required action. A
  healthy long-running command does not need repeated process inspection.

Any changed product/build source bytes, contract, dependency manifest,
toolchain, failed receipt, or unexplained external drift invalidates the
relevant reuse and restores the fail-closed check. Documentation-only
release-state/evidence commits do not invalidate an exact product-source review
when its content-bound inputs are unchanged.

### Unchanged approved catalogue release

Catalogue requests enter through the router's
[catalogue deployment reference](../../.agents/skills/games-factory/references/catalogue-deployment.md).
Use the `catalogue-published` workflow target for successor preparation and
completion; `closed-test-delivered` additionally requires actual Play delivery.
Refresh stale shared tooling with `gf worktree sync-tools` in the intended
game worktree before qualifying the source.

Catalogue publication is an execution boundary, not a lifecycle review gate:

```bash
./tool/gf catalogue publish-candidate <game> --json
```

The operation requires the current product source to match the independent
prototype review and owner GO. It never runs `verify`, `check`, gameplay or UX
review, screenshots, browser/device work, or a Google Play command. It checks
catalogue access and only the infrastructure needed by missing artifacts before
starting expensive work. Valid AAB/APK/web artifacts and exact receipts are
reused. Missing formats build concurrently; a newly produced AAB is signed once
in the isolated signer and receives one retained 16-KB runtime qualification.

Each retry recomputes validity from content-addressed evidence. A successful
phase is not repeated after interruption. The publisher loads the primary
worktree's approved environment through direnv. An exact matching remote
record skips upload and dry-run, including recovery after a lost upload response;
a completed local journal never substitutes for current API readback. The
retained result is `.gf/catalogue/<game>/<source>/publication.json`.
The local unapplied closed-track plan
binds source, version, package, upload certificate, AAB checksum, and runtime
receipt but grants no Play mutation. Catalogue publication uses only the
`game-catalogue` API and finishes with exact-source readback:
`playEligible: true` and either `playPublicationAction.enabled: true` for the
exact **Publish to Google Play** action or a completed publication matching the
source, version, package, Alpha track, and AAB checksum. The JSON report includes phase
outcomes/timings and all artifact locations/checksums.

The command accepts only the latest locally allocated version and rejects any
state at or beyond a Play upload. It does not query Play to repair stale release
history. Run the typed supersession/reconciliation path separately when needed,
then retry catalogue publication. Different games use independent worktrees,
runner leases, signer jobs, runtime jobs, and bounded game-scoped catalogue
locks. Preview and physical-device locks are not acquired.

### Post-confirmation fast path

An owner GO starts an execution path, not another investigation round. Before
presenting the APK, the agent must already have a current independent prototype
PASS, a clean source commit, and a device handoff for that exact source. This
front-loads review so a late audit cannot invalidate the APK after the owner has
tested it.

After the owner confirms GO, use this order without inserting unrelated work:

1. Freeze product source. The first operation is `release decision-record` for
   the exact handoff. Commit the receipt/state change and immediately replay the
   same command to consume the handoff guard.
2. Run one closed-test doctor/status read. If it reports a Console-only API
   gap, route it immediately to delivery's authenticated browser automation. If
   the browser requires sign-in/MFA, ask the owner only to authenticate; do not
   ask them to operate the Console action.
3. While the owner completes authentication, run only independent
   `AUTO_PENDING` lanes whose results will still be valid afterward: store-input
   preparation, runner/KVM readiness, and non-secret signer preparation.
4. Record Play bootstrap evidence and provision signing as soon as the Console
   app exists. Make the required scoped evidence commit before qualification.
5. Freeze the final candidate source, obtain the one mandatory independent
   candidate assessment, and run `verify --profile candidate --review` once
   for direct Play delivery. For the exact unchanged owner-approved catalogue
   path, use the execution operation above and reuse the accepted review/tests.
6. Run `release advance <game> --until closed-testing`. Reuse its snapshot,
   signing, build, runtime, listing, and Play receipts on retry. Deliver directly
   to Alpha/closed, perform live readback, and stop at `CLOSED_TEST_STARTED`.

Skip these by default after GO: a second prototype audit or device review;
cosmetic investigation; balance work; broad soak testing; optional web/Linux
builds; repeated doctor calls with unchanged inputs; repeated full checks;
internal-track staging; and post-activation Play-generated-APK exercise. Run
one only when a concrete failure invalidates evidence that it can replace or
when the owner explicitly expands scope.

Do not bypass the small mandatory integrity boundary: exact-source prototype
review and handoff before GO; committed GO receipt and handoff consumption;
active contract and exact package/version/tester group; isolated upload-key
  signing; one candidate review/full check when source changed or direct Play
  delivery requires it; signed-build provenance; pre-upload
16-KB runtime qualification; validate-before-commit Play mutation; live closed-
track readback; and the production-publication refusal. These guards prevent a
different binary, signer, package, audience, or track from being released under
the owner's confirmation. Fast delivery comes from executing each guard once
and reusing its receipt, not from removing it.

If a real release blocker is discovered after GO but before the GO receipt is
recorded, do not modify the reviewed source behind the active handoff. Report
the exact invalidated proof and take only the documented recovery path. Treat
that situation as a sequencing defect to prevent on the next release, not as a
reason to run the rest of the pipeline speculatively.

### Critical-path orchestration

| Window | Run concurrently | Join or serialized dependency |
| --- | --- | --- |
| Design approval → prototype handoff | Deterministic gameplay/tests; first real Flutter/Flame slice; private same-source web preview and focused feedback; UI integration; inactive runner/Pixel/KVM doctor; off-tree drafts for listing, privacy, support, and declarations. | Iterate in web without release work, then join at independent prototype review and the exact device build. Do not change the reviewed tree while owner feedback is pending. |
| Immediately after prototype GO | Product hardening; store/compliance/privacy inputs; Play-app bootstrap/Console access; signer, Google, runner, and KVM readiness. | Join before candidate review. `review_source_sha` covers the game's publishing inputs and signer identity in `game.yaml`, so late commits would deliberately invalidate review. |
| Frozen candidate | For changed-source Play delivery, independent source/spec assessment, the game-specific full check, and non-mutating infrastructure probes may overlap. For unchanged approved catalogue publication, skip those duplicate product gates and probe only infrastructure required by missing artifacts. | Join the applicable evidence, then build only missing formats and qualify a newly signed AAB once. Different games' signing and KVM runtime Jobs remain independent. |
| Qualified candidate | Prepare the already-approved Console packet and inspect listing/tester diffs while the exact AAB runtime smoke finishes. | Join candidate, listing/Console readiness, and tester-group evidence before one direct closed-track transaction. |
| Closed delivery | In one Play edit, upload the AAB, set the Alpha/closed release to completed, and exact-replace the tester group. | Read back the exact closed version/group/status, report tester links and the next external action, and stop. |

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

Each game declares the smallest truthful capability profile. A game using
`local_only_no_sdk` has no account, network service, ads, billing, analytics,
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
./tool/gf game create <game> --title "<screened proposed public name>"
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

A `native-delegated` decision is accepted only for a core-design `APPROVE` or
`REJECT`, with `decisionMaker.role: agent` and an exact
`binding.workflowAuthority` reference to a valid content-addressed workflow
authority receipt. It can move an inactive `DESIGN_PENDING` record to
`DESIGN_APPROVED` or `STOPPED`; it cannot serve as a prototype disposition,
activate the automation contract, authorize Android acceptance, or authorize
any external action. `release decision-import` derives this receipt from the
goal-scoped workflow decision for both an untouched initial design and an
untouched core-mechanic successor.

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

New assessment inputs use `schemas/release-review-assessment.schema.json`
version 2. Alongside the six dimension results, `claims` maps each concrete
promise to the evidence path, method, and distinguishing result that supports
it. Cover every dimension and reference only files in the top-level evidence
set. Historical version-1 receipts remain valid; newly recorded native reviews
must include the claim map.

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
`PASS`, `WARN`, technical `FAIL`, `HUMAN_DECISION`, `HUMAN_ASSIST`, and
agent-owned `AUTO_PENDING` separately; `release status` reports any
`WAIT_EXTERNAL` already recorded in release state.

After any `HUMAN_DECISION` or `HUMAN_ASSIST` boundary and the remaining
`AUTO_PENDING` items are resolved, the preferred resumable path is one command:

```bash
./tool/gf deliver <game> <version>
```

This is a thin Google Play transport client. It consumes an existing immutable,
signed AAB plus its checksum, build/signing receipts, and exact active release
contract. It validates those inputs locally, then performs only authentication
detection, app/App-Signing setup where absent, listing/assets/declarations,
content rating, the direct Alpha upload/release/tester mutation, and live
readback. It never builds, checks, reviews, tests, smokes, provisions a signer,
creates a source snapshot, advances a release workflow, invokes product/design
work, or repairs infrastructure.

If Play identifies the app as an unpublished draft, delivery commits the same
validated AAB, Alpha track, and tester group as a draft checkpoint. The agent
then submits that existing draft through the authenticated Console. Retries
reconcile the draft or completed release first and never repeat a completed
upload or Console submission.

`--json` is newline-delimited JSON: named progress records are flushed before
each potentially long network or browser operation and the final line is the
result. Missing inputs fail locally with `MISSING_DELIVERY_INPUT`, every exact
missing path, and the separate producer command. Delivery journals live under
`.gf/deliveries/<package>/<version-code>/<aab-sha256>/`; their identity includes
package, version code, AAB SHA-256, Play app ID, and track. A retry reconciles
Play first, continues at the first incomplete operation, and returns a verified
no-op when live Alpha state already matches.

The delivery identity is bound to the AAB and contract receipts, not the current
Git commit. Later tooling, documentation, Play metadata, or evidence commits do
not invalidate the signed AAB. Production, price changes, wider audience or
markets, package changes, and capability/permission changes remain unavailable.

The lower-level recovery commands remain available to release tooling and
diagnosis:

```bash
./tool/gf release play-bootstrap-record <game> \
  --evidence /absolute/path/to/play-app-bootstrap-observation.json
./tool/gf signer provision <game> # idempotent, only when doctor reports AUTO_PENDING
./tool/gf verify <game> --profile candidate \
  --review /absolute/path/to/independent-candidate-assessment.json
./tool/gf release advance <game> --until closed-testing # legacy recovery only
```

Signer provisioning automatically records the verified non-secret manifest
references; the agent makes the resulting scoped local commit before candidate
qualification. Candidate source review may run in parallel.
For an app with an already recorded bootstrap, the command is an exact
idempotent replay.
For a new app, delivery performs the early authenticated-browser Create App
operation and validates a schema-v1 `agent_operated_console` observation against the committed active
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
signs once, and runs the exact AAB through the full retained 16-KB runtime smoke.
It reconciles approved API-supported listing text, graphics, screenshots, and
Data Safety input before the release mutation. An already-published game with
unchanged app-level declarations requires no Console interaction. For a new app,
delivery automates the remaining approved Console-only setup and resumes the
same command without an internal or two-phase closed-track detour.
Authentication is the only owner assistance in that route.

The normal mutation is one direct closed-track transaction. Under one
content-addressed delivery lock, `deliver` opens one Play edit, uploads the exact AAB, sets the configured
Alpha/closed release to `completed`, exact-replaces the contract tester group,
validates that same edit immediately before committing it, and then reads back
the live closed version, group, and status. Internal testing is
available only when a concrete Play-delivery defect needs diagnosis. It is not a
stage, quality gate, or prerequisite in the delivery pipeline.

The lower-level candidate-to-closed audit/recovery sequence is:

```bash
./tool/gf release snapshot <game>
./tool/gf build <game> android-bundle
./tool/gf release validate-build-receipt <game> \
  --receipt /absolute/path/to/app-release.aab.receipt.json \
  --artifact /absolute/path/to/app-release.aab
./tool/gf runtime-smoke-16k run <game> \
  --artifact /absolute/path/to/app-release.aab
./tool/gf release plan <game> --track closed \
  --artifact /absolute/path/to/app-release.aab
./tool/gf release apply /absolute/path/to/plan.json
```

Use the `plan` path returned by the command verbatim. `apply` accepts only the
canonical nonsymlink file at
`.gf/releases/<game>/<versionCode>/plans/<requestedTrack>-<artifactSha256>.json`;
a copied, renamed, edited, or symlinked plan is not authority. One per-game
release lock serializes planning, application, reconciliation, and state writes.
Concurrent retries therefore converge on one external commit and one immutable
result rather than racing two Play edits. `release advance` accepts this direct
closed plan and uses it as the default path. Select the internal plan only to
answer a concrete Play-delivery diagnostic question, and record that reason;
never introduce it as a lifecycle stage or precautionary gate.

The read-only build-receipt validator is the single provenance gate reused by
planning and the runtime lane. It checks the complete schema, current contract,
snapshot/archive, unsigned input and checksum, signing request, isolated
transfer, signer receipt, policy/capability inspection, signed bytes, canonical
paths, and timestamps. A retained content-addressed copy may differ in pathname
from the original artifact, but it must have identical bytes and its own exact
adjacent checksum/receipt; partial legacy-shaped JSON is never accepted.

`snapshot` refuses a dirty worktree and records a clean commit plus retained,
content-addressed source archive. Local immutable manifests and artifacts live
under ignored `.gf/releases/<slug>/<versionCode>/`; canonical non-secret state
lives at `games/<slug>/docs/releases/<version>/release-state.json`. A closed
plan accepts only the exact signed AAB path and build receipt emitted for the
snapshot's deterministic source hash, then copies both into content-addressed
release storage. A plan binds that source, the exact artifact SHA-256,
upload-certificate evidence through the retained receipt, version, track, tester
group, and active contract. After closed activation, a plan-bound Play download
may record the separate app-signing certificate and is retained
under `.gf/releases/<slug>/<versionCode>/evidence/play-generated/`; its runtime
PASS is retained under
`.gf/evidence/<game>/runtime-16k/play-apk/<apk-sha>/<execution-contract-sha>/`.
This post-activation Play-generated-APK check is useful delivery diagnostics,
not a second gate that delays tester availability. If it exposes a real defect,
create the smallest monotonic closed-test successor and replace the version;
do not invent an internal-track requirement. `apply` and `advance` revalidate
all inputs and external state before mutation and stop on drift. After a
successful or safely recovered external action, they atomically advance
`release-state.json`. The CLI never commits Git: the agent reviews and commits
the coherent non-secret state/evidence update before a later candidate snapshot.
No release command has an implicit production path.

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

Within an active contract, agents may commit the closed track, use internal
testing only for a named diagnostic, attach the exact contract-bound Google
Group, sync API-supported main
listing details/text/images and the exact versioned Data Safety CSV plus its canonical
local declaration model, prepare an exact evidence-backed IARC questionnaire,
record only the regional ratings and certificate reference actually returned by
Play, verify and exercise Play-generated artifacts, and read back release state.
The API/CLI does not complete initial Create App,
category/tags, content rating, target-audience/child-directed, ads, app-access,
privacy-policy, or initial Draft→Published Console controls. Missing approved
repository files such as graphics, screenshots, Data Safety declarations, or a
content-rating questionnaire are `AUTO_PENDING`. Establishing and controlling
the public HTTPS privacy-policy surface requires its own authenticated hosting
route; selecting its approved URL in Console is agent-owned. Delivery operates
all unsupported Console controls with prepared values through the authenticated
local browser. Because Play exposes neither a read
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
after the agent-operated Console submission, to a raw-SHA-named result observation. The latter
binds the questionnaire raw SHA-256 and canonical answer-array SHA-256, exact
regional ratings, certificate reference, nonfuture timestamps, and redacted
content-hashed submission/result captures. Every prepared answer has a stable
unique question ID and repository evidence or a concise factual basis. A changed Console answer,
missing result, inferred rating, stale identity, uncommitted file, unknown key,
or secret-like field fails the closed-test readiness gate. Preparing, entering,
submitting, and recording these facts is agent-owned; authentication is the only
owner assistance.

Validate the repository questionnaire/result pair independently whenever it is
prepared or recorded:

```bash
./tool/gf content-rating validate <game> --require questionnaire
./tool/gf content-rating validate <game> --require result
```

For a new app, perform the approved Console Create App flow through the
authenticated local browser immediately after prototype GO. Prepare a bootstrap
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

After the exact candidate is built and its version is known, prepare one
readiness observation packet containing the exact approved privacy URL,
category, tags, content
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
not proof that the app completed its first publication. Create App and this
first-app setup may require separate visits because the Play app ID must exist
before signing. If Play requires the candidate to exist as a closed-track Draft
before first publication, the same advance run pauses once for this bundled
packet and then resumes; it does not route through internal testing or add
another reusable delivery strategy. Existing published apps skip the packet
unless an approved app-level fact actually changed.

### Failure handling

Keep failure handling small and specific to the Google boundary:

- Retry safe reads, disposable-edit validation, and other idempotent preflights
  after transient timeouts, HTTP 429, or HTTP 5xx responses, at most three
  retries with 1, 2, and 4 second delays.
- Never blindly retry an edit commit or another externally visible mutation.
  If its result is uncertain, retain the existing action journal, read live
  Play state, and either record the already-applied exact result or stop with
  the original error and the reconciliation evidence.
- Preserve the primary failure in the final report even when cleanup or
  reconciliation also fails. Do not replace it with a generic retry error.

Do not build a general transaction framework, browser automation layer, or
background tester monitor for this path. The existing exact plan, per-game lock,
and action journal are sufficient.

Start the closed test on the first fully qualified candidate rather than
waiting for production polish. When the exact version is submitted/active on
the closed track with the exact tester group and opt-in path, report whether it
is active or waiting for Play review and stop. The success handoff is compact:
game, version name/code, track/status, tester group, tester opt-in URL, Console
URL, and the next external action currently reported by Play. Include three
short feedback prompts:

1. Was the goal and control scheme clear within the first minute?
2. Did anything crash, freeze, behave incorrectly, or lose your progress?
3. Would you choose to play again; why or why not?

Do not add automated tester monitoring or recurring status messages. Tester
participation, elapsed time, production access, and production release are not
runbook steps.

## Closed-test replacement updates

A request to publish a new build remains bound to that revision across
worktrees. Start or extend its workflow before publication; the shared journal
retains a product fingerprint that excludes version-only changes. Catalogue
and Play delivery run the read-only `workflow assert-release-target` check
before external access. An older qualified or already-published candidate
cannot complete the new revision's request. An exact-version retry must use
the existing goal and candidate.

Tester feedback starts a new bounded update task under the same active contract.
For a defect that does not change the approved mechanic or contract, the agent
first implements and verifies the playable revision without allocating a Play
version. Once delivery is the active target and the revision is clean and
committed, it creates the successor with:

```bash
./tool/gf release supersede <game> \
  --closed-test-update '<single-line evidence-based feedback reason>' \
  --change-class <defect-presentation|balance-content|minor-mechanic> \
  --facets <comma-separated-impact-facets>
```

The command accepts only an exact qualified `CLOSED_TEST_STARTED`,
`CLOSED_TEST_OBSERVING`, or `CLOSED_TEST_COMPLETE` version,
selects `max(live codes)+1`, preserves the active contract and prior product
decisions, records the validated development change class and facets, and resets
only candidate/track evidence. Its immutable delta baseline is the delivered
candidate commit, tree, and source hash—not the already-edited current HEAD.
The agent then records a native `closed-test-update-review` through
`release review-record`. That typed receipt binds the immutable delivered
baseline, the complete Git-derived changed-file set with before/after hashes,
the unchanged contract, current source, change class, and targeted regression,
lifecycle, accessibility, capability, fallback, and core-promise checks. Only
then may the normal independent candidate review/full check move the successor
to `MVP_FROZEN`; an old prototype hash is accepted only against the exact
baseline named by this update, never as a generic current-file hash bypass.
The agent builds and qualifies one new AAB and runs the same resumable advance
path to the existing closed track. It reports the replacement version and Play
status and stops again. No design or device-approval gate is reopened unless
the fix materially changes the reviewed experience. Unchanged app-level
Console controls must be reconciled or re-observed by automation; request
`HUMAN_ASSIST` only if the retained browser session actually requires
authentication. If the facets include `material-experience`, the successor
instead opens at `DESIGN_APPROVED` with its approved design retained and release
authority inactive. It clears prototype review/disposition and requires a new
independent Android prototype review plus owner GO before the targeted update
and candidate receipts can freeze the release. Contract-changing facets and a
changed player promise use their dedicated decision paths, not this bounded
successor.

When the owner explicitly authorizes releasing this in-contract revision
without another physical-device review, add
`--device-review-waiver '<exact owner authorization>'` to the closed-test
supersession command. The successor retains the existing contract and historical
acceptance, records a source-bound waiver with current player experience
`unknown`, and still requires the current delta review, independent candidate
review/full check, signing, and Android runtime qualification. This exception
does not cover new apps, core-mechanic approval, or contract changes.
The same option can record this authority after a material successor has
already been allocated, without allocating another version. Later retries may
omit the option and reuse the recorded waiver.

Supersession records the requested source independently of the version bump.
An identical retry reuses the allocated successor without consulting Play or
increasing the version again. A new revision gets a patch successor and a code
above the live inventory; a partially qualified successor must be resumed or
explicitly resolved before allocating another. Freeze the final version and
source once, build the catalogue web/APK/AAB from that snapshot, and transport
that exact signed AAB to Play. Reuse each valid artifact and qualification
receipt on retry. Catalogue readback accepts either an enabled publication
action or an exact, already-completed Play publication with matching source,
version, package, track, and AAB checksum.

A core-mechanic change deliberately invalidates the earlier product approval.
The development workflow records its goal-scoped owner approval and implements,
previews, and verifies the revision before allocating a new Play version. Once
delivery is the active target and the revision is clean and committed, create
the monotonic successor from the delivered candidate baseline, then import that
exact approval into the successor:

```bash
./tool/gf release supersede <game> \
  --core-mechanic-change '<single-line evidence-based reason>'
./tool/gf release decision-import <game> \
  --workflow-evidence /absolute/path/to/goal-scoped-decision.json
```

This read-only Play reconciliation selects `max(live codes)+1`, preserves the
historical release and a `supersededFrom` audit pointer, and opens the successor
at `DESIGN_PENDING`. It makes the automation contract inactive, restores
`publishing_eligible: false`, and clears prior design/prototype/disposition,
candidate, track, generated-APK, and Console-readiness evidence. Unchanged Play
app/bootstrap and app-signing identity plus the configured tester group remain
available; creating the app, observing bootstrap, or provisioning signing is not
repeated. The already revised owner-reviewable proposal must remain
`VALID_CURRENT`; the import converts its still-current goal-scoped decision into
a normal successor-bound core-design receipt. The already-current implementation
is not repeated; the agent performs only successor binding/import, independent
Android review and owner acceptance, and the candidate proof made stale by the
new mechanic. The command itself performs no Play mutation.

## Evidence and repository ownership

- Revalidate volatile Play/Android requirements from current official sources
  when the related doctor or mutation runs; do not encode changing tester,
  policy, or rollout facts as timeless CLI constants.
- Record commit, version/build number, source/archive and artifact SHA-256,
  upload/app-signing certificate references, device/API/page size, contract
  SHA-256 and schema version, external configuration date, and meaningful
  logs/screenshots.
- Android is the required product and release target. A same-source web build
  and private browser preview are required for early concept/feedback
  validation whenever the interaction is browser-representable, but they are
  not Android release-qualification gates. Linux builds remain optional
  diagnostics. A web-only failure blocks Android delivery only when it exposes
  a shared-code defect.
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
- Do not create Markdown release logs or checklist instances. A legacy
  `release-execution.md` may remain only when immutable pre-refactor evidence
  references it; treat it as opaque historical input, never workflow authority.
  Machine-readable `release-state.json` owns current state, authority, candidate
  identity, human assistance, and external wait. README files describe stable
  behavior, not volatile release status.
- `./tool/gf check-game <game>` is the prototype and iteration proof for only
  the selected game's source, manifest, dependency lock, formatting, analysis,
  and tests. It excludes unrelated factory release fixtures.
- `./tool/gf check <game>` is the canonical candidate exact-source proof: it runs all offline
  shell/tooling suites on the NAS before the selected game's Flutter checks on
  Kubernetes. Run it once through candidate review and reuse its content-bound
  receipt during release advance. `./tool/gf tooling-test` is the focused
  tooling-only diagnostic. The evidence-equivalent composite route above
  permits reuse of unchanged tooling checks; it does not omit game checks,
  independent review, artifact qualification, or evidence freshness validation.
