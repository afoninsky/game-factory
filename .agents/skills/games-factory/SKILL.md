---
name: games-factory
description: State-led entrypoint for Games Factory outcomes. Use for game development, previews, test APKs, catalogue deployment, and Google Play releases. Resume from durable evidence and route only affected work.
metadata: {version: "1.3.0"}
---

# Games Factory

Advance one game from its durable state to the user's outcome. This is the
ordinary entrypoint; its state-led routing keeps agents from replaying finished
work or turning delivery into another design cycle.

For creation and broad experience work, carry the repository's colorful,
tactile mobile quality mandate into the goal even if the prompt omits design
detail. Read `docs/development/mobile-experience-quality.md` with the development
worker. A working build proves execution, not experience quality. Keep narrow
fixes and unchanged approved transport scoped to their existing contracts.

Read repository instructions, then resolve the game. For an existing game, use
its slug. For a new unnamed concept, derive a neutral working slug from the
seed; this locates work and does not decide the public name. Ask only when the
identity collides with or could refer to more than one game.

## Establish the goal

For **deploy/publish to the catalogue**, first follow
[catalogue deployment](references/catalogue-deployment.md). It selects the
intended game worktree, handles tooling freshness, and uses the catalogue target.
An unchanged approved candidate goes straight to publication; a broad workflow
status scan is unnecessary for that path. Return here only if qualification of
a changed revision needs a development worker.

Inspect an existing goal with:

```bash
./tool/gf workflow status <game> --json
```

If no equivalent goal exists, begin one with the bounded request and durable
constraints:

```bash
./tool/gf workflow begin <game> \
  --intent <create|improve|deliver> \
  --request-summary '<material outcome>' --json
```

When the user explicitly requests a route or deployment smoke test and authorizes delegated continuation, add `--validation-mode workflow-smoke`. This removes the intermediate browser-feedback requirement for core work while preserving mechanic approval, implementation, verification, runtime-scenario, Android, and release transitions. It grants no player evidence: comprehension, fun, replay pull, and retention remain `unknown` unless someone actually observes them. Never infer this mode from urgency alone.

When the user explicitly delegates selection of the mechanic and prototype for
a local target through `playable-verified`, retain the exact authorization with
`workflow delegate-development <game> --authorization-text '<exact text>'` on
the active pre-evidence goal. This is a normal-mode, goal-bound authority for an
agent core-design decision and omission of the intermediate browser-feedback
gate. It grants no player evidence, Android disposition, release contract, or
external mutation authority. Do not use it for a farther target or infer it
from general requests for autonomy.

Use these default targets unless the user sets a nearer stop:

| Intent | Target |
| --- | --- |
| New game | `closed-test-delivered` |
| Bug, feedback, tuning, or mechanic change | `playable-verified` |
| Browser prototype or early feedback | `web-feedback-ready` |
| Test APK on the configured phone | `android-accepted` |
| Release to Google Play testers | `closed-test-delivered` |
| Deploy to the private catalogue | `catalogue-published` |

Extend a completed development goal when the same accepted revision is later
requested for delivery. Preserve the original request; successor versions for
changed games are allocated only after the changed revision is verified.

Bind "publish the new build/design" to the requested revision in its existing
worktree. `begin --intent deliver` and `extend` retain its product fingerprint
in the shared workflow journal. A delivered version is the baseline for a new
successor, not the release target. Use `--release-version` only when the owner
explicitly requests that already-allocated version. Never switch to an older
qualified candidate to avoid a missing transition. Catalogue and Play transport
check this binding before external access.

After verification, allocate the closed-test successor once with `release
supersede --closed-test-update`. Repeating the same reason, facets, revision,
and optional device-review waiver reuses that successor without another Play
inventory request. Resume its missing qualification or transport steps.

## State-led route

Treat `workflow status` as the control plane. Its `nextAction.skill` selects
one worker:

| Unresolved outcome | Worker |
| --- | --- |
| Design, implementation, feedback, bug, presentation, balance, content, Android acceptance, or handoff | `games-factory-development` |
| Same-source browser build and private hosting | `games-factory-preview` |
| Owner-reviewable high-level Markdown | `games-factory-knowledge` |
| Accepted handoff through Google Play Alpha/closed readback | `games-factory-delivery` |

Give the worker the goal ID, unchanged constraints, requested target, current
evidence, and the exact unresolved conclusion. The worker may invoke craft
skills for its affected surfaces. A direct request for a worker capability
still starts here unless the user is explicitly diagnosing that worker.
Read each selected worker or craft skill once per task and retain its contract;
re-read only when routing selects a different skill, the file changed, or a
specific referenced section is needed. A status-loop iteration alone is not a
reason to reload the same instructions.

The `publish-catalogue` action runs the operation in the catalogue deployment
reference and completes only the `catalogue-published` target.

After each result:

1. Record its typed evidence or exact pause in the workflow journal.
2. Recompute status.
3. Continue from the new `nextAction` until the target is proved or the named
   stop is real.

This loop is composable because evidence is conclusion- and input-bound. A
change invalidates only its dependency closure; an identical retry resumes at
the failed transaction or readback. Read
[evidence and invalidation](references/evidence-and-invalidation.md) whenever
source, high-level notes, external facts, or reusable proof changed.

## Evidence and authority

Repository state and content-addressed receipts outrank chat history. Resolve
`CHANGED`, `CONFLICT`, or `INVALID` knowledge before consuming product
conclusions. Distinguish tested, simulated, agent-reviewed, owner-played, and
target-player evidence; only the last two can support claims about observed
player experience.

Keep authorization separate from observation. A user may authorize continuation or later approvals without claiming to have played. Record that scope as workflow authority; record owner-played or target-player evidence only from the actual question, response or observed behavior, artifact, and resulting decision. Ask for browser feedback only when its answer can change the route. Where the same material experience question can be answered during Android review, combine it with the GO/PIVOT/KILL disposition instead of creating a second approval request.

For an in-contract closed-test update, an explicit instruction to release the
revision without another physical-device review is supported by
`release supersede --closed-test-update ... --device-review-waiver '<exact owner text>'`.
It preserves historical acceptance as historical evidence and records current
player experience as unknown. It does not remove delta/candidate review,
tests, signing, or Android runtime qualification. Do not infer a waiver from
urgency or apply it to a first release, core-mechanic approval, or contract change.
The same option can record the waiver on an already-allocated material update;
it preserves that successor version. Subsequent retries reuse the recorded authority.

Use pause labels as contracts:

- `FEEDBACK_REQUESTED`: a focused browser or device observation is needed.
- `HUMAN_DECISION`: the core mechanic, Android GO/PIVOT/KILL, or a new material
  release boundary requires owner authority.
- `HUMAN_ASSIST`: authentication, MFA, account recovery, revoked ADB trust, or
  secure unlock is needed. Console form operation remains agent-owned.
- `WAIT_EXTERNAL`: Play, testers, or elapsed time controls the outcome.
- `STOPPED`: the user stopped or killed the goal.
- `BLOCKED`: state or safety is invalid and no bounded repair remains.

Production, pricing, package, audience/market, and SDK/data/permission expansion
are outside the closed-testing contract. Preserve the exact proposed delta as
`HUMAN_DECISION`; existing tooling does not imply a contract migration.

High-level owner-editable Markdown goes through `games-factory-knowledge`.
Source, machine state, technical ADRs, receipts, binaries, captures, generated
web, and logs remain in the repository or `.gf`.

## Completion

Read [workflow contract](references/workflow-contract.md) before accepting a
worker result at a target boundary. Complete the goal only when every required
conclusion has current evidence and the workflow transition accepts those exact
receipts. Otherwise return one precise pause with its resume condition.

For closed testing, the exact candidate/version, Alpha track, tester group, and
live state must agree. Retain canonical release evidence before a worktree can
be archived. Play review or tester participation is `WAIT_EXTERNAL`, separate
from the delivered conclusion.
