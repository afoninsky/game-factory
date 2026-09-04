---
name: games-factory-delivery
description: Execute or resume an already-scoped accepted Games Factory handoff to Google Play closed testing. Use when routed by games-factory or when the user explicitly asks to operate or diagnose this repository's delivery capability. Generic release, improvement, and subsequent-release requests enter through games-factory so durable goal and knowledge routing cannot be bypassed. This skill never owns game redesign or production publication.
---

# Games Factory Delivery

Move a completed, accepted game from its current release state to the intended
Google Play closed-test audience. Treat delivery as a monotonic, resumable
process. Inspect existing state and evidence before doing work so a retry or
subsequent release does not replay valid stages.

The repository's `AGENTS.md`,
`docs/development/release-workflow.md`, machine-readable release state, and
`./tool/gf` commands define the executable safety boundary. This skill chooses
and drives that boundary; it does not reproduce release implementation logic.

## Purpose and Boundary

Own the path from an accepted-game handoff through exact closed-track readback.
The default terminal outcome is `CLOSED_TEST_STARTED`.

Do not redesign gameplay, tune discretionary product behavior, or broaden the
approved package, audience, markets, commercial posture, capabilities, SDKs,
data, or permissions. Never publish to production. Route a real product defect
back as a bounded development change and resume delivery only after the repaired
handoff is valid.

Internal testing is an opt-in diagnostic for a concrete Play-delivery question.
It is not a lifecycle state to visit by default, a quality gate, or a
prerequisite for closed testing.

## Inputs

Require or discover:

- a game slug, its bound persistent worktree, and a requested terminal target;
- a `VALID_CURRENT` read-only knowledge observation; changed, conflicting, or
  invalid high-level notes return to `games-factory-knowledge` before delivery;
- the current `release status` and retained receipts;
- an accepted-game handoff containing the clean source baseline, approved
  design/player-experience contract, independent prototype review, exact
  owner-tested Android disposition, and stable release-runtime scenario;
- the active release contract: package/name, version, audience, tester group,
  free/paid posture, capability policy, allowed actions, and prohibitions; and
- the current Google, signer, runner, device/KVM, store-input, and Console
  readiness reported by repository diagnostics.

An explicit request to release does not manufacture missing product acceptance
or expand the contract. If the handoff is absent, stale, or invalidated by a
material product change, return to `games-factory-development` with the exact
missing proof instead of compensating inside delivery.

The handoff is not a second document format. It is the canonical
`games/<slug>/docs/releases/<version>/release-state.json` validated at
`MVP_FROZEN`, with its content-addressed decision/review evidence and the
workflow goal bound to the same version name/code. Recording `HANDOFF_READY`
creates an immutable, content-addressed accepted-game handoff receipt bound to
that exact `MVP_FROZEN` file and SHA-256. Discover the current state with
`release status`, consume the immutable receipt after state advances, and
reject a manual assertion that binds neither.

## Outputs

Produce:

- one immutable, independently reviewed and qualified candidate;
- its retained full-check, signing, build-provenance, and pre-upload runtime
  evidence;
- one validated closed-track Play transaction or an idempotently reconciled
  prior transaction;
- canonical state with exact live Alpha/closed version, status, tester group,
  and external wait; and
- a compact consumer handoff with the game, version name/code, candidate hash,
  track/status, tester group, tester opt-in URL, Console URL, and next external
  action.

If delivery cannot continue, output one precise `HUMAN_ASSIST`,
`HUMAN_DECISION`, `WAIT_EXTERNAL`, bounded development return, or bounded
tooling-repair return. Do not collapse these meanings into "blocked."

## Run from Current State

1. Run `./tool/gf knowledge verify <game> --json` and continue only when it
   reports `VALID_CURRENT`. Then read the game manifest, accepted handoff,
   current release state, and retained evidence with
   `./tool/gf release status <game>` before choosing an action.
2. Set the requested terminal target. Use `CLOSED_TEST_STARTED` when the user
   asks for delivery without naming an earlier stop.
3. Validate only the next state's dependencies. Reuse every immutable receipt
   whose bound source, contract, artifact, scenario, and external facts still
   match.
4. Run `./tool/gf release doctor <game> --profile closed-test` early. Execute
   independent `AUTO_WITHIN_CONTRACT` remediation concurrently where safe.
   Bundle unsupported Console actions or MFA into one exact `HUMAN_ASSIST`
   packet at the point of need.
5. Freeze candidate source once. Obtain the one independent candidate review,
   then run `./tool/gf verify <game> --profile candidate --review <receipt>`.
   This owns the one canonical full check for that candidate.
6. Run `./tool/gf release advance <game> --until closed-testing`. Let the
   orchestrator snapshot, sign/build one AAB, qualify that exact AAB with the
   retained runtime scenario, submit one validated Alpha/closed transaction,
   and read live state back. Do not insert an internal-track pass.
7. On retry, reconcile live state first and reuse matching source, review,
   build, runtime, listing, declaration, transaction-journal, and readback
   evidence. Rerun only the invalidated proof and its dependants.
8. Stop at `CLOSED_TEST_STARTED`. Report Play review or tester participation as
   `WAIT_EXTERNAL`; neither is a failed delivery.

If canonical closed-release state unexpectedly differs from an exact
goal-bound version, fail closed as `reconcile-release-version-drift`. Inspect
the journal and immutable release evidence and restore consistent state; never
allocate or mutate a different version merely to satisfy that recovery action.

Use `snapshot`, `android-bundle`, build-receipt validation, 16-KB runtime smoke,
`plan --track closed`, and `apply` only as the documented audit/recovery
primitives. They expose the same invariants as `release advance` and are not
extra gates for a healthy run.

## Subsequent Releases

Reuse unchanged app-level identity, signing, Console controls, listings,
declarations, tester group, and contract evidence. Reset only proofs downstream
of the changed inputs.

Keep product iteration in development first: classify, implement, preview when
useful, collect required feedback, and verify the current revision without
allocating a release version. Only when that revision is verified and the
active goal includes delivery should this worker create a monotonic successor.

For a bounded defect or accepted closed-test improvement that preserves the
mechanic and release contract, require targeted change evidence and a fresh
candidate proof, but do not reopen concept research, core-mechanic approval,
prototype acceptance, or unrelated store setup. Then use the repository's
closed-test supersession path:

Use the exact classified command rather than an untyped successor:

```bash
./tool/gf release supersede <game> \
  --closed-test-update '<reason>' \
  --change-class <defect-presentation|balance-content|minor-mechanic> \
  --facets <comma-list>
```

A core mechanic change first returns through development for focused approval,
implementation, same-source browser proof, and verification. If delivery
remains the goal, then create its successor with
`./tool/gf release supersede <game> --core-mechanic-change '<reason>'`, import
the already-recorded goal decision with
`./tool/gf release decision-import <game> --workflow-evidence <absolute-json>`,
and obtain Android acceptance against that successor-bound artifact; do not ask
the owner to approve the same mechanic again. A release-contract change returns
`HUMAN_DECISION` and remains fail-closed. Even after the owner chooses exact
values, do not resume delivery until separately implemented typed contract-
transition tooling has created and validated a successor handoff.

## Failure Routing

- Authentication, MFA, secure account access, or an unsupported Console-only
  control with already-approved values: emit one minimal `HUMAN_ASSIST` packet,
  then resume from state.
- Play review, tester action, elapsed eligibility, or another provider-owned
  wait after exact submission: record `WAIT_EXTERNAL` and finish delivery.
- A package, audience, market, price, production, SDK/data/permission, or other
  contract expansion: stop for a new exact `HUMAN_DECISION`; do not mutate.
- A product defect: identify the observation, affected behavior, change class,
  invalidated evidence, repair success criteria, and resume state; return that
  bounded contract to development.
- A release-pipeline defect: preserve the immutable candidate and its primary
  failure, repair only the isolated tooling lane with focused tests and a
  separate conventional commit, then resume. Stop instead if the repair would
  alter the candidate, safety contract, credential boundary, or broad release
  architecture.
- An uncertain Play mutation: do not retry blindly. Reconcile the action
  journal with live state and either record the already-applied exact result or
  retain the original failure plus reconciliation evidence.

## Completion Criteria

Delivery is complete only when:

- canonical state is `CLOSED_TEST_STARTED` for the intended version;
- the clean source, candidate review/full check, signed AAB, upload certificate,
  runtime scenario, contract, and artifact hashes agree;
- live Alpha/closed readback shows the exact completed release and contract-bound
  tester group;
- the Play mutation is validated, journaled, and reconciled;
- production and every unapproved scope remain untouched; and
- the consumer handoff distinguishes tester/Play waiting from agent work.

Do not wait for real tester participation, the closed-test eligibility period,
production access, or production publication unless a separate task explicitly
requests monitoring or a future production capability.
