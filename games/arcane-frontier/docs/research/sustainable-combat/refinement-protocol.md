# B1 refinement experiment protocol

Declared 2026-09-07 before executing the new instruments. Baseline proposal:
`bf8f6945bf1189c495bfdb74215cfabd84341ce70bc74d36c09ffc524867d62d`;
repository baseline `ee4f6bd`. Work stays in the bound balance worktree.

## Authority and outcome

The owner agrees with the direction and asks for deeper Channel, XP and leveling
refinement, independently tested acceptance/rejection, rewarding actions and
normal-play reliability alongside battle planning. This authorizes bounded
research implementation and refinement within the selected direction. It is not
an observation of play or blanket acceptance of the previous numerical values.

Stop when experiments are reproducible, independent edge-case tests and static
analysis pass, candidate decisions follow the evidence, the canonical proposal
is coherently updated, and remaining real-game/player questions are explicit.
No repeat permission request for this already authorized refinement. The shared
workflow still belongs to the active art task; retain local scope/authority
without changing or stopping that unrelated journal.

## Responsibilities and independence

- Resource researcher owns `tool/sustain_research/combat.dart` and its direct
  tests: publish assumptions first, implement ordered visible-state experiments.
- Progression researcher owns `tool/sustain_research/progression.dart` and direct
  tests: causal reward ledgers, schedule comparisons and growth breakpoints.
- Separate reviewer owns `test/research/sustain_independent_test.dart`: inspect
  both instruments and challenge ordering, ownership, reward and strategy edges.
- Parent owns protocol, evidence extraction, interpretation, knowledge updates
  and Kubernetes execution. Researchers do not run simultaneous source-changing
  snapshots. Production source and old research instruments stay separate.

## Questions and candidates

1. Is binary Channel unnecessarily brittle under ordinary chip damage? Compare
   B1 `4 clean / 0 damaged`, partial `4 clean / 2 damaged`, and steady `3`.
   All modes require an actual opportunity, release owned maintenance, cancel
   on successful forced displacement/death, and award at environment-end.
2. Does recovery make a simple repetitive policy universally effective, or does
   the best action change with position, pressure and a protected objective?
3. Can six consecutive encounters plus utility casts continue without a refuge
   trip needed only for Focus? HP attrition remains separate and is reported.
4. Does first learning receive timely causal feedback without new-name, cast,
   kill, save/revision, alternate-ending or seed farming?
5. Can both exposed growth choices change a useful decision at the same resource
   and encounter conditions? Do available unique opportunities support each
   exposed level, including peaceful routes?

## Combat comparison fixed before outputs

Reduced 7x5 visible grid, eight directions and corner legality; player action,
published inhabitants, one environment phase and simultaneous recovery settlement.
It is an isolated instrument, not production M1/W2 or a hidden-state simulation.

Families: ordinary melee, ranged cover, protected objective/support. Starting
Focus: 0, 1, 4, 12. Each has eight development seeds and eight disjoint holdout
seeds, a 24-cycle cap and separate success/defeat/unfinished outcomes. Compare
Contact, Sear, alternating Impulse/Channel, self-Aegis/Channel, refill-first,
Wait, movement-only toward the objective, one-step visible greedy and a bounded
informed two-step policy. The final primary sweep has 5,184 rows; 216 additional
paired fragile-objective rows and six chained expeditions are reported separately.
The movement-only baseline was added during independent pre-execution instrument
review so success cannot be credited merely to willingness to bypass an enemy.
All policies see the same public
state; no hidden future, special testing rule or post-output utility fitting.

The informed policy's ranking is fixed before execution: objective completion,
survival, objective survival/HP, player HP, distance/progress, damage, Focus.
Pre-execution review corrected an accidental distance-before-HP implementation;
no output was examined under that inconsistent ordering. Primary player HP is 6,
matching the baseline, corrected from a temporary 12 before any experiment.
Report individual outcomes,
not just this search heuristic. A six-encounter chain retains player HP/Focus,
includes explicit utility actions and uses a 240-cycle total bound. New encounter
actors represent a finite sequence, not campaign respawn. An additional paired
fragile-objective control uses HP3 versus HP8 at otherwise identical inputs;
report it separately rather than treating urgency-induced failure as proof
against a recovery rule.

Provisional screening: informed holdout success at least 75% in each family and
zero-Focus decline at most 25 percentage points versus full Focus; a stall policy
matching/exceeding objective completion with no greater harm in two or more
families rejects a general balance claim. These are research screens, not fun
or release criteria. Negative outcomes are retained and do not fail a test just
to force a preferred candidate. Instrument bugs do fail tests and must be fixed
before interpreting outputs. A changed instrument reuses the exact cases and
records why prior output was invalid.

Collect success, HP, Focus, damage, casts, Channel attempts/clean/interrupted
results, actions, objective preservation and utility/rest actions. Keep the seed,
initial state, action budget, policy and configuration with every aggregate.

## Progression comparison fixed before outputs

Compare current `+1 understood / +3 problem`, thresholds `0/6/15/27`, against
unchanged awards with earlier thresholds `0/3/7/12`, and staged
`+1 seen / +1 understood / +3 problem` at `0/4/10/18`. These candidates were
declared before outcomes after reading the actual two-site W2 budget: two world
problems, one guaranteed Atlas contrast and a second conditional contrast.
Every schedule gives immediate causal feedback, even when no XP is awarded.
Use identical explicit
event tapes, combat/peaceful alternatives and a declared finite content budget.
Compare early feedback without extra XP as a simpler alternative. Seen/understood/
applied state transitions do not automatically imply three payments.

Required properties: no unseen-outcome XP; true world completion plus player-known
qualified evidence; stable authored award groups; immutable past award amounts;
100-repeat/reload/revision/rename/alternate-ending attempts pay once; a new world
does not inherit XP; training never pays. Feedback must identify the actual new
fact or useful application, never reward raw input. Record event/action indices
and longest gaps; do not convert them to fabricated human minutes or satisfaction.

Compare +1 HP and +1 capacity to bounded alternatives through exact breakpoints.
Do not declare an attribute useful just because a bar rises: require a feasible
cast/recovery sequence or survival/objective difference. Existing/new pattern
capabilities remain evidence-linked; no extra turns, cost discounts or unlimited
capacity are introduced to make leveling appear stronger.

## Evidence and verification

All tests/analysis run through `./tool/gf` on Kubernetes; runner health was checked
and all three pinned runners were ready. Public `gf test` has no path filter,
so the selected game's existing tests run alongside the new research tests.
Host formatting and JSON extraction are orchestration only. No Android/web build
is required while production source is unchanged.

Claims may be `tested-instrument`, `simulated-reduced-model`, `exact-accounting`,
`independently-reviewed`, `proposed-unmodeled`, or `human-unknown`. Passing model
tests does not establish enjoyable recovery, readable mobile UI, satisfying
level-ups, complete campaign balance or save integration in the shipped game.
