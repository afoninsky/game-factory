---
name: game-design
description: Route new-game and gameplay-system design from player experience through mechanic selection, implementation contracts, balance evidence, and playtest decisions. Use when inventing or comparing mechanics, defining a core loop, challenge, scoring, progression, replayability, or deciding GO, PIVOT, or KILL. Do not use for UI-only design, implementation-only bugs, marketing, publishing, or release operations.
---

# Game Design

Turn a game idea into a challenging, repeatable, testable player experience. This skill owns design routing and decision gates; specialist skills own their distinct methods. Read repository instructions and the current game brief first. Existing approved mechanics, design baselines, and release contracts remain authoritative until the owner explicitly chooses PIVOT or KILL.

## Route the Work

Use only the smallest relevant set:

- New target player or experience: `player-experience-modeling`.
- Real-time or action mechanic: `designing-mini-games`.
- Turn-based, step-based, board, or puzzle mechanic: `designing-minimal-game-rules`.
- Design promises that must survive implementation: `implementing-gameplay-invariants`.
- Implemented challenge or scoring balance: `evaluating-gameplay-balance`.
- Human playtest questions and feedback protocol: `game-playtest-planning`.
- Authored spatial challenge or encounter pacing: `level-design`.
- Generated maps, puzzles, encounters, or rewards: `procedural-gen`.
- Enemy or NPC decisions: `game-ai`.
- Input abstraction, touch behavior, buffering, or control accessibility: `input-systems`.
- Mix, adaptive music, or repeated-SFX design: `audio-design`.
- Tactile response and event feedback, planned with the mechanic and implemented in the first slice: `maximizing-game-feel`.
- Cross-cutting pre-freeze design-to-code coverage: `auditing-gameplay-implementation-coverage`.
- Menus, tutorials, HUD, settings, responsive UI, and visual product direction: `product-design` and its routed workers.

Do not invoke both mechanic-design workers by default. Choose from the dominant interaction model; use the other only when its method materially changes the design question. Do not load every craft skill for every game.

## New-Game Selection

Before implementation, establish the target player, session context, intended emotion, and the mastery or discovery promise. Generate only enough mechanically distinct candidates to resolve the material design tradeoffs. Three to ten is a useful range for an open brief; one viable candidate is enough when the owner explicitly asks to test the first suggestion. Give candidate generation to the selected mechanic worker and rank its survivors here instead of running a second independent generation pass.

For Games Factory, read `docs/development/mobile-experience-quality.md` for
creation and broad experience work. Evaluate what the player sees and physically
does alongside the abstract rule conflict. The minimal-rules worker proves
strategic structure; it does not select a production art style or justify
removing tactile expression. Compare touch interactions when unspecified and
carry the selected visual target and feedback contract into the core decision.

Reject a candidate before ranking when:

- idle, repeated tapping, holding, safe waiting, or another state-blind policy is plausibly optimal;
- the optimal decision is obvious in nearly every state;
- score and danger are unrelated, or progress rewards raw input rather than game-world causality;
- challenge depends mainly on hidden rules, unreadable randomness, content volume, or presentation polish;
- replayability requires compulsive reward scheduling instead of mastery, variation, agency, or discovery;
- its content, controls, or implementation burden is disproportionate to the project.

Rank survivors with this default rubric, adapting weights only when the brief makes another priority explicit:

| Criterion | Weight |
| --- | ---: |
| Meaningful decisions and mechanical depth | 18% |
| Repeatability and decision-relevant variation | 14% |
| Challenge, learning, and mastery ceiling | 10% |
| Visual attraction and distinctive world/objects | 15% |
| Tactile interaction and action/reward feedback | 15% |
| Target-player appeal and return-frequency hypothesis | 8% |
| Resistance to dominant low-skill policies | 7% |
| Commercial fit and natural monetization boundaries | 8% |
| Goal and control clarity | 3% |
| Implementation, content, and maintenance risk | 2% |

These weights allocate design attention, not predicted retention. A candidate
with no credible visual/touch hook needs revision regardless of its total score.
Explain concrete art, movement, and interaction choices; "polish later" is not
evidence for those rows. Respect an explicit restrained or tap-only brief.

Present up to three survivors with the reason each survived, why the target player might voluntarily continue, the revenue or learning hypothesis, material risks, and one recommendation. If no credible revenue mechanism fits without harming the loop, classify the concept explicitly as a learning experiment. Stop at the repository's core-mechanic `HUMAN_DECISION` gate before game-specific implementation.

## Approved Mechanic Contract

After approval, make the design implementable without silently redesigning it. Record through the project's high-level knowledge owner in the existing game brief or design artifact:

- player goal and repeated action-decision-feedback loop;
- state, actions, rules, success, failure, recovery, and restart behavior;
- causal scoring and progression events;
- intended skilled policy and the low-skill policies that must lose;
- at least two reachable decision states where different actions are preferable, plus the state visible to the player;
- every claimed source of replay variation and the decision it changes;
- implementation invariants, tunable values, deterministic seeds, and telemetry needs;
- onboarding assumptions and player-facing feedback requirements;
- rendered visual target, physical gesture-to-world mapping, and the first
  action/reward feedback sequence, with comfortable and accessible alternatives;
- explicit exclusions and unresolved product decisions.

Use existing artifacts instead of creating a large standalone GDD. Keep rule logic separate from rendering, clocks, and randomness as required by the repository architecture.

## Build and Evidence Loop

The repository workflow owns scaffolding, implementation, device testing, and release gates. During implementation, route only the specialist needed by the current design risk.

Evidence has distinct meanings:

- Unit, widget, and invariant tests prove specified behavior.
- Policy simulation and telemetry expose dominant strategies and balance failures.
- Screenshots and product-design review prove presentation and usability properties.
- Representative human play proves comprehension, motivation, perceived fairness, and fun.

Never call a game fun, rewarding, intuitive, or replayable based only on code review, passing tests, or simulated policies. Use `game-playtest-planning` to gather non-leading player evidence. After implementation or meaningful tuning, return a clear GO, PIVOT, or KILL recommendation with verified facts separated from inference.

For ordinary development, compare a bounded same-seed policy set through the proposed session length: idle, permanent hold where available, rapid input, several fixed cadences, a visible greedy policy such as cashing out at capacity, and the intended skilled policy. Treat a zero monotonous score as proof against only those tested baselines. Verify that each claimed generated variable changes a reachable decision; visual rearrangement alone does not establish replay supply. A deliberately shortened workflow smoke may leave these quality claims unknown, but must not relabel them as tested or owner-played.

Before freezing a candidate, use `auditing-gameplay-implementation-coverage` only for changed cross-cutting surfaces or named high-risk families; it is not a mandatory whole-game sweep.

## Boundaries

- Preserve an approved mechanic and accepted visual baseline unless feedback authorizes a PIVOT.
- Treat "addictive" as voluntary replay driven by mastery, agency, discovery, variation, and fast meaningful retry; do not introduce manipulative retention or monetization patterns.
- Prove strategic structure independently and prove visual/tactile execution in the playable slice. Neither substitutes for the other; plan both together and keep effects readable.
- Do not widen package, SDK, data, permissions, monetization, audience, market, or release scope.
- Do not duplicate repository release instructions or create new human gates.

## Done

Design work is complete only when the next owner or implementation action is clear, the mechanic's rules and risks are explicit, and every claim is labeled as proposed, implemented, simulated, playtested, or still unknown.
