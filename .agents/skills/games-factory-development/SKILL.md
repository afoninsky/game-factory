---
name: games-factory-development
description: Iteratively create, implement, test, or improve a Games Factory game and prepare an accepted delivery handoff. Use when routed by games-factory or explicitly asked to work on development, feedback, presentation, balance, content, or minor/core mechanics without owning Google Play delivery.
metadata: {version: "1.0.0"}
---

# Games Factory Development

Produce a polished, playable revision from a new idea or bounded change. Own the
development loop and Games Factory-specific composition; delegate game-design,
visual, audio, input, balance, implementation, and playtesting methods to the
existing specialist skills.

## Contract

Purpose:

- Turn a new concept or feedback/change request into the smallest verified
  shared Flutter/Flame revision.
- Iterate through early same-source browser feedback.
- When the goal includes delivery, produce the accepted-game handoff required
  by `games-factory-delivery`.

Inputs:

- Durable workflow goal, explicit constraints, current source and tests.
- `VALID_CURRENT` high-level note references from `knowledge verify` and
  accepted decisions. A changed note must be impact-classified and rebound
  before its content can support a product conclusion.
- Normalized feedback or a new-game request.
- Existing evidence with named input hashes.

Outputs:

- Change record with source, observation, interpretation, requested/inferred
  outcome, classification, facets, success criteria, and invalidation set.
- Approved design/prototype contract when required.
- Shared-source implementation and targeted evidence.
- Current browser preview receipt and feedback disposition when applicable.
- Independent review and Android acceptance evidence when required.
- Accepted-game handoff, or one exact pause/block result.

Boundary:

- Do not sign an AAB, configure Play, upload, mutate a track, or call product
  work complete because release tooling passed.
- Do not silently change an approved mechanic, visual baseline, package,
  audience, market, commercial posture, SDK, data, permission, or capability.
- Do not create a separate interactive HTML prototype. Static visual comparison
  images are allowed; playable feedback uses the actual Flutter/Flame source
  compiled to web.
- Do not duplicate specialist methods or claim representative player evidence
  from agent review or simulation.

## Classify before changing

Normalize all feedback, including user-supplied observations, before edits:

```text
source and observation conditions
verbatim observation versus interpretation
explicit request versus inferred desired outcome
affected gameplay, UI, assets, audio, lifecycle, persistence, or release facets
defect-presentation | balance-content | minor-mechanic | core-mechanic |
release-contract
success criteria and preserved behavior
valid and invalid evidence conclusions
```

An explicit request authorizes the bounded work it names. Unsolicited feedback
authorizes analysis and a recommendation, not mutation. Promote uncertainty to
the safer class.

Record the resolved class in the journal:

```bash
./tool/gf workflow classify <game> \
  --change-class <class> \
  --facets <comma-list> \
  --success-criteria-sha256 <sha256> \
  --json
```

After each conclusion is actually proved, record its phase and typed evidence:

```bash
./tool/gf workflow progress <game> --phase IMPLEMENTED --json
./tool/gf workflow record-decision <game> --outcome APPROVE \
  --observation '<concise approval observation>'
./tool/gf workflow record-feedback <game> --outcome <disposition> \
  --provenance <game-owner|target-player|mixed> --note-id <note-id> \
  --observation '<concise machine observation>'
./tool/gf workflow record-verification <game> \
  --check <id>:<repository-relative-path>:<sha256>
```

The recorders return the exact evidence spec for the matching `workflow
progress` call. Every evidence-bearing phase accepts exactly one typed receipt;
`IMPLEMENTED` accepts none. Never advance a phase merely because its work was
attempted. The generated implementation receipt binds shared, web-wrapper, and
Android build inputs while retaining a separate web fingerprint for preview
reuse. Use `FEEDBACK_REVIEWED` with a content-addressed receipt recording
PASS, ITERATE, PIVOT, or KILL.
Feedback that changes the revision invalidates affected facets and returns to
`IMPLEMENTED`; it does not restart discovery.

Defect/presentation, balance/content, and minor-mechanic changes normally stop
at `playable-verified`. A core mechanic change reopens focused design approval,
browser proof, and Android experience acceptance. A release-contract change is
classified and returned as an exact `HUMAN_DECISION` packet; this worker does
not mutate the contract.

Use the `material-experience` facet when even a nominally minor change alters
the experience enough to require renewed Android owner acceptance before
delivery.

For a game already at closed testing, implement, preview, collect feedback, and
verify locally first. If—and only if—the goal includes delivery, then create
the matching monotonic successor. Use the bounded successor for an in-contract
defect/minor change and the core successor for a changed promise or loop; import
the goal-scoped core approval with `release decision-import` without asking the
owner again.
Release-contract changes stop fail-closed; do not claim a successor until a
dedicated typed transition exists. Never mutate the historical release record
in place.

The current executable bounded and core forms are:

```bash
./tool/gf release supersede <game> \
  --closed-test-update '<reason>' \
  --change-class <defect-presentation|balance-content|minor-mechanic> \
  --facets <comma-list>
./tool/gf release supersede <game> --core-mechanic-change '<reason>'
```

## New game and core change

Use `game-design` as the craft router. Establish target player, play context,
desired emotion, player promise, setting/theme/world fantasy and how it
reinforces the mechanics, short-session loop, immediate replay driver,
long-term variation supply, implementation/maintenance cost, and natural
monetization boundaries that do not weaken player trust.

Research only material uncertainty: current market/category conventions,
competitors, originality risk, name availability, or commercial fit. Reuse
current matching evidence; a bounded revision does not rerun broad concept
research.

For a new game or core pivot, require a durable `HUMAN_DECISION` on the exact
mechanic and prototype contract before game-specific implementation. A detailed
user request can satisfy this gate only when it fixes the same player promise,
rules, prototype scope, and success/PIVOT/KILL criteria; record the exact
decision rather than asking again.

## Route specialists minimally

- Player, motivation, flow, novelty, or retention question:
  `player-experience-modeling`.
- New mechanic/core loop: `game-design`, which selects
  `designing-mini-games` or `designing-minimal-game-rules`.
- Dominant idle, hold, mash, spam, or safe-wait policy:
  `implementing-gameplay-invariants`.
- Implemented scoring, deaths, spawns, difficulty, or policy balance:
  `evaluating-gameplay-balance`.
- Human playtest protocol and interpretation: `game-playtest-planning`.
- Visual direction, HUD, onboarding, menus, responsive behavior, interaction,
  or accessibility: `product-design` and its selected worker.
- Bitmap assets: `imagegen`, with provenance retained outside Obsidian.
- Inputs, audio, game feel, levels, procedural content, or NPC behavior: invoke
  the matching specialist only when that surface is affected.
- Cross-cutting changed-surface omissions before a handoff:
  `auditing-gameplay-implementation-coverage`, scoped to named risk families.
- Gameplay/domain module boundaries, deep interfaces, or testability seams:
  `codebase-design`.
- High-level owner-reviewable notes: `games-factory-knowledge`.

Do not load every specialist for every game.

## Build and feedback loop

1. Keep deterministic rules and transitions in plain Dart with injected clocks
   and randomness. Keep gameplay correctness independent of the render loop.
2. Implement the first bounded playable slice in the real game architecture.
3. Run only distinguishing unit/widget/game tests and analysis for changed
   surfaces during iteration. Do not run signing, Play, release-doctor, or the
   complete candidate suite.
4. Use `games-factory-preview` to compile the same source to web and expose the
   stable private URL. Ask for early feedback only when it can change the model
   or requested outcome.
5. Normalize feedback, classify its impact, update the high-level note, and
   repeat. A core pivot returns to the focused decision; ordinary feedback does
   not restart discovery or unrelated stages.
6. After the model is stable, complete presentation, audio/haptics where
   applicable, accessibility, lifecycle/save/recovery, fallbacks, variation,
   deterministic tests, and scoped independent review.

Use browser proof for core interactions that the browser can represent. A
web-only defect blocks Android only when it reveals a shared-code defect or the
requested browser outcome itself fails. Browser proof never proves haptics,
Android lifecycle, device performance, platform services, or Play behavior.

## Quality bar

A releasable game revision must demonstrate, with evidence labels:

- An explicit target player, promise, expected session length, replay driver,
  and sustainable variation/content supply.
- A coherent setting/theme that strengthens the player promise, mechanics, and
  visual direction without creating an unnecessary content burden.
- First-minute goal/control/feedback clarity and a complete
  launch–play–result–retry path.
- Meaningful decisions; the intended skilled policy beats idle, spam, hold,
  safe waiting, and other state-blind policies.
- A coherent, distinctive visual direction with readable state and consequence
  feedback, plus applicable audio and haptics.
- Responsive/adaptive layout, touch/input correctness, accessibility,
  lifecycle/save/reset behavior, and explicit fallback paths.
- Deterministic rule tests, changed-surface integration coverage, real runtime
  inspection, and independent review.
- Honest separation of implemented/tested/simulated/agent-reviewed,
  owner-played, and target-player/telemetry evidence.

Player appeal and replayability remain hypotheses until representative people
or telemetry support them. Agent simulation can reject weak models; it cannot
certify fun.

## Android acceptance and handoff

Before material delivery, independently review the complete experience, build
the canonical current-source debug APK, verify its package/version/checksum and
pinned debug signer, then run the bounded Android scenario. New games and core
experience changes require the owner to play the exact reviewed artifact and
record GO/PIVOT/KILL. Minor changes require renewed acceptance only when impact
analysis makes the experience materially different.

GO constructs a handoff binding the accepted source, design document and
decision, product review, Android artifact/disposition, relevant quality
evidence, stable runtime scenario, and exact identity/capability/audience/
commercial proposal. Its canonical representation is the schema-validated
release state at `MVP_FROZEN`, including the content-addressed decision and
review pointers. Verify it with `./tool/gf release status <game> --json`, then
record `HANDOFF_READY` with that exact release-state path and SHA-256. The
workflow command writes the immutable accepted-game handoff receipt that keeps
this seam verifiable after the release-state file advances. See the public
router's `references/workflow-contract.md` for the full seam.

## Done

Development completes only when the requested product outcome is durably
proved:

- `design-approved`: current proposal and durable owner decision receipt agree.
- `web-feedback-ready`: exact same-source preview is healthy and identified.
- `playable-verified`: requested delta and proportional product evidence pass.
- `android-accepted`: the required exact Android experience has owner GO.
- Delivery-scoped work: a valid accepted-game handoff exists.

Otherwise return exactly one `FEEDBACK_REQUESTED`, `HUMAN_DECISION`,
`HUMAN_ASSIST`, `STOPPED`, or `BLOCKED` condition with its resume input. Never
run unrelated workflow stages merely to make a checklist look complete.
