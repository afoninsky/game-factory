# One Flip Ahead

Lifecycle status is owned by the release state for the current pubspec version
and must be read through `./tool/gf release status program-pulse`. The repository owns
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

Delivery credit is unique per dish within a kitchen, including a beat that
delivers one dish before another misses its deadline. Retrying that beat cannot
award the same dish again; starting a new kitchen resets the credit identities.

Arcade draws dishes from a deterministic run-scoped shuffled bag, avoiding
within-kitchen duplicates and immediate repeats where possible. Every
turntable can be prepared before its dish arrives, while Step keeps its
just-in-time interaction. Incoming dishes travel down the order conveyor and
into their source feeder. After each successful non-tutorial Arcade delivery,
decision and movement cadence shorten by 0.5%, capped at 72% of their starting
duration, without level announcements. Arcade awards 100 points per unique
dish and a 200-point clean-kitchen bonus; its HUD and result screen expose only
the total. Step scoring and cadence are unchanged.

Menus keep equal control widths and readable text; short viewports and large
text scroll menus and results without scaling down their touch targets. The
board reserves the system inset and HUD area above its destination tables.
Targets show full-color dishes, stack shared orders, and mark delivery with a
check. Pause and result overlays hide the obscured board from accessibility.

The cosmetic review revision uses quiet warm tiles, enamel turntables with
directional arrows, and consistent intact/cracked plate marks. Home keeps its
three equal-sized buttons with Play emphasized; submenu headings clear the
awning. Pause and results share cream panels, with the final score emphasized
above the existing local leaderboard. Score displays fit constrained widths
while preserving their complete semantic labels. Rules, timing, input geometry,
food identities, audio, and platform behavior are unchanged.

The original music uses aligned sixteen-second 120 BPM stems with soft chord
and brush textures. Each decoded mono stem is 705,600 bytes. Music continues
across kitchen clears; settings and lifecycle still control it independently
of effects. The store, Android, and web launcher icon uses one large pizza from
the game's food vocabulary on the established warm tiled kitchen background.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf workflow status program-pulse --json
./tool/gf check program-pulse
./tool/gf preview program-pulse
./tool/gf build program-pulse android
```

## Platform feedback

The checked-in kitchen WAV files under Android's `res/raw` directory are the
single audio source for both artifacts. Android plays them through its native
game-audio channel; web packages the same files as Flutter assets and plays
them through browser media elements after a valid user gesture. Browser
autoplay policy may defer the music start until that gesture, but web retains
the same music, sound, settings, pause/resume, variation, and ducking semantics.
Haptics remain capability-dependent on both platforms.
