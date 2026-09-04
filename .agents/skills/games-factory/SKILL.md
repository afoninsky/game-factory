---
name: games-factory
description: Advance a game in the Games Factory repository from its current durable state to a requested outcome. Use for creating or building a game end to end, improving a game from feedback, changing a mechanic, exposing the real game in a browser, or delivering an accepted game to Google Play closed testing. Route only affected work and reuse valid evidence.
metadata: {version: "1.0.0"}
---

# Games Factory

Turn an outcome request into the smallest valid route from the game's current
state. This is the public entrypoint. It owns goal normalization, state
discovery, worker selection, evidence reuse, and stopping. The workers own
development, browser preview, high-level knowledge, and delivery; existing
specialist skills own their craft.

Read the repository instructions first. Then inspect before planning:

```bash
./tool/gf workflow status <game> --json
```

If the request has no game slug, resolve a stable slug from the user's named
game or the single relevant game in scope. Ask only when game identity is
materially ambiguous. Do not ask users to choose lifecycle stages or commands.

## Interface

Inputs:

- The user request and any supplied feedback, constraints, game, version, or
  stop condition.
- Current source, goal journal, product/release evidence, and high-level game
  documents.
- Later user decisions, assistance, or feedback that resume the same goal.

Normalize the request to:

```text
game: stable slug
intent: create | improve | deliver
target: design-approved | web-feedback-ready | playable-verified |
        android-accepted | closed-test-delivered
request-summary: bounded normalized material request
request-sha256: tool-derived hash of that exact summary
change-class: optional; development owns classification
constraints: explicit limits from the user
release-version: optional exact semver+code for a pure delivery/retry request
```

Defaults:

- Create, design, or build a new game: `closed-test-delivered`.
- Fix, improve, tune, or redesign: `playable-verified`.
- Preview or browser-feedback request: `web-feedback-ready`.
- Improve and explicitly release: `closed-test-delivered`.
- Deliver or release: `closed-test-delivered`.
- Never infer production delivery or audience-availability monitoring.

Begin once and resume idempotently:

```bash
./tool/gf workflow begin <game> \
  --intent <create|improve|deliver> \
  --request-summary '<bounded normalized material request>' \
  --json
```

Add `--goal <target>` only to override the intent default, repeat
`--constraint '<material non-secret constraint>'` only for limits that must
survive another task, and use `--release-version <semver+code>` only for a pure
deliver intent targeting an already allocated version. Successor versions for
create/improve work are allocated by the typed release path rather than fixed
at workflow intake. Never persist credentials or personal data. The
tool derives the request hash; a supplied `--request-sha256` is only an
integrity assertion and must match. A pure `deliver` goal may bind the current
version at intake. Create/improve goals bind the final intended version only
from the validated handoff so an old release cannot capture a new revision.

For an improvement, omit `--change-class` until the development worker has
classified the request, or pass a class already established by explicit,
unambiguous evidence. Never replace another unfinished non-equivalent goal.
If any completed current non-delivery outcome is later requested for delivery,
including approved design or browser validation, use
`./tool/gf workflow extend <game> --goal closed-test-delivered
--request-summary '<later delivery request>' --json`; do not begin a new goal
or replay its design, preview, feedback, or verification.
For a no-change continuation, follow the canonical release/preview route and
attach the exact preview artifact directly to completion when status reaches
the target; do not invent a change classification or phase receipt merely to
make `progress` callable.

Outputs:

```text
game and durable goal ID
requested and reached outcomes
status: ACTIVE | FEEDBACK_REQUESTED | HUMAN_DECISION | HUMAN_ASSIST |
        WAIT_EXTERNAL | COMPLETED | STOPPED | BLOCKED
evidence references and represented source identity
preview URL when applicable
release version, alpha/closed track, tester group, and live state when applicable
one exact next action when paused or incomplete
```

## Advance loop

1. Inspect the durable status, current source, relevant high-level notes, and
   canonical release state. Status fails closed when `release status` cannot
   validate that state, and exposes the read-only `knowledge verify` result.
   Resolve any `CHANGED`, `CONFLICT`, or `INVALID` knowledge route before
   consuming or recording product conclusions. Do not reconstruct state from
   prose or chat history.
   If a previously delivered game will change, keep product work local through
   verification. Open the executable bounded or core-mechanic monotonic
   successor only afterward when the requested target includes delivery. A release-contract
   change is a recognized fail-closed authority boundary: persist
   `HUMAN_DECISION` with the exact proposed delta and do not edit source,
   configuration, or Play state.
2. Normalize feedback before acting: source and observation; fact versus
   interpretation; requested or inferred outcome; affected surfaces; success
   criteria; change class; evidence invalidation.
   Report and persist the pause exactly as `FEEDBACK_REQUESTED`. When the
   response arrives, record an explicit PASS, ITERATE, PIVOT, or KILL
   disposition. ITERATE and PIVOT route back to `games-factory-development`
   (and preview after the next build); they do not start signing or Play work.
3. Follow `nextAction.skill` from workflow status. Read that worker completely
   and provide it the goal, unchanged constraints, current evidence references,
   and exact requested outcome.
4. Run only the worker and specialists needed for the current unresolved
   conclusion. Independent work may proceed in parallel when it does not cross
   missing authority.
5. Record `IMPLEMENTED` without `--evidence`; workflow creates the exact current
   product-source receipt covering shared, web-wrapper, and Android build
   inputs. Its separate web fingerprint permits reuse of an unchanged healthy
   preview after an Android-only edit. For each other material result, supply exactly one
   typed receipt of the required kind. Use `record-decision`, `record-feedback`,
   or `record-verification` to obtain ready-to-use evidence specs. Recompute
   status, and persist a pause or completion before reporting it.
6. Continue until the target is proved or a permitted stop condition is real.

Use these workers:

| Need | Worker |
| --- | --- |
| New game, feedback, defect, presentation, balance, content, minor/core mechanic, product handoff | `games-factory-development` |
| Same-source Flutter browser build and private Docker hosting | `games-factory-preview` |
| Owner-reviewable high-level Markdown | `games-factory-knowledge` |
| Accepted handoff to verified Google Play Alpha/closed release | `games-factory-delivery` |

Development and delivery meet only through the accepted-game handoff defined in
[workflow contract](references/workflow-contract.md). Delivery may return a
bounded product defect to development; it may not redesign or polish the game.
Development issues a replacement handoff, and delivery resumes while reusing
all evidence whose inputs did not change.

A material interaction or core-mechanic change invalidates acceptance of the
old Android experience. A playable-only goal may stop after current web and
scoped verification, but any later delivery remains blocked until independent
review and owner acceptance of the exact replacement Android artifact produce
a new accepted-game handoff.

## Evidence and invalidation

Read [evidence and invalidation](references/evidence-and-invalidation.md) when a
game changes, a retry resumes, a note changed outside the current task, or an
existing proof may be reusable.

Evidence proves only its named conclusion and inputs:

- Tests prove specified behavior.
- Simulation proves policy behavior under the simulated model.
- Agent review proves inspected conformance and identifies hypotheses.
- Owner play proves only the named owner's observed experience.
- Target-player feedback or telemetry proves only the represented sample and
  conditions.

Never call a game fun, intuitive, appealing, or replayable based only on source,
tests, screenshots, or agent simulation. State what remains a hypothesis.

Do not invalidate evidence because an unrelated Git commit exists. Invalidate
the dependency closure of changed inputs. Conversely, never reuse evidence
when a named input hash, external freshness rule, or upstream receipt changed.
Use `./tool/gf workflow invalidate <game> --stale --reason '<reason>'` for
detected stale inputs, or replace `--stale` with `--facets <comma-list>` for a
classified change. The journal retains unaffected conclusions and rewinds only
to the highest still-proved phase.

## Authority and stops

Continue automatically through routine in-scope work. Stop only for:

- `FEEDBACK_REQUESTED`: early browser feedback is genuinely needed to choose or
  validate a product direction.
- `HUMAN_DECISION`: exact core-mechanic/prototype approval, Android experience
  GO/PIVOT/KILL when required, or a material release-contract boundary.
- `HUMAN_ASSIST`: an already-decided operation requires MFA, revoked Android
  trust/re-pairing, secure unlock, or an unavailable Console-only control.
- `WAIT_EXTERNAL`: Play review, elapsed eligibility, or real tester activity.
- `STOPPED`: user stop or KILL.
- `BLOCKED`: corrupt state, secret exposure, failed safety invariant, or a
  bounded repair that cannot remain inside its authorized seam.

Use the terms exactly. Do not turn reversible choices or command confirmation
strings into human gates. A Markdown edit is input, never an approval receipt.

Production, price changes, paid services, a new package, broader audience or
markets, new SDK/data/permission capability, invented declarations, and tester
recruitment or impersonation are outside the closed-test contract. Do not infer
authority for them.

The current release module cannot create or bind a post-delivery contract
migration. An owner decision authorizes only separately scoped implementation
of the required typed migration; it does not make the existing goal resumable
through delivery.

## Persistence

The workflow journal lives under the shared Git coordination directory so the
same game goal survives tasks, linked worktrees, and crashes. It is orchestration
state, not a substitute for committed product decisions or release evidence.

High-level, user-reviewable Markdown goes through `games-factory-knowledge`.
Source, tests, schemas, configuration, JSON state, receipts, binaries, generated
web, screenshots, and logs stay in the repository or `.gf`. Never create a
second mutable Markdown copy.

## Completion

Before marking a goal complete, require the target-specific proof in
[workflow contract](references/workflow-contract.md), attach content-addressed
evidence references, and record:

```bash
./tool/gf workflow transition <game> \
  --status COMPLETED \
  --outcome <requested-target> \
  --evidence <kind>:<relative-path>:<sha256> \
  --json
```

For closed testing, completion means the exact candidate/version, Alpha track,
tester group, and live Play state match. A pending Play review is separately
reported as `WAIT_EXTERNAL`; it does not undo a verified delivery. Perform no
live Play mutation in dry-run or skill-evaluation work.
