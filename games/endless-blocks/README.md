# Endless Blocks

Status: non-publishable implementation scaffold.

This is the first Games Factory capability prototype: an endless block-placement
game with an original rule that must materially change player decisions. The
generic product rationale comes from the read-only Obsidian note
`Work/GamesFactory/02 Clone experiment - candidate ranking.md`; this capsule is
the source of truth for the selected game's implementation.

## Prototype contract

- Offline, single-player, short-session, score-chasing loop.
- Original grid rules, piece distribution, scoring, visual identity, copy,
  sound, and effects.
- Drag preview, valid-placement feedback, line clearing, combo scoring,
  game-over detection, resume, local best score, tutorial, and sound/haptics
  settings are the intended MVP surface.
- No account, backend, leaderboard, daily challenge, currency, skin store,
  event calendar, or production monetization SDK in the gameplay prototype.
- Never copy another game's assets, levels, UI, timing, title, listing, or
  distinctive presentation.

## Open design gate

Before implementing any gameplay, record the owner-approved decision-changing
differentiator in `docs/design/brief.md`. A target-cell contract mechanic is one
researched example, not an approved default. Agents must not silently choose it
or turn a cosmetic reskin into the differentiator.

## Intended code seams

- Plain Dart: immutable board/run state, placements, clears, scoring, piece
  generation, save snapshots, clocks, and seeded randomness.
- Flame: board components, drag input, animation, particles, sound, and haptic
  triggers.
- Flutter overlays: tutorial, pause/settings, results, consent, purchases, and
  other semantic UI.

Keep game rules runnable without a display and without vendor SDKs.

## Commands

From the repository root:

```bash
./tool/gf check endless-blocks
./tool/gf build endless-blocks android
./tool/gf build endless-blocks web
./tool/gf build endless-blocks linux
./tool/gf device smoke endless-blocks
```

Checks and builds run on Kubernetes; the smoke command installs the returned
debug APK on the repository's default physical Android device.

The current Android ID, `dev.gamesfactory.prototype.endless_blocks`, is a local
placeholder. It is publishing-ineligible and must be replaced before any Play
Console app is created.
