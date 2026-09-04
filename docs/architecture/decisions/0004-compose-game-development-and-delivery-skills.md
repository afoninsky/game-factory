# ADR 0004: Compose game development and delivery skills behind one goal router

- Status: accepted
- Date: 2026-09-04

## Context

The previous operating model expressed game creation, iterative product work,
Android acceptance, and Google Play delivery as one large runbook. It made
release stages visible to callers, mixed iterative and monotonic state, and made
bounded improvements look like partial reruns of a new-game pipeline.

This decision is based on three evidence sources.

### Observed delivery-session evidence

In `codex://threads/01a06281-9136-7242-8a3a-b616f16e1bba`, the request named a
Program Pulse release but the work was predominantly iterative game development:
the mechanic and presentation changed repeatedly, at least 23 full `gf check`
runs and 18 Android builds were invoked, and the release never advanced. This
shows that the old entry label did not match the actual iterative job and that
candidate-grade checks were used inside an exploration loop.

In `codex://threads/01a068e0-82b8-7c03-b36d-653443c9ac1a`, moving an already
frozen product to closed testing took about 6 hours 27 minutes of active work,
29 commits, at least 13 release/runtime corrections, six or more runtime
attempts, and seven `release advance` invocations. The final release succeeded,
but delivery work exceeded the observed game-design and implementation time.
The recurring corrections were concentrated in release-state, runtime,
artifact, and Play orchestration rather than game design.

These counts describe the inspected sessions; they are not portfolio-wide
performance measurements.

### Observed repository evidence

- Host-side `gf check` always ran every repository tooling shell suite before
  dispatching the selected game's manifest, dependency, formatting, analysis,
  and tests to Kubernetes. This is appropriate once per candidate but
  disproportionate for ordinary development iterations.
- The release implementation already contains a direct candidate-to-Alpha
  closed-track plan and resumable `release advance` path. Documentation still
  described it as an implementation gap.
- The release schema required a completed internal track and verified
  Play-generated APKs for every `CLOSED_TEST_STARTED` record, while the active
  validator accepted the direct path's `internalTrack: pending` and absent
  `generatedApks`. The schema contradicted implemented state.
- Kubernetes could build and return a content-addressed Flutter web artifact,
  but the repository had no managed host preview interface. New-game templates
  and Program Pulse also lacked web wrappers.
- Active Obsidian runbooks still described internal-first delivery. Selected
  game briefs were mutable repository Markdown rather than being placed with
  other owner-reviewable high-level material.
- `tool/gf-release`, `tool/gf`, signer, and Google helpers already provide deep
  infrastructure boundaries. Replacing those proven primitives in this
  refactor would increase risk without improving the caller interface.

### Confirmed requirements, not observations

The owner confirmed that broad create/build work defaults to continued progress
through closed testing, while bounded improvements default to a verified
playable revision. The owner also confirmed browser-first feedback from the
same Flutter/Flame source, private Docker hosting on the agent host, Obsidian-
first high-level Markdown with filesystem fallback, a clean break from legacy
workflow compatibility, and closed testing as the current delivery terminal.
These are product decisions, not conclusions inferred from the sessions.

## Decision drivers

- A caller should name an outcome, not manually choose lifecycle stages.
- Iterative product work and monotonic release work need separate state domains.
- Feedback and mechanic changes must invalidate only their dependency closure.
- The common path must be deep while development, preview, knowledge, and
  delivery remain separately composable behind one entry contract.
- Existing craft skills and release primitives should remain authoritative.
- State must survive tasks, linked worktrees, and crashes without duplicating
  mutable Markdown state.

## Alternatives considered

### One public skill with private modules

This provides the smallest caller interface and strongest information hiding.
It was rejected because separate skill contexts let the router load only the
affected responsibility and keep later release work out of an iterative product
loop. The workers remain composable implementation units, not ordinary caller
entrypoints.

### Two public routers and many stage workers

Separate development and delivery routers make their conceptual split visible,
and many narrow workers maximize local specialization. It was rejected because
callers would again need to choose among a large stage menu, routing contracts
would dominate the useful work, and the suite would resemble the runbook it
replaces.

### One public outcome router with four focused workers

This keeps the common interface small while exposing the four responsibilities
that have genuinely different dependencies and reusable outcomes. The state and
evidence vocabulary is shared rather than copied. This alternative was chosen.

## Decision

Create these skills:

| Skill | Responsibility | Completion |
| --- | --- | --- |
| `games-factory` | Normalize goal, inspect/resume durable state, route workers, reuse evidence, and stop correctly. | Requested outcome is durably proven or one exact pause/block is recorded. |
| `games-factory-development` | Design, implement, test, improve, and validate the shared-source game; prepare an accepted-game handoff. | Requested product outcome or valid delivery handoff exists. |
| `games-factory-preview` | Build the real Flutter source on Kubernetes and host the verified artifact privately through Docker. | Stable source-bound URL is healthy and interaction-smoked. |
| `games-factory-knowledge` | Store/reconcile only owner-reviewable high-level Markdown through Obsidian or fallback. | One stable note owner/hash exists or a conflict is explicit. |
| `games-factory-delivery` | Consume an accepted handoff and monotonically qualify/deliver one version to Alpha/closed. | Exact version, track, group, and live state are verified. |

Existing `game-design`, `product-design`, playtest, balance, invariants, input,
audio, game-feel, procedural, level, AI, coverage-audit, image generation, and
Obsidian skills retain their methods. Games Factory skills route them and do not
paraphrase their procedures.

`games-factory` is the ordinary entrypoint for every game outcome. Worker
descriptions accept only a router-selected `nextAction` or an explicit diagnosis
of that worker, preventing direct prompts from bypassing durable goal and
knowledge routing.

Delivery treats API coverage and human authority as separate concerns. Required
Console-only actions use the contract-bound authenticated browser route and are
agent-owned `AUTO_PENDING`; the owner supplies `HUMAN_ASSIST` only when the live
session requires authentication or account recovery.

The public interface is a durable goal:

```text
intent: create | improve | deliver
target: design-approved | web-feedback-ready | playable-verified |
        android-accepted | closed-test-delivered
```

Defaults are create/deliver to `closed-test-delivered`, improve to
`playable-verified`, and explicit preview to `web-feedback-ready`. Production is
unavailable.

Development is an iterative outcome graph. Delivery is monotonic per version.
Feedback, decisions, assistance, and external waits are run conditions rather
than invented lifecycle progress.

The only development-to-delivery seam is an immutable, content-addressed
accepted-game handoff receipt. It binds the exact `MVP_FROZEN` release state,
accepted source and design, independent review, Android acceptance when
required, quality evidence, identity/capability/audience/commercial contract,
runtime scenario, version, and closed-test target. Delivery consumes the
receipt after the mutable release-state file advances.

Evidence validity is based on named input facets and upstream hashes. A changed
facet invalidates only its downstream dependency closure. A documentation-only
commit need not invalidate a product conclusion whose named product-source
manifest is unchanged. Release candidates remain bound to one exact clean
source snapshot and are reused only when the candidate validator accepts that
snapshot. Safety-critical package, version, artifact, signer, contract, track,
tester-group, or external-state drift still fails closed.

## Dependency seams

- In-process: goal routing, change classification, evidence dependency rules,
  and state derivation.
- Local substitutable: Obsidian Markdown, its vault-outage-only filesystem
  fallback, and Docker preview hosting.
- Remote owned: Kubernetes build/analyze/test execution and the configured
  Android device.
- True external: human decisions/assistance, real players/testers, and Google
  Play state.

The workflow journal stores only resumable goal state under the shared Git
coordination directory. Product decisions and release facts remain committed
receipts/state. High-level Markdown has one mutable body in Obsidian or its
outage fallback; repository design files are strict locators, not duplicated
summaries. A read-only verifier resolves those locators by stable note ID and
body hash. Direct semantic edits must be classified and their affected evidence
invalidated before the synchronization base advances or product work resumes.

## Consequences

- A broad game request has one entrypoint and can continue end to end without
  requiring the caller to learn release stages.
- A presentation, balance, minor-mechanic, or core-mechanic request can start at
  the affected conclusion and stop without replaying unrelated work.
- Same-source web proof is slower than disposable HTML but prevents prototype
  drift and makes early feedback much faster than APK delivery.
- Four workers require disciplined typed handoffs, but make preview, knowledge,
  and delivery reusable at the affected point of any routed goal.
- Dependency-based evidence takes more bookkeeping than commit-wide
  invalidation and should be introduced through receipts as affected tooling is
  touched, not through a second monolithic migration.
- Old release records remain historical evidence. New orchestration does not
  interpret legacy internal-first states as required workflow stages.
- Post-delivery package, price, audience/market, SDK/data/permission, and wider-
  distribution migrations are recognized and stopped for exact authority. This
  refactor does not hide their distinct irreversible Play semantics behind a
  generic contract successor.

## Verification

The router evaluation suite covers a new game through closed testing, an early
core pivot, presentation-only feedback, a minor mechanic change, a core
mechanic release, a subsequent release, `HUMAN_ASSIST`, and an unchanged-
evidence retry. Delivery-specific cases cover authentication, missing browser
tooling, non-delegable legal authority, and ambiguous mutation recovery.
Tool-level workflow tests exercise the same route decisions without Play
mutation. Preview, knowledge verification, immutable handoff, and release schema
behavior have focused isolated tests.
