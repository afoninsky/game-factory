# One Flip Ahead

Lifecycle status is owned by
`docs/releases/0.1.1/release-state.json`. The approved deterministic core rules
and bounded minimum-command solver are implemented in
`lib/game/one_flip_ahead_rules.dart`; the integrated playable surface is not yet
built. One Flip Ahead and `com.polarthread.one_flip_ahead` are the
market-screened identity proposal. They remain publishing-ineligible until the
refreshed exact owner decision required before integrated prototype review.

## Boundaries

- Record and approve the core mechanic and prototype contract in
  `docs/design/brief.md` before implementing game-specific gameplay. Once its
  decision receipt is recorded, keep that brief byte-stable; machine state and
  immutable receipts own later lifecycle status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Treat the researched name/package as an inactive proposal. Do not create Play
  state, signing material, SDKs, accounts, data collection, billing, ads,
  analytics, or store configuration before it is exactly approved.

## Deterministic core

`OneFlipAheadRules.run` validates an immutable puzzle and command plan, applies
all flips before simultaneous movement, and returns immutable per-beat snapshots
for playback and scrubbing. `OneFlipAheadSolver.solve` searches command plans in
minimum-size order under an explicit plan limit; it never reports an exhausted
search as proof that a puzzle is unsolvable.

Core tests cover persistent switches, distinct same-beat flips, collision
precedence, wrong exits, deadlines, delivered-pulse removal, future-command
grading, deterministic replay, invalid plans/graphs, and solver outcomes.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf deps
./tool/gf verify program-pulse --profile prototype
./tool/gf build program-pulse android
```

The Android ID `com.polarthread.one_flip_ahead` matches the researched public
name. The scaffold is publishing-ineligible and must never be uploaded to Play
until the refreshed exact identity decision and later prototype GO activate
external authority.
