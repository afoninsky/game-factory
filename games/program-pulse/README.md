# One Flip Ahead

Lifecycle status is owned by
`docs/releases/0.1.1/release-state.json`. The approved deterministic rules,
bounded minimum-command solver, seeded boards, session controller, timeline,
Flame network view, beat playback, failure scrubber, and result loop form the
integrated prototype. One Flip Ahead and
`com.polarthread.one_flip_ahead` are the approved market-screened identity.
The release contract remains inactive until the exact reviewed prototype earns
an owner GO disposition.

## Boundaries

- Keep the approved `docs/design/brief.md` byte-stable. Machine state and
  immutable receipts own later lifecycle status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Do not create Play state, signing material, SDKs, accounts, data collection,
  billing, ads, analytics, or store configuration before a reviewed prototype
  GO activates the exact bounded release contract.

## Deterministic core

`OneFlipAheadRules.run` validates an immutable puzzle and command plan, applies
all flips before simultaneous movement, and returns immutable per-beat snapshots
for playback and scrubbing. `OneFlipAheadSolver.solve` searches command plans in
minimum-size order under an explicit plan limit; it never reports an exhausted
search as proof that a puzzle is unsolvable.

Core tests cover persistent switches, distinct same-beat flips, collision
precedence, wrong exits, deadlines, delivered-pulse removal, future-command
grading, deterministic replay, invalid plans/graphs, and solver outcomes.

## Playable prototype

The presentation uses a physical serving kitchen rather than software or graph
vocabulary. Select a bell, then tap a round in-world turntable to schedule a
`TURN` before every meal advances on its conveyor. Playback shows the bell,
rotation, and meal movement in order. Destinations are round dining tables with
chairs and named place settings. A failure freezes on its causal bell with the
meal, wrong table or collision, and turntable states; the scrubber reconstructs
earlier immutable beats.

Generated kitchens draw a seed-stable subset from 12 visually distinct foods:
pizza, ramen, sushi, cake, burger and fries, grilled fish, tacos, roast chicken,
croissant, waffles, kebabs, and sundae. Tutorial and Starter use two unique
foods, Rush uses three, and Chef uses four. Selection is without replacement;
replaying the same seed preserves the menu while a new kitchen reshuffles it.

Starter, Rush, and Chef boards are rebuilt from versioned seeds and rejected
unless bounded solving proves a non-zero minimum program. Rejected candidates
recover to a solver-verified known-good seed. The validator proves pulse, exit,
switch, beat, command-capacity, persistent-state, and collision relevance; a
separate policy suite rejects idle, fixed-position, target-blind, timing-blind,
always-first-switch, and command-spam strategies. Collision, wrong-exit, and
deadline results each have distinct text and icon identities. Debug evidence
stays in memory and contains no SDK or network transport.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf check program-pulse
./tool/gf build program-pulse android
```

The Android ID `com.polarthread.one_flip_ahead` matches the approved public
name. The build must not be uploaded to Play until independent review, exact
device feedback, and a GO disposition activate external authority.
