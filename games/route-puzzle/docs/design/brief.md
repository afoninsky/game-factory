# Route Forge design and production brief

Status: **G1 passed and S3 production contract approved on 2026-08-31**. The
owner selected Route Forge, accepted the validated loop, and committed the
approved product identity and scope below to production development.

## Why this G0 is different

Signal Loom proved that smooth input, animation, scoring, and a secondary
objective do not rescue a loop whose actions rarely demand thought. This
selection therefore gives most of its weight to consequential decisions,
repeatable challenge, and an immediate reason to try again. “Compelling” here
means intrinsic mastery and satisfying resolution, not artificial streak loss,
energy timers, or other coercive retention devices.

The supporting evidence and source notes are in
[Replayable mobile puzzle mechanics](../../../../docs/research/replayable-mobile-puzzle-mechanics.md).
The scores are comparative design judgments, not retention or revenue
forecasts.

## Research conclusions used

The primary-source pass examined 18 mechanic families; the table below
synthesizes 12 candidate games rather than copying those rules verbatim.

- Autonomy, competence, optimal challenge, and intuitive controls correlate
  with enjoyment and intended future play. The prototype must therefore test
  decisions and mastery, not time spent tapping
  ([Ryan, Rigby, and Przybylski](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf)).
- A simple game still needs genuine alternatives. The official Flood rules,
  for example, reject the two-color form because every state would leave only
  one choice
  ([Flood manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flood.html)).
- Seeded descriptions, constructive generation, and solver checks can provide
  reproducible, known-solvable boards
  ([Simon Tatham puzzle collection: common features](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/common.html)).
- Infinite generation is not enough: official Pattern and Rectangles notes
  expose weaker reveal or design quality in automatically generated content, so
  the prototype needs explicit puzzle-quality filters
  ([Pattern](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/pattern.html),
  [Rectangles](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/rect.html)).
- Replay should come from intrinsic mastery and legible system response, not
  streak loss, artificial waiting, or notification pressure
  ([Mini Metro design talk](https://www.gdcvault.com/play/1024250/-Mini-Metro-When-Less)).

## Selection rubric

Each dimension is scored from 1 (weak) to 5 (strong). The weighted score is
`sum(score × weight) / 5`, out of 100.

| Code | Dimension | Weight | A strong candidate provides |
|---|---|---:|---|
| C | Consequential challenge | 30% | frequent choices with visible trade-offs, foresight, and fair failure |
| R | Repeatability | 25% | generated or combinatorial boards with a broad difficulty envelope |
| P | Pull to replay | 20% | short resolution, readable near-misses, mastery, and a natural “try again” moment |
| F | Prototype feasibility | 15% | deterministic local rules and a credible solo prototype in roughly 2–4 weeks |
| A | Action clarity | 5% | understandable one-thumb controls and non-color-only state cues |
| O | Originality headroom | 5% | room for a distinct rules-level identity without copied levels or presentation |

## Twelve mechanic candidates

| Rank | Mechanic | One-round decision | C | R | P | F | A | O | Score |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | **Route Forge** | Place and rotate a scarce rack of track pieces to connect the required knots within a strict budget. | 5 | 5 | 5 | 4 | 4 | 4 | **95** |
| 2 | **Program Pulse** | Queue a few switch commands, then run simultaneous pulses and avoid collisions or missed exits. | 5 | 5 | 5 | 3 | 3 | 5 | **92** |
| 3 | **Cascade Dispatch** | Remove directional carriers in an order that opens their paths without overflowing a small holding bay. | 4 | 5 | 5 | 5 | 5 | 3 | **92** |
| 4 | **Multi-Flow Junction** | Connect several source–destination pairs without crossings while sharing a limited number of bends. | 5 | 5 | 4 | 3 | 4 | 4 | **88** |
| 5 | **Gravity Reactor** | Place one falling module to trigger useful chain reactions before the chamber reaches its pressure limit. | 4 | 5 | 5 | 4 | 4 | 3 | **88** |
| 6 | **Exact-Fit Cargo** | Pack a target hold exactly from limited rotatable pieces while identifying and rejecting decoys. | 5 | 4 | 4 | 4 | 5 | 4 | **87** |
| 7 | **Push-Chain Depot** | Push linked cargo to exits without deadlocking the compact warehouse or exceeding the push par. | 5 | 5 | 4 | 3 | 4 | 3 | **87** |
| 8 | **Recipe Network** | Route limited ingredients through converters to produce an exact target in a fixed action budget. | 5 | 4 | 4 | 4 | 3 | 5 | **86** |
| 9 | **Territory Loop** | Draw a temporary path out of safe territory and close a valuable loop before moving hazards cut it. | 4 | 5 | 5 | 3 | 4 | 4 | **86** |
| 10 | **Memory Cartographer** | Observe a route briefly, then reconstruct it from landmarks and plausible decoy turns. | 4 | 4 | 4 | 5 | 5 | 4 | **84** |
| 11 | **Balance Bridge** | Build a route across a gap while satisfying reach, support, and center-of-mass constraints. | 5 | 4 | 4 | 3 | 4 | 5 | **84** |
| 12 | **Sliding Exit Grid** | Reposition blocking vehicles or rails to open one target route within a move par. | 5 | 4 | 4 | 3 | 5 | 3 | **83** |

The lower-ranked ideas are not necessarily poor games. They carry more
authored-content, physics, onboarding, saturation, or generator risk for this
specific experiment.

## Top three

### 1. Route Forge — selected

**Core loop.** A compact board has two or more marked knots, fixed obstacles,
and a rack of rotatable route pieces. The player must connect every required
knot within the placement budget, then send a signal through the finished
network. Undo and restart are always available. A generator first constructs a
valid solution, then removes pieces and introduces constrained alternatives;
every shipped board must also pass an independent solver.

**Why it was chosen.** Every placement answers a concrete spatial question:
which corridor to preserve, which piece to spend, and whether a locally useful
turn makes the global route impossible. The route is the win condition rather
than an optional scoring ornament, directly correcting Signal Loom’s failure.
It also has enough generator controls—board topology, terminals, obstacles,
piece scarcity, decoys, route length, and par—to create a long difficulty curve
without a level-authoring treadmill.

**Why a player continues.** Rounds can resolve in 30–90 seconds, failed boards
are usually legible as “one turn short,” and success produces an unambiguous
payoff: the signal traverses the route, every connected segment wakes up, and a
par grade records mastery. A fresh generated board poses the same learnable
system with a new spatial problem, while optional daily seeds or campaigns are
unnecessary for the prototype.

**UX and visual direction.** Tap a rack piece, tap to rotate it, then tap a
board cell; a route ghost previews every affected connection before commit.
Undo is permanently visible and rejected placements explain why. The board is
an original nocturnal navigation chart: graphite cells, ivory route pieces,
amber knot glyphs, and a bright cyan traveling pulse. Connection shape, line
weight, and terminal symbols carry the state without depending on color.

**Main risk.** A weak generator could produce trivial forced moves or many
equivalent noisy solutions. G1 must test puzzle quality across difficulty
bands, not merely generator correctness.

### 2. Program Pulse

**Core loop.** The routes already exist. The player has a small command budget
to schedule switches, delays, or gate flips before pressing **Run**. Multiple
pulses then move simultaneously. A pulse collision, wrong exit, or missed beat
fails the attempt; the exact simulation remains visible and can be rewound one
step at a time. Boards are generated from a valid command schedule and solver
checked.

**Why it was chosen.** It creates the highest foresight and causality density
of the shortlist. The player forms a hypothesis, commits, and watches a fully
deterministic result. Timing and interaction between pulses permit deep puzzles
from a small set of rules, and the concept has more identity than a familiar
path-connect or slide puzzle.

**Why a player continues.** Watching the plan execute is itself a reward. A
failed simulation exposes the exact bad command, creating a powerful
counterfactual—“I know what to change”—and an immediate retry. Additional
pulses, longer schedules, and one new device at a time create a visible mastery
ladder without statistics inflation or artificial loss aversion.

**UX and visual direction.** Tap a switch, then a numbered command slot; press
Run to animate, pause, or scrub the deterministic result. The presentation is a
clean signal laboratory with pale routing lines on deep indigo, numbered pulse
shapes, and a compact bottom timeline. Collision and destination state use
icons, trajectories, and labels as well as hue.

**Main risk.** Simultaneous motion and command sequencing are harder to teach
on a small phone. This candidate has the greatest onboarding and
state-readability risk, so its first prototype must be especially narrow.

### 3. Cascade Dispatch

**Core loop.** A compact board is packed with directional carriers. A carrier
can leave only when every cell along its arrow is clear. Each removal changes
the dependency graph; special deliveries must enter a small holding bay in a
required order, and filling that bay fails the board. Boards are constructed in
reverse from a valid removal sequence and solver checked.

**Why it was chosen.** A tap has an immediate, visible consequence and usually
changes several later options. Reverse construction makes known-solvable,
low-asset boards practical, while blockers, direction sets, holding capacity,
and required-order deliveries provide cheap difficulty controls. Existing
portfolio research also found strong current demand for the broader tap-away
family.

**Why a player continues.** Correct deductions create rapid chain releases and
visible board collapse. Failure occurs quickly, the blocked dependency is easy
to inspect, and a retry is almost frictionless. Short boards support “one more”
play while harder boards shift from scanning to deliberate ordering.

**UX and visual direction.** Tap a carrier to preview its complete departure
ray; a second tap dispatches it. The holding bay and required order stay visible
beside the board, and a blocked tap highlights the first obstruction. The
visual system resembles an abstract parcel-routing desk—paper-white tokens,
charcoal lanes, vermilion order stamps, and bold direction glyphs—rather than a
field of generic colored arrows.

**Main risk.** The broad arrow/tap-away category is crowded. The holding-order
rule must change decisions often enough to establish an original game rather
than a polished reskin.

## Recommendation

The owner approved **Route Forge** for the prototype. It best matches the
owner’s explicit request for challenging, repeatable play and directly
addresses the killed prototype’s core defect. It is easier to explain and
visually validate than Program Pulse, while offering more rules-level identity
and spatial planning than Cascade Dispatch.

Keep Program Pulse as the preferred fallback if Route Forge’s generated boards
test as shallow. Keep Cascade Dispatch as the lower-risk implementation option,
not the default design choice.

## Proposed prototype contract

This is the owner-approved Route Forge prototype contract.

### Player and scope

- Adult and 13+ casual puzzle players who want a thoughtful 1–5 minute phone
  session; the game is not directed at children.
- Android API 24+ portrait phones and foldable inner/outer displays. Android is
  the only product and release target; web and Linux builds are optional
  development diagnostics rather than gate requirements.
- One deterministic puzzle mode, generated known-solvable boards, at least
  three meaningful difficulty bands, tutorial/help, undo/restart, local best
  performance, sound and haptic settings, and immediate next-board/replay.
- Authored bundled game audio must use the media stream. Haptic feedback remains
  subject to device and OS policy and must never be the only feedback channel.

### Non-goals before G1

- No account, backend, leaderboard, daily obligation, energy system, currency,
  campaign treadmill, cosmetics, cloud save, or live operations.
- No ads, billing, analytics, production SDKs, permanent title/package, Play
  app, signing material, store listing, or other durable publishing state.
- No copied competitor boards, progression, assets, interface, timings,
  scoring constants, title, icon, audio, or store presentation.

### G1 behavioral decision

Use at least 20 representative adult testers on an identified prototype build.
Do not treat this small sample as market proof.

**GO** requires all of the following:

- at least 80% complete the interactive tutorial without coaching and can state
  the win condition;
- at least 70% can describe one choice where a different action would have
  changed the outcome;
- the median tester voluntarily starts at least five puzzles or retries during
  the session;
- after a failed non-tutorial puzzle, at least 60% voluntarily retry it once;
- at least 60% describe the solve payoff as satisfying, and no unresolved
  technical or generation defect invalidates the observation.

**PIVOT** when exactly one criterion misses and observation identifies one
bounded tutorial, tuning, or presentation change worth retesting.

**KILL** when two or more criteria miss, players still report action without
thought or reward, generated puzzle quality is inconsistent, or one bounded
pivot fails the same criterion.

## G0 owner decision

- [x] Select Route Forge, Program Pulse, Cascade Dispatch, or record a precise
  amendment — Route Forge selected.
- [x] Approve the player/device scope and prototype non-goals.
- [x] Approve the G1 success, pivot, and kill criteria.
- [x] Approve the originality and asset assumptions.
- [x] HUMAN G0 PASS — approved by the owner on 2026-08-31.

## G1 observed result — pivot 1

The owner played the installed source snapshot
`6b9f9cc076d3f0d90499667da6b3ebe5cbf45a9df81c2f2b306582ab545d1bbe`
on the Honor V5 and recorded **G1 PIVOT** on 2026-08-31.

- Objective and controls were understood. Replace the text-heavy tutorial with
  pictorial route/gesture instruction before the second review.
- Challenge was accepted and failure produced a desire to retry. The core
  route-placement mechanic remains selected.
- Solve payoff was only partially satisfying. Add a per-puzzle elapsed timer
  to make completion performance legible.
- Restart must discard the current board and generate a new labyrinth.
- Source and target are equal endpoints; render both with the same unnumbered
  knot symbol rather than “1” and “2”.
- Audio was audible. Haptics were not felt despite being enabled; this is a
  technical defect to diagnose and correct before retest.

This is one bounded onboarding/presentation/feedback pivot. G1 remains open and
requires a second owner review on an identified corrected build; none of this
feedback authorizes production commitment or durable publishing work.

## G1 observed result — pivot 2

After reviewing the corrected build, the owner recorded a second
presentation-only **G1 PIVOT** on 2026-08-31. This explicit decision overrides
the original one-pivot limit for this iteration; G1 still remains open.

- Replace the completion eyebrow/title pair with the single title “Done”.
- Remove the generated seed and narrative completion sentence.
- Present only a three-row result table: Time, Difficulty, and Correction.
- Rename the player-facing difficulty bands from Scout, Navigator, and
  Cartographer to Easy, Normal, and Hard. Internal difficulty behavior remains
  unchanged.

The second pivot does not authorize broader gameplay, progression, production,
or publishing work. It requires another review on an identified corrected
build.

## G1 owner decision — GO

The owner reviewed the installed second-pivot build and recorded **G1 GO / PASS**
on 2026-08-31. The accepted build is source snapshot
`e32886c85138f6c09708073d208d10a9bdc5b48bb3de82a6d20fa9969ea7b5f8`
with debug APK SHA-256
`b981463a3b61e074c7f7afe868fbf02fe176141d3bb113d0b99811891f6e7286`.

The owner accepted the core route-planning challenge, retry motivation, and
the refined pictorial onboarding and completion presentation as worth
continuing. The technical evidence for the exact build includes passing
repository checks and Android build, a healthy physical-device smoke test,
audible game audio, and Android-confirmed native haptic execution. Device and
system policy can still affect whether haptics are perceptible, so they remain
a secondary feedback channel.

This acceptance also freezes the observed placement interaction in place of
the earlier candidate-direction sketch: select a rack piece, use the explicit
Rotate control when needed, then tap a board cell to commit. Legal corridors,
the selected piece glyph, rejection feedback, the persistent prompt, and free
Undo communicate placement state; a separate pre-commit route ghost and
tap-to-rotate board gesture are not part of the approved MVP.

The approved G0 contract called for at least 20 representative adult testers.
That sample was not run: this decision is based on owner-led observation across
the prototype and two bounded refinements. The owner accepts that limitation
for G1. The result is a product-direction decision, not market proof, and no
aggregate comprehension, replay, retry, or satisfaction percentage is claimed.

G1 GO closes the prototype experiment and advances the runbook to the separate
S3 production-commitment gate. It does not by itself authorize a permanent
public identity or package, production signing, Play app/configuration changes,
paid services, store submission, or publication.

## S3 approved production contract

The owner amended and otherwise accepted the recommended S3 contract on
2026-08-31, authorizing durable repository production work with maximum
legitimate audience and launch-market reach.

- Use the public name **Route Forge** and permanent Android application ID
  `com.polarthread.routeforge`. Public-search checks found no evidence of that
  package on 2026-08-31, but only Play/Android package registration can reserve
  it.
- Target ages **6+**, selecting Play's 6–8, 9–12, 13–15, 16–17, and 18+
  groups. This makes Route Forge a mixed child/adult product and requires full
  Google Play Families-policy compliance, an accurate privacy policy,
  child-appropriate content, and compatible data/SDK behavior. Ages 5 and
  under remain excluded because the current spatial-planning challenge and
  text-bearing interface were not designed or validated for preschool users.
- Make the free app available in every Google Play-supported country/region
  where the exact release can legally and compliantly be distributed. English
  remains the default product and listing language until localization scope is
  separately approved. Revalidate live Console availability and
  country-specific obligations before release rather than assuming every
  territory remains eligible.
- Support Android API 24+ portrait phones and foldable inner/outer displays.
  Android remains the only release target.
- Release v1 free with no ads, purchases, accounts, analytics, or network
  service. Local settings and puzzle progress are the only persisted data.
  Any later SDK, data, ad, billing, or price change reopens the audience,
  monetization, and compliance contract.
- Ship only original game code, visuals, and audio plus compliant declared
  open-source dependencies. Record dependency licences before G2.

This approval authorizes the permanent repository identity and production-MVP
work. It does not authorize Play app creation, Play App Signing, upload-key
generation, an upload, paid services, external configuration, or publication;
those actions retain their explicit runbook gates.
