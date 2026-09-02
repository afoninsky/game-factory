# Program Pulse prototype brief

Lifecycle status: read the generated per-version `release-state.json`. This
brief is the proposed contract and becomes immutable once its decision is
recorded.

## Proposal status, naming, and identity

`program-pulse` and **Program Pulse** are working identifiers. The concept was
the second-ranked survivor in the Route Forge screening: pre-program a compact
network, run several deterministic pulses simultaneously, and learn from the
exact beat where the plan fails.

The scaffold package `com.polarthread.program_pulse` is also temporary. It may
authorize only core-mechanic implementation and must never enter Play. After
the core rules work, but before integrated prototype review, the agent must:

1. search Google Play and the general web for exact, near, and dominant-market
   name collisions;
2. choose a distinctive public name that is short, pronounceable, easy to
   spell, and useful as a search query;
3. reject generic keyword piles and names confused with established games or
   large unrelated products;
4. derive a unique `com.polarthread.<normalized_name>` application ID and
   update `game.yaml`, Gradle namespace/application ID, Kotlin package/path,
   product copy, tests, and the inactive release contract; and
5. obtain the required exact owner decision for the final name/package before
   building the owner-review APK or creating Play state.

Search lowers collision risk; it is not legal trademark clearance. The planned
identity replacement is a material contract change, so it deliberately refreshes
the initial core-design decision rather than silently inheriting it.

## Player model and experience promise

The target player is an adult logic-puzzle player using a phone for a
two-to-five-minute break. They understand timelines and branching routes but
should not need circuit notation. They want deterministic consequences,
tolerate one new symbol at a time, and are likely to reject ambiguous
simultaneous order, color-only state, or failures that cannot be explained.

For players who want a compact planning challenge, the game lets them schedule
a few switch flips and watch several signals execute together so success feels
earned and failure produces an immediate, specific new hypothesis.

Competence comes from the run/freeze/scrub loop, autonomy from constructing and
revising a plan, novelty from solver-verified generated networks, and mastery
from solving with fewer commands. Social pressure, streaks, collections, and
variable-reward retention are absent.

The first-session interest curve is:

1. See two shape-coded pulses, one switch, and two labeled exits.
2. Place one flip on a short timeline and watch the successful run.
3. Meet a board where a locally correct route creates a collision elsewhere.
4. Scrub the failed beat, edit one command, and rerun immediately.
5. Solve a multi-pulse board, then choose to improve its command grade or draw
   a fresh seed.

## Adopted mechanic: persistent flip timeline

### Board and state

The board is a finite directed acyclic graph shown left to right. Every node is:

- a source with no incoming edge and exactly one outgoing edge;
- ordinary track with one incoming and one outgoing edge;
- a merge with two incoming edges and one outgoing edge;
- a two-state switch with one incoming edge and LEFT/RIGHT outgoing edges; or
- a labeled terminal exit with incoming edges and no outgoing edge.

Each pulse has a shape-and-number identity, fixed source, fixed launch beat,
target exit, and current node. Each switch has an initial LEFT or RIGHT state.
The plan contains commands of the form `flip switch S before movement on beat
t`. Distinct switches may flip on the same beat; one switch may not flip twice
on a beat. Commands may not exceed the board budget. The finite beat horizon
includes every launch.

Switch state remains in place; it does not travel with a pulse. Retry restores
all pulses and switches to the initial state while preserving the editable plan.

### Operations and exact beat order

Before **Run**, the player places, removes, or moves switch flips on the
timeline. Planning has no real-time pressure. Playback speed may change during
execution, but the plan may not.

For beat `t`:

1. all flips scheduled for `t` execute simultaneously;
2. pulses launching on `t` become active at their sources;
3. active pulses choose outgoing edges from the post-command state;
4. all active pulses advance one edge simultaneously;
5. the run freezes if two pulses end on the same node, including an exit;
   collision takes display priority if a wrong exit also occurs;
6. otherwise, the run freezes if a pulse enters a non-target exit;
7. correctly delivered pulses leave active play; and
8. the run succeeds when all pulses are delivered, or fails at the horizon if
   any active or future pulse remains.

Execution stops on the first result. All plan commands count against the budget,
including commands scheduled after an earlier success beat, so dead commands
cannot improve the grade.

### Result, grade, and recovery

A board clears only when every pulse reaches its target without collision or
deadline failure. A clear earns the result; unused budget earns an efficiency
grade; a minimum-command plan earns a solver-confirmed **Optimal Program** mark.
A run awards each clear/optimal event at most once.

Failure shows reason, beat, involved pulses, switch states, and attempted paths.
The bounded scrubber reconstructs completed beats from the immutable plan and
never mutates gameplay state. **Edit Plan** resets the simulation but keeps
commands; **Clear Plan** removes them; **New Network** follows a result. Retry
has no energy, wait, currency, payment, or ad gate.

### Structural conflict and policy resistance

The player wants fewer flips, but every omitted reversal leaves persistent
switch state that can misroute later pulses. Extra defensive flips consume the
budget or lower the grade. Efficient play therefore constrains future routing;
score and danger are causally coupled without exception events.

The strongest simple policy found was “flip just before the next pulse would
take the wrong branch.” Constructing it must read switch state, pulse timing,
targets, simultaneous arrivals, and collision consequences, and it can still
fail when a locally correct route creates a later collision. No-command,
always-first-switch, fixed-position, target-blind, timing-blind, and command-spam
policies must lose on the prototype validity suite.

### Valid-board and generator invariants

Every non-tutorial board is reconstructed from a versioned seed. Generation
rejects a board unless:

- the graph satisfies the declared direction/arities and sources have unique
  pulse launches;
- at least one plan succeeds within budget/horizon;
- bounded solving proves the minimum command count and rejects zero-command
  solutions;
- outside the first tutorial, at least two command placements affect decisions;
- at least one shared switch needs different states on different traversals;
- Normal and Hard boards contain at least one collision-sensitive local route;
- no displayed switch, pulse, exit, beat, or command capacity is irrelevant to
  every feasible near-minimum plan; and
- independent replay confirms the solution, or generation falls back to a
  known-good versioned seed.

Initial tunables are deliberately narrow: the tutorial has one switch and two
pulses; Easy begins with two pulses and one or two switches; Normal adds a third
pulse and collision-sensitive timing; Hard may use four pulses and up to four
switches. New device types, delays, and larger graphs are outside the prototype.

## Feedback, accessibility, and architecture

Identity, state, target, and failure never depend on hue alone. Pulses use
shapes/numbers, branches use persistent LEFT/RIGHT geometry/icons, and exits
repeat pulse identity. Timeline beats label simultaneous flips with separate
touch targets.

A selected flip may show its local route effect without solving the board. Run
animation must expose command-before-movement order. Collision, wrong-exit, and
deadline failures use different icons and labels. The prototype targets portrait
phone layouts; text scaling and touch size remain independent-review concerns.

Rules, generation, solver input, and replay reconstruction live in plain Dart
with injected random sources and clocks. Flame renders the network and bounded
execution feedback. Flutter owns the timeline, tutorial, result, pause, and
semantic controls.

## Portfolio and income fit

- **Expected session:** one network takes about 20–90 seconds to plan, run,
  inspect, and retry; a natural session is two to five minutes.
- **Immediate replay driver:** failure freezes on a specific beat, making the
  next edit concrete; success exposes the minimum-command challenge and a fresh
  seed.
- **Long-term supply:** generated topology, launch order, initial states,
  targets, collision timing, and command par vary. Mastery is reading
  interactions and compressing plans, not stat growth or authored volume.
- **Cost:** medium prototype cost for the bounded generator/solver, then low
  maintenance through code-drawn visuals, offline operation, no backend, and no
  live-content treadmill.
- **Monetization boundary:** a completed result followed by explicit **Next
  Network** is the only plausible automatic-ad boundary. Automatic ads remain
  disabled until retention evidence supports a bounded experiment. No
  non-coercive rewarded benefit has been established, so the initial contract
  includes no rewarded ad.
- **Trust:** planning, execution, causal failure inspection, retry, generated
  boards, and optimal grades are complete without payment or advertising.
  Never interrupt active play, delay retry, hide the causal beat, sell command
  capacity, or make frustrating generation improve monetization.

The first proposal is adult-only (`18_plus`), free, English (`en-US`), all
Play-supported markets where legal/compliant, no ads, no special access, and
`local_only_no_sdk`. It is inactive and creates no Play app, credential,
signing key, or external authority.

## Prototype contract

### In scope

- the exact persistent-flip rules and result ordering above;
- a one-switch/two-pulse interactive tutorial;
- Easy/Normal generation and at least one Hard stress seed;
- bounded solver, validity filters, deterministic fallbacks, and rule tests;
- timeline, simultaneous run, freeze/scrub, edit/retry/clear, result, optimal
  mark, and new-network flow;
- portrait layout with redundant pulse/switch/exit identities; and
- an in-memory debug evidence log with no SDK or network transmission.

The debug log may record seed, plan hash/edits, commands used, run result/reason/
beat, scrub use, retries, injected-clock planning duration, clear/optimal events,
and replay/new-network choice. It is playtest evidence, not silent production
analytics.

### Non-goals

No persistence, campaign, daily obligation, leaderboard, account, backend,
social feature, settings suite, store assets, ads, billing, analytics, crash
SDK, production signing, Play app, or additional gate/delay device is in the
mechanic prototype. Final naming/package research and replacement happen after
core implementation and before integrated prototype review.

### Research questions and protocol

1. Can the owner understand the goal, place a flip, and explain that commands
   execute before movement without coaching?
2. After failure, can the owner scrub to the causal switch/pulse interaction
   and make a purposeful edit?
3. Does “I know what to change” create voluntary retry or optimization, and is
   simultaneous state readable on the phone?

The disposition is a blind first-session observation on the identified APK,
then a short debrief. The moderator does not teach or defend. Observed actions
and reported impressions are recorded separately. A single owner session is a
product decision, not representative market validation.

### GO, PIVOT, and KILL

**GO** requires:

- tutorial completion without coaching and a correct explanation of the goal
  and command-before-movement order;
- after the first non-tutorial failure, correct identification of the causal
  beat and involved switch/pulse before editing;
- completion of at least three generated networks without rule, generator, or
  replay defects;
- at least four voluntary starts of another attempt/network, including an
  optimization replay or a clearly stated alternative plan;
- no critical or major small-screen readability/control issue; and
- a clear statement of what the owner expects to improve or try next.

**PIVOT** applies when the causal loop is understood and motivates another
attempt, but one bounded onboarding, readability, feedback, generator-filter,
or grade issue blocks GO and has a precise correction worth retesting.

**KILL** applies when outcomes remain inexplicable after three attempts, failure
scrub does not produce a useful next hypothesis, no voluntary retry/optimization
appears, generated boards are mainly trivial or chaotic, two or more GO families
fail, or solver/UI cost cannot fit the compact offline contract.

Implementation begins only after the owner records the `HUMAN_DECISION` and
`release decision-record` transitions to `DESIGN_APPROVED`. The planned
final identity change requires a refreshed exact decision. Receipts and release
state—not edits to this brief—record later prototype disposition and progress.

## Compressed rule-reduction audit

### Eight conflict cores

1. **Persistent timeline:** fewer flips leave dangerous state — adopted.
2. **Pulse-written switches:** programming followers can poison their route —
   deferred after timing/reachability defects.
3. **Echo flips:** cheap repetition later undoes needed state — rejected as
   parity bookkeeping.
4. **Occupying delay:** timing alignment blocks followers — rejected because it
   shifts the core toward traffic queuing.
5. **Traveling control pulse:** commands share collision space — rejected for
   readability/generation cost.
6. **Charged gate:** reuse creates future rejection — rejected because an extra
   meter and tuning carry the conflict.
7. **Arrival synchronization:** tighter arrivals increase collisions — rejected
   because score separates too easily from routing.
8. **Consumable switches:** route now, lose the branch later — rejected for
   inventory-like exception state and brittle boards.

### Three-machine breaker result

- The original persistent timeline allowed only one command per beat, forcing
  loss when independent switches needed simultaneous correction. The repair
  allows distinct simultaneous flips and defines source/exit/reset/budget and
  solver-proved reachability.
- Pulse-written switches had circular named targets, writes too late to help
  their carrier, and an unreachable write-conflict failure. Reducing writes to
  the first departed switch survives logically but sharply restricts boards and
  onboarding, so it is deferred.
- Uncancellable two-beat echoes make normal required state sequences
  unreachable. Cancellation adds machinery; a one-shot echo collapses into the
  adopted timed flip, so echoes are rejected.

### Manual simulation-breaker result

This is design tracing, not implemented simulation. Across three mirrored or
target-swapped five-to-nine-beat sketches, no-command and fixed-first schedules
solved zero boards by validity construction; spam introduced wrong reversals;
and greedy “prevent the next wrong exit” solved two but failed the
collision-sensitive sketch. Known plans solved all three with one, two, and
three commands. The strongest simple policy required switch state, timing,
targets, and other pulses. Distinct same-beat flips remove the automatic
danger/action mismatch; the finite budget still forces prioritization.

Uncertain until implementation: generator yield, solution diversity,
small-screen simultaneous readability, and voluntary replay pull.

### Four-beat example

One switch starts LEFT. Pulse 1 launches on beat 1 for LEFT, Pulse 2 on beat 2
for RIGHT, and Pulse 3 on beat 3 for RIGHT.

1. Pulse 1 reaches the switch.
2. Pulse 1 exits LEFT while Pulse 2 reaches the switch.
3. One flip changes the switch to RIGHT; Pulse 2 exits while Pulse 3 arrives.
4. Pulse 3 reuses persistent RIGHT and exits.

No command misroutes Pulses 2/3; an early flip misroutes Pulse 1; a second flip
wastes budget and misroutes Pulse 3. The stateful command is both solution and
future risk.

## Prototype disposition

After final identity binding, the agent independently reviews the integrated
prototype, verifies the exact-source debug APK, runs the technical Pixel smoke,
and leaves that build ready. Owner feedback ends in GO, PIVOT, or KILL. GO
activates only the exact final name/package, adult audience, free/ad-free
posture, capability profile, tester group, and authority through
`CLOSED_TEST_STARTED`. A material change reopens the affected decision.
