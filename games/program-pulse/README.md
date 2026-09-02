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

The first screen teaches command-before-movement with a one-switch tutorial.
Tap a switch cell on the beat timeline to add or remove a flip, then run the
program. Playback highlights the executed flips and traversed edges one beat at
a time. A failure freezes on its causal beat with pulse identities, attempted
route, and switch states; the scrubber reconstructs earlier immutable beats.

Easy, Normal, and Hard boards are rebuilt from versioned seeds and rejected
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
