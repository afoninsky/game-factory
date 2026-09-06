# P1.0 seeded expedition — design handoff

Superseded as the next task on 2026-09-06: the owner now requests a hidden
[mechanics test stand](../design/mechanics-test-stand.md) and approach agreement
before implementation. This document and the expedition contract remain
historical, unapproved proposals. Its workflow was stopped; use
[the current continuation](continuation.md) for routing.

Date: 2026-09-06. The requested design task is complete when the canonical
proposal and acceptance checks are reviewable and their knowledge bindings
verify. Gameplay implementation is a subsequent task, not part of this request.

## Resume and authority

- Canonical proposal: [seeded-expedition locator](../design/seeded-expedition.md),
  note ID `games-factory:arcane-frontier:seeded-expedition`. It owns all mutable
  product rules, values, acceptance checks A1–A10 and GO/PIVOT/KILL criteria.
- Foundations: [continuation](continuation.md) and its canonical Obsidian notes.
  The user explicitly requested preserving accepted decisions and skipping the
  requirements interview. The proposal distinguishes new defaults from those
  decisions and from historical P0.3 evidence.
- Worktree: `/home/codex/projects/games-factory-arcane-frontier-p1`, bound to
  `arcane-frontier`; branch `codex/arcane-frontier-seeded-expedition`, created
  from main `169e7af9a18d7aaf2ff39d5329c3ef0274021f2c`.
- Workflow: `arcane-frontier-5341a5db20c83b99`; core-mechanic assessment. The CLI
  has no proposal-only target, so `design-approved` is the nearest durable
  target. Leave it at `HUMAN_DECISION` with the proposal hash bound; this does
  not mean the requested design task is unfinished or that approval was given.
- Resume condition: explicit owner acceptance of the exact current proposal,
  then a bounded implementation request. Record the decision against its note
  ID. Do not infer approval from this document or the earlier P0.3 decisions.

No source, assets, dependency, version, release state or hosted artifact changes
belong to this design task. No Play, commercial design or remote Git action is
authorized. The historical missing 0.1.2 release-state warning remains expected
for private preview scope; do not manufacture a release contract to silence it.

## Technical work packages after acceptance

Implement vertically; each package must preserve the same saved-step semantics.
Prefer an expedition domain alongside the laboratory until the shared rule seam
is proved. Avoid changing the laboratory's serialized enum/distance behavior to
make expedition features fit.

| Package | Existing seam to inspect/extend | First distinguishing proof |
| --- | --- | --- |
| World identity and generation | Plain Dart under `lib/game/`; `fixtures.dart` stays the authored study source. Specify portable RNG/test vectors, canonical ordering, generator/content version, initial snapshot and persistent object IDs. | A1–A2 deterministic initial state, construction witnesses through the actual resolver, bounded fallback. |
| Prop and mechanism resolution | `laboratory.dart` owns current phase/corner/Force rules. Reuse or narrowly extract those rules while keeping old reference traces unchanged. Props must participate in occupancy, corner and movement conflict checks, not only rendering. | A3 same-step push/drain/hazard cases plus existing cardinal/diagonal tests. |
| Enemy intentions | Extend explicit state and intent selection in the expedition model; no render-loop AI. Store perception, home/territory, last-seen memory, phase and locked attack cells. | A4 force interruption, locked attacks, simultaneous lethality and storage-order independence. |
| Refuge, findings and quest predicates | Separate durable character/world progress from practice studies. Events and object IDs drive rewards; UI never creates completion by itself. | A5 prior-discovery completion, exact-once banking and recovery. |
| Atomic session and compatibility | `session.dart`, `platform/`, `web/field_atlas.js`, Android `MainActivity.kt`. Extend the existing save-before-acknowledgement and ambiguous-write reconciliation to the whole expedition envelope. | A8 cold restore and fault injection at transitions, old slots unchanged, no saved routes. |
| Mobile experience and evidence | `field_controller.dart`, `pathfinding.dart`, `lab_game.dart`, `lab_screen.dart`. Existing world gestures and semantic actions remain authoritative; integrate new Interact target and threat/prop changes with route cancellation. | A9 touch/semantic journeys and readable tells, then A6–A7 policy comparison and A10 regression/independent review. |

Name the new web slot/lock and Android file explicitly during implementation;
bind their validators to an expedition envelope version. Keep a laboratory
payload isolated so P0.3 imports cannot grant field discoveries or rewards.
Persist the initial materialized map plus current changes instead of rebuilding
an old world with a later generator. Keep artifacts/logs out of the vault.

Use the pinned Flutter/Flame toolchain and `./tool/gf` Kubernetes runner.
Distinguishing game tests and analysis come first; no signing/Play/full candidate
suite during iteration. Before a private prototype handoff, run scoped prototype
verification, same-source preview, independent affected-surface review, Android
build and canonical host-qualified device checks required by the contract.
Never use `pumpAndSettle` on live Flame or compile on the NAS as fallback.

## Verification record for this design task

Evidence class: source inspection and agent design review. No P1 executable
simulation, runtime test or player observation is claimed. Inspecting P0 source
identified the existing fixed fixture resolver, six-spell practice kit, terminal
sample-loss handling and save format as seams that need deliberate expedition
extensions; none already implement this contract.

Review checks cover stable accepted foundations, two distinct quest solution
witness requirements, resource costs, fixed enemy intentions, persistent defeat/
return/reseed consequences, safe generation failure, legacy save isolation and
future acceptance coverage. Concrete balance, session length and enjoyment stay
unknown until implementation and observation.

Run `./tool/gf knowledge verify arcane-frontier --json`, Markdown/link checks and
`git diff --check` for this document change. Do not run or relabel the historical
61 tests as P1 validation. Retain P0.3 artifact bindings as historical evidence.

Completed design verification on 2026-09-06: knowledge was `VALID_CURRENT` in
the bound worktree (10 documents) and main (9 historical documents); 33 local/
wiki links across six documents resolved; A1–A10 appeared once in order; and
`git diff --check` passed. Repository changes are four game Markdown files only.
Existing canonical notes remain unchanged; the new note is the sole owner of
the proposal. The workflow binds body SHA-256
`78fce1b2a55d416c2121811532a37b5ac5049fc945419151f2c1c89d14be45fc`
at `ASSESSED` / `HUMAN_DECISION`, with no decision or implementation receipt.
Gameplay tests, builds and runtime probes were not run for this design-only task.

The next preview version is expected to be 0.1.3+4; that version was absent from
the game's tracked manifest/release material during this design pass. Recheck
the catalogue and repository when publishing a changed playable revision; this
task neither reserves nor allocates a version.
