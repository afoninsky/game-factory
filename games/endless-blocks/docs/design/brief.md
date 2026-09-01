# Endless Blocks design brief

Status: G0 passed on 2026-08-31. Signal Loom and the complete prototype contract
below are owner-approved for implementation.

Historical outcome: the owner recorded G1 KILL on 2026-08-31. The tester-count
and post-GO decision language below is retained only as evidence of the original
experiment; it must not trigger more owner, device, or release work. Current
games follow the two-interaction contract in
`docs/development/release-workflow.md`.

## Player promise

Place a small hand of shapes onto a compact board, clear complete lines, and
extend a score-driven run through fast, readable decisions. A new player should
understand the core action in under one minute and want to start another run
without coaching.

The reference category proves demand only. The prototype will not copy another
game's board dimensions, piece cadence, scoring, assets, interface, effects,
audio, title, or store presentation.

## Design options

All three options use deterministic plain-Dart rules, drag placement on a
portrait board, non-color status cues, and an original geometric presentation.
The working names are prototype labels, not permanent public titles.

### Option A — Signal Loom (selected)

Owner decision: selected on 2026-08-31 as the prototype mechanic and visual/UX
direction.

**Player-facing rule:** Two marked contract cells appear for each two-hand
window. Clear a row or column through both cells before the window expires to
complete the contract and advance the contract chain.

- A normal placement now competes between preserving open space and routing a
  near-term clear through the two marked cells.
- Ordinary line clears score normally. Each completed contract adds a rising
  chain bonus; expiry resets only the contract chain and never adds a blocker.
- The HUD needs two target glyphs and a two-hand countdown. The first-run
  tutorial can demonstrate the rule in one forced placement.
- Visual direction: a dark woven grid, warm ivory blocks, cyan route traces,
  and amber contract rings. Targets use ring/number glyphs as well as color.
- Trade-off: this is the smallest, clearest experiment, but target contracts
  were already suggested in the portfolio research and therefore need strong
  original tuning and expression.

### Option B — Echo Mosaic

**Player-facing rule:** Cleared cells remain as outlined echoes for two hands.
Clear a later line through at least one echo to keep an escalating echo chain;
a clear elsewhere starts a new chain.

- Placements must connect future clears to recent cleared space rather than
  treating every empty cell as equivalent.
- Ordinary clears always count. Connected clears multiply the chain; an
  unconnected clear resets the multiplier without damaging the board.
- Echoes use an outlined ring texture and age pips, so their state does not
  depend on hue.
- Visual direction: warm paper, ink-stamped tiles, and a restrained ripple
  animation that leaves visible stamped outlines.
- Trade-off: failure is gentle and implementation is cheap, but testing must
  prove that the echo rule changes decisions often enough to be a real
  differentiator rather than decorative combo scoring.

### Option C — Tide Foundry

**Player-facing rule:** After every three-piece hand, all occupied cells shift
one square in the previewed cardinal direction. A block pushed beyond the board
ends the run.

- Every placement must account for both immediate line clears and the next
  board shift; the direction follows a visible clockwise cycle rather than
  hidden randomness.
- Clears score before the shift. Surviving consecutive shifts builds a pressure
  bonus; edge overflow is the normal failure condition.
- Direction is shown with a large arrow, edge label, and board-side motion
  preview, with reduced-motion animation available.
- Visual direction: deep teal metal, copper blocks, and a bright edge-pressure
  rail that makes the next shift readable at a glance.
- Trade-off: this is the strongest rules-level departure, but it carries the
  highest tutorial, generator-balancing, animation, and frustration risk.

## Recommended prototype contract

### Player and market hypothesis

- General casual puzzle players aged 13 and older; the product is not directed
  at children. Prototype recruiting excludes children.
- English-only prototype with Netherlands-first recruitment and optional
  English-speaking remote testers. Production countries and localizations are
  deliberately deferred until production commitment.

### Behavioral scope

- A 9×9 board, a hand of three independently generated polyominoes, and
  row/column clears only.
- The selected differentiator, original piece distribution and scoring,
  deterministic seeded generation, drag preview, valid-placement feedback,
  combo feedback, game-over detection, and immediate replay.
- One-screen first-run tutorial, pause/help, sound and haptics settings, local
  best score, resumable in-progress round, and safe reset after process death.
- Android API 24+ phones and tablets in portrait. Prototype evidence includes
  both surfaces of the Honor V5 foldable; web and Linux remain development
  build surfaces rather than promised player platforms.

### Non-goals

- No account, backend, leaderboard, daily challenge, currency, skin store,
  event calendar, authored level campaign, social feature, or cloud save.
- No production ads, billing, consent, analytics, crash reporting, or remote
  configuration before G1.
- No permanent public title/package, Play app, signing material, store listing,
  tester recruitment, or other durable publishing state before G1 GO.

### Monetization and data hypotheses

- Prototype gameplay is complete with no monetization or network access.
- If G1 passes, evaluate one optional rewarded continue or hand reroll. Packaged
  automatic interstitials remain off. A future No Interrupting Ads entitlement
  would cover automatic ads but not an explicitly chosen reward.
- The prototype stores only settings, best score, and a versioned local run
  snapshot. It requests no production SDK permissions and collects no personal
  data. A canonical data/observability contract is due before S4.

## Success, pivot, and kill criteria

Use at least 20 representative adult testers on an identified prototype build.
Do not treat the sample as market proof.

**GO** requires all of the following:

- at least 60% explain both the base loop and selected differentiator after
  their first round without coaching;
- the median tester voluntarily starts at least three rounds;
- at least 60% can describe one placement decision changed by the
  differentiator;
- fewer than 3 of 20 independently describe the game as an identifiable reskin;
- no unresolved technical issue invalidates the observation.

**PIVOT** when exactly one criterion misses and observation/interviews identify
one bounded mechanic, tutorial, or tuning change worth retesting.

**KILL** when two or more criteria miss, the differentiator does not
meaningfully change placement decisions, or one bounded pivot still fails the
same criterion. A kill ends this release runbook before production investment.

## IP and asset assumptions

- The prototype uses only repo-created geometric/vector presentation and
  generated or separately licensed audio with provenance recorded before use.
- Reference games may inform the abstract placement/clear genre only. Do not
  extract or reproduce their assets, copy, timings, scoring constants, board,
  piece distribution, interface, effects, title, or listing.
- A permanent title, icon, package, and public creative direction are separate
  human decisions after G1 GO.

## G0 owner decision

- [x] Select option A, B, or C, or record a precise amendment — Signal Loom.
- [x] Approve the player/market, device, MVP, and non-goal hypotheses.
- [x] Approve the success, pivot, and kill criteria.
- [x] Approve the IP/licence assumptions.
- [x] HUMAN G0 PASS — design and prototype contract approved on 2026-08-31.

## G1 observed result

Owner observation on the revised-guide Honor V5 build found that the base loop
still offers no meaningful challenge, placement decision, or satisfying reward:
play feels like clicking shapes onto open board cells. The paired-knot contract
does not materially alter those decisions. This directly meets the approved
KILL criterion above rather than the bounded PIVOT criterion.

- [x] HUMAN G1 KILL — confirmed by the owner on 2026-08-31.

The same observation found that enabled in-game feedback controls did not
produce perceptible feedback. Device evidence separates this from gameplay:

- Signal Loom issued haptic requests, but Honor recorded each as
  `ignored_for_settings`; the phone reports `haptic_feedback_enabled=0`.
- The phone reports `sound_effects_enabled=0`, and this prototype uses the
  optional system click effect rather than bundled game audio.

Do not add production audio machinery to this failed prototype before the G1
disposition. A future approved game should use authored/bundled game audio on
the media stream and describe haptics as subject to device policy.

### Separate successor concept, not a bounded pivot

The owner requested a new design exercise after closing this release. Reopen G0
under a new prototype contract: make routing the mandatory puzzle rather than a line-clear
bonus. Generate each round from a known-solvable route between two knots; give
the player a small set of rotatable shapes and a strict placement budget;
success visibly completes and clears the route, while wrong placements consume
space or strikes. This changes the core rules and validation target enough that
it must not inherit the current G0 approval or G1 evidence.
