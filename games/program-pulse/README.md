# One Flip Ahead

Lifecycle status is owned by `docs/releases/0.1.1/release-state.json` and must
be read through `./tool/gf release status program-pulse`. The repository owns
the deterministic rules, bounded solver, session controller, Flutter/Flame
composition, platform adapters, tests, and packaging. Owner-reviewable loop,
player, presentation, content, and identity decisions live at the Obsidian note
located by [`docs/design/brief.md`](docs/design/brief.md).

## Boundaries

- Keep design locators reconciled through `games-factory-knowledge`. Machine
  state and immutable receipts own lifecycle status and authority.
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

## Implementation surface

Arcade and Step compose the same rule engine, snapshots, generated boards,
session state, persistence, and presentation components. Versioned seeded-board
validation requires a solver-proved non-zero minimum program and falls back to
a known-good seed. Policy tests reject idle, target-blind, timing-blind, fixed-
position, always-first-switch, and command-spam strategies. Debug evidence stays
in memory and has no SDK or network transport.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf workflow status program-pulse --json
./tool/gf check program-pulse
./tool/gf preview program-pulse
./tool/gf build program-pulse android
```
