# Endless Blocks

Status: killed at G1 on 2026-08-31; retained as a non-publishable historical
framework experiment. No further owner, device, or release action is pending.

This is the first Games Factory capability prototype: an endless block-placement
game with an original rule that materially changes player decisions. The
generic product rationale comes from the read-only Obsidian note
`Work/GamesFactory/02 Clone experiment - candidate ranking.md`; this capsule is
the source of truth for the selected game's implementation.

## Core loop

- Place every shape from a three-piece hand onto a 9×9 board.
- Completing a row or column clears it. Consecutive clearing placements grow
  the line combo.
- Two numbered contract knots share a row or column. Clear through both within
  two hands to advance the contract chain; expiry resets only that chain.
- The run ends when none of the remaining pieces fits. Score, best score,
  settings, tutorial state, the exact board, hand, contract, and seeded random
  state are saved through Flutter restoration.
- Replay starts immediately and preserves the local best score.

## Controls

- Tap a hand shape, then tap the empty board area where it should land. For
  odd-sized shapes, the touched square is the center. A shape can also be
  dragged directly onto the board.
- First-run guidance demonstrates the two-tap control before explaining line
  clears and the optional paired-knot bonus. A live prompt advances from shape
  selection to board placement and reports rejected placements explicitly.
- Pause, help, sound, and haptic controls are Flutter overlays with semantic
  labels and 48-pixel minimum controls.
- The compact layout stacks status, Flame surface, and active contract. At
  780 logical pixels and above, status moves to a constrained side rail.

## Rules and state invariants

- Contract knots are always distinct and aligned on one row or column.
- A failed placement changes no gameplay state; the UI keeps the selected
  shape and asks the player to try another square.
- A completed contract refreshes to a full two-hand window. If it is completed
  on the last piece of a hand, the newly issued contract does not lose a hand.
- Save schema version 1 rejects malformed or incompatible data and starts a
  clean run instead of partially restoring it. Guide revisions are versioned
  independently so an upgraded guide can appear once without discarding a run.
- Random generation uses a serializable injected seed; gameplay correctness
  does not depend on frame timing.
- Plain Dart owns rules and snapshots, Flame owns the playable surface and
  pointer input, and Flutter owns restoration and semantic overlays.

The approved scope and validation thresholds are in
`docs/design/brief.md`. There is no account, backend, production monetization
SDK, analytics SDK, or network requirement in the debug prototype.

## Historical diagnostic commands

From the repository root:

```bash
./tool/gf check endless-blocks
./tool/gf build endless-blocks android
./tool/gf build endless-blocks web
./tool/gf build endless-blocks linux
```

Checks and builds run on Kubernetes. Do not schedule routine device or release
work for this stopped experiment.

The current Android ID, `dev.gamesfactory.prototype.endless_blocks`, is a local
placeholder. It is publishing-ineligible and must be replaced before any Play
Console app is created.
