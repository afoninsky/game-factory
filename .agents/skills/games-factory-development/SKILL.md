---
name: games-factory-development
description: Evidence-loop worker for an already-scoped Games Factory game revision. Use only when selected by games-factory's nextAction, or to diagnose this worker; ordinary creation, feedback, bug, and mechanic requests enter through games-factory.
metadata: {version: "1.2.0"}
---

# Games Factory Development

Turn a concept or bounded change into a polished revision whose affected
qualities are proved. The leading principle is an **evidence loop**: design,
implement, expose the real game early, learn, and invalidate only what changed.
This keeps improvement cheap without lowering the handoff bar.

## Contract

Accept a durable workflow goal, current source and tests, `VALID_CURRENT`
high-level knowledge, explicit constraints, normalized feedback, and reusable
evidence. Return the achieved conclusion with fingerprints and typed receipts,
or one exact pause and resume condition.

Own game design through Android acceptance and construction of an accepted-game
handoff. Delivery owns signing, Play configuration, AAB upload, tracks, and live
store readback. A release-contract change is reported as `HUMAN_DECISION`; it is
not implemented through the product loop.

## Bound the revision

Classify the request before mutation:

| Class | Meaning |
| --- | --- |
| `defect-presentation` | Intended rules remain; behavior or presentation is wrong |
| `balance-content` | Parameters, generated content, pacing, or onboarding changes |
| `minor-mechanic` | Rules change while the player promise and core loop remain |
| `core-mechanic` | Player promise, core loop, or defining interaction changes |
| `release-contract` | Identity, commercial, audience/market, or capability authority changes |

Record the observation, interpretation, desired outcome, affected facets,
success criteria, preserved behavior, and invalidated conclusions. Explicit
feedback authorizes its bounded request; unsolicited observations support a
recommendation until the owner chooses a direction. Use the safer class where
uncertainty changes approval or release authority.

For a previously delivered game, finish product iteration locally. Allocate a
monotonic release successor only after the revision is verified and the goal
still includes delivery. Bounded changes preserve unrelated concept and store
evidence; core changes reopen focused mechanic approval, web proof, and material
Android acceptance.

## Design evidence

Use `game-design` for new games and core changes. The approved brief needs:

- target player, play context, desired emotion, player promise, and coherent
  setting/visual direction;
- minimal rules, controls, challenge, result, retry, and first-minute clarity;
- expected session length, immediate replay driver, and sustainable variation;
- implementation and maintenance cost; and
- natural monetization boundaries that preserve player trust.

For new/core work and broad experience redesigns, apply
`docs/development/mobile-experience-quality.md`: resolve a rendered visual
target for the full mobile scene and its game-owned controls/secondary states,
purposeful touch grammar, and event feedback with the mechanic. Route
visual direction through `product-design`, and input/feel through their craft
skills while planning the first slice. These are default design responsibilities
even when the user's prompt contains no visual or UX adjectives. Include them
in the existing brief and decision; do not create another approval ceremony.

Research only uncertainty that can change the design: category conventions,
competitors, originality, naming, or commercial fit. Before game-specific
implementation, new/core work needs either a durable owner decision on the exact
mechanic, prototype boundary, and success/PIVOT/KILL criteria, or an agent
decision bound to explicit goal-scoped delegated-development authority. The
delegated form is limited to local work through `playable-verified` and carries
no player evidence, Android disposition, release contract, or external action.

When `nextAction.action` is `scaffold-game`, first resolve enough concept and
naming evidence to choose a viable proposed public name and permanent publisher-
prefix package. Then use the canonical game scaffold and inactive release-state
initialization from `docs/development/release-workflow.md`. The router's working
slug remains an internal locator; scaffolding creates no Play app or external
authority, and game-specific implementation still waits for mechanic approval.

Invoke craft skills only for affected questions: player experience, minimal
rules or mini-games, gameplay invariants, balance, playtest planning, product
design, assets, input, audio, feel, levels, procedural generation, AI,
codebase seams, or cross-surface coverage. `games-factory-knowledge` owns the
owner-reviewable Markdown seam; craft skills own its substance.

## Evidence loop

Build the smallest polished playable slice in production Flutter/Flame source:
one representative action, its expressive consequence, and satisfying retry at
the intended visual fidelity. Reduce systems and content before cutting that
experience. A diagnostic greybox can answer a rule question but cannot prove
appeal or be presented as the finished experience prototype. Keep
deterministic rules and state transitions in plain Dart with injected time and
randomness so gameplay truth is testable independently of rendering.

During iteration, run distinguishing tests, analysis, runtime inspection, and
review for the changed surfaces. Use `games-factory-preview` as soon as the
browser can answer a material question. It compiles the same source used for
Android and provides the quick owner/player feedback loop; a parallel HTML game
would test a different product.

Record feedback as observation plus provenance and PASS, ITERATE, PIVOT, or
KILL. ITERATE invalidates affected facets and returns to implementation; PIVOT
reopens only the direction it changes. Browser evidence cannot prove haptics,
Android lifecycle, device performance, platform services, or Play behavior.
Authorization to continue is not an observation of play. Bind human feedback to
the exact question, response or observed behavior, and artifact. If the active
goal uses `validationMode: workflow-smoke`, omit the intermediate browser
feedback gate and leave comprehension, appeal, replay pull, and retention
unknown unless they were actually observed.
If the active goal instead has a valid delegated-development authority receipt,
omit the same intermediate feedback gate while its target remains through
`playable-verified`; keep validation mode `normal` and the player-experience
claims unknown.

Implement visible input response and the signature reward with the first slice;
do not defer all feel until after a human is asked whether the game is appealing.
Browser audio can follow user activation; device-only haptics remain explicitly
unverified until Android. Once the model stabilizes, finish the affected
presentation, audio/haptics, accessibility, lifecycle/save/recovery, fallbacks, variation, deterministic
coverage, and independent review. The repository workflow commands in
`docs/development/game-workflow.md` define exact receipt and transition syntax;
advance a conclusion only after its evidence exists.

Give an independent reviewer a compact claim-to-evidence map rather than broad
dimension labels. Map every approved promise to its source, distinguishing test,
and runtime observation. For held input, inspect background/resume during the
hold and recovery plus semantic activation. For persistence, inspect a true
cold launch. For generated replay supply, inspect generated state and show which
reachable choice changes. At candidate review, rerun changed or previously
unsupported claims and retain the unaffected rows.

## Quality bar

A verified revision demonstrates, in proportion to its change:

- clear launch–play–result–retry behavior and readable controls/consequences;
- meaningful decisions where skilled play beats idle, mash, hold, spam, and
  safe-wait policies;
- replay supply through mastery, consequential choices, recombination, or
  score/efficiency improvement;
- coherent, distinctive visual feedback and applicable audio/haptics;
- adaptive layout, touch/input correctness, accessibility, lifecycle and
  persistence behavior, and explicit fallbacks; and
- deterministic rule tests, changed-surface integration evidence, real runtime
  inspection, and independent review.

Before a new or broadly redesigned experience is presented for owner play,
perform the review in `docs/development/mobile-experience-quality.md` using
the real first-play, action/reward, and result/retry states. Give independent
review the captures and build identity before implementation rationale. Record
separate visual, integrated game UI, touch/feel, UX, and technical verdicts in
the existing evidence map. Repair in-scope failures and recheck affected states; missing runtime
evidence is unknown, never PASS. Hosting health or a palette description cannot
satisfy this review. Explicit diagnostic previews remain available earlier.

Label implemented, tested, simulated, agent-reviewed, owner-played, and
target-player evidence honestly. Appeal, intuition, and fun remain hypotheses
until representative players or telemetry observe them.

## Android and handoff

For an Android/device target, use the canonical current-source debug APK,
independently verify its identity and signer, and run the bounded device
scenario. New or materially changed experiences require owner GO/PIVOT/KILL on
that exact reviewed artifact. A routine minor change reuses acceptance unless
impact analysis marks `material-experience`.

For an in-contract closed-test replacement, explicit owner authorization to
publish without another physical-device review may be recorded with the
successor's `--device-review-waiver` option. Follow the resulting acceptance
route; do not install on the phone or request repeated feedback for that gate.
Retain the independent changed-source review and candidate/runtime qualification.
The waiver conveys authority, not observed player experience.

Delivery-scoped development completes by validating release state at
`MVP_FROZEN` and recording `HANDOFF_READY` against its exact path and SHA-256.
The handoff binds accepted source, design note and decision, applicable product
evidence, independent review, Android disposition, stable runtime scenario, and
the identity/capability/audience/commercial contract.

Before freezing or recording `HANDOFF_READY`, run:

```bash
./tool/gf runtime-smoke-16k scenario <game>
```

Its committed actions must cover the game's real launch, play, result, and retry
semantics plus any lifecycle step required by the approved contract. A missing
or invalid scenario stops development before candidate verification, signing,
or an AAB build.

## Completion

If the requested handoff includes the private game catalogue and this exact
source already has owner GO, hand the execution to the single resumable
operation:

```bash
./tool/gf catalogue publish-candidate <game> --json
```

Do not insert another gameplay, UX, screenshot, device, candidate-review, or
broad-test cycle. The operation builds only missing formats, retains release
integrity proof, never accesses Google Play, resumes from exact receipts, and
requires `playEligible: true` plus either an enabled publication action or an
exact matching completed Play publication on readback.

The worker is done when every affected facet and requested success criterion
has current evidence, required feedback has a disposition, and the exact target
conclusion is accepted by the workflow. For delivery, the immutable accepted-
game handoff must also validate. Otherwise return exactly one
`FEEDBACK_REQUESTED`, `HUMAN_DECISION`, `HUMAN_ASSIST`, `STOPPED`, or `BLOCKED`
condition with the minimum resume input.
