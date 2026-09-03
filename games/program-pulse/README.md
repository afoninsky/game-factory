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
vocabulary. A closing service ring and synchronized 120 BPM score announce each
automatic movement. Tap a round in-world turntable to rotate it, or swipe toward
the intended table, before every meal glides one conveyor segment. Destinations
are round dining tables with chairs and food artwork rather than product names.
A wrong table or collision breaks one visible plate, sends the meal through a
return chute, and restores only the failed decision beat.

The kitchen is an edge-to-edge canvas with no bottom advance button. The start
screen exposes Play, Difficulty, and Settings; music, sounds, and haptics are
independent persistent local controls. Original generated base/percussion stems
stay on one musical grid while difficulty and streak change intensity. Rules
remain driven by the deterministic service scheduler, so muting music cannot
change gameplay.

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
deadline results retain distinct visual and semantic identities. Debug evidence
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
