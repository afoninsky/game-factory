# Arcane Frontier

**Fresh agent:** begin with [the continuation handoff](docs/implementation/continuation.md)
and its canonical Obsidian index. Earlier design-stage handoffs are historical.

The current implementation is the connected
[training annex](docs/design/training-release.md), potentially reusable as
hideout training. The owner approved implementation and a private playable
release. The earlier seeded expedition remains deferred.

**Version 0.1.3:** [Play the training annex](https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.3/)
or [download the Android APK](https://games.internal.afoninsky.xyz/downloads/arcane-frontier/0.1.3/apk).
[Verification and runtime captures](docs/evidence/training-annex/verification.md)
record 99 passing tests, independent review and Pixel save/lifecycle checks.

Private P0 magic laboratory, using the approved illustrated top-down presentation
and simultaneous action steps. This is a personal project for fun. The working
name and local Android identity carry no publishing authorization.

## Playable scope

The dusk glasshouse menu offers **Test**; Play and Settings are visibly disabled.
Test opens or resumes six connected areas: the Hearth, Matter workshop, Spell
gallery, Waterworks, Proving Ground and a three-chamber Field course. Spell
lecterns prepare three registered spells; summoning instruments select one to
three registered creatures. The material device places registered terrain and
movable props in the workshop. Room resets restore resources and abort the live
exercise. Devices and resets are explicit saved setup transitions, not paid
world steps. The study archive retains the earlier laboratory separately.

Crates and stones accept physical cardinal pushes or eight-direction Force.
Crates burn; stones can weight plates to open gates. Pursuers, charging boars,
ranged sentinels and territorial wardens join the original two creatures.
Attacks commit to visible intentions; successful Force interrupts them, while
blocked Force does not. The field course offers specimen recovery and return.

Eight resettable studies cover roots, spreading fire and a fragile sample,
a water crossing, successful versus blocked Force, moving targets, competing
moves, and simultaneous lethal damage. Prepare three of six Heat/Cold/Force ×
Touch/Line spells. Recover and return a sample, or clear a diagnostic threat.
Optional hints introduce a safe experiment and the contrasting Force situations.

P0.3 fills the viewport with the illustrated world and overlays a small resource
HUD and action kit. Tap a tile to follow the shortest safe eight-direction path;
if only a dangerous route exists, tap again to accept the risk. Each tile is one
saved shared step. Walls, roots and occupied corners prevent diagonal squeezing.
Walking stops when danger changes, input interrupts it, a menu opens, saving
fails or the app backgrounds. No route is persisted or resumed automatically.

Select a spell, then tap an aligned tile to cast once in any of eight directions.
Touch reaches one cell; Line reaches three, stopping at stone and stone corners.
Inspect is free. To collect or return a specimen, stand on it, select Interact,
then tap your tile. Wait deliberately advances one shared step. Drag pans and
Recenter restores the view. Menus and the journal leave the world paused.
Keyboard arrows/WASD remain cardinal alternate controls. Controller development
is deferred; the existing mapping remains available without new qualification.

Phone, foldable, tablet and desktop layouts use the same touch actions. Reported
hinges keep the camera focus and HUD in an unobstructed pane while the background
fills the display. HUD targets are at least 48 logical pixels; compact spell
views can use 32-pixel world tiles with pan/recenter. Generated illustrations,
material/light effects, local sound cues and bundled fonts retain Field Atlas's
accepted visual identity. The annex and eight studies remain authored and
resettable. Seeded expeditions, progression and systemic quests are future work.

## Implementation

- `lib/game/laboratory.dart`: immutable plain-Dart state, shared-step resolver,
  validation, canonical save format and action identity.
- `lib/game/fixtures.dart`: authored contract fixtures and optional hints.
- `lib/game/training.dart`: connected annex layout and saved setup operations.
  `content_catalog.dart` defines shared spell, material and creature catalogues;
  device UI enumerates them. `inhabitants.dart` owns deterministic perception,
  pursuit and committed attack phases as part of the shared rules library.
- `lib/game/lab_game.dart`: Flame rendering, targeting, ambient motion and
  concurrent impact feedback. Render time never changes gameplay state.
- `lib/ui/lab_screen.dart`: Flutter controls, semantic inspection and previews,
  preparation, recovery and adaptive layout; `lib/ui/atlas_theme.dart` owns tokens
  and stable accessible button labels.
- `lib/session.dart` and `lib/platform/`: serialized persistence; an entire step
  is saved before it appears. Web owns the `arcane_frontier.p0.3.v1` slot through
  an exclusive Web Lock and imports validated P0.2 (then P0) only when absent.
  Android writes a separate P0.3 AtomicFile with sync/readback and reads the
  older file only if the new file is absent. Older slots are left unchanged.
  Corrupt data is preserved; unsupported durable storage offers explicit unsaved
  practice. Background views release ownership and reacquire/reload on resume.
  Training uses `arcane_frontier.training.v1` with its own writer lock and
  Android `training-v1.json`. Schema 2 saves features and AI state; revision
  advances for both setup and paid actions while step counts only paid actions.
  Training never imports or replaces a legacy study slot.
- `lib/game/pathfinding.dart`: safe-first equal-cost BFS over the physical rules.
- `lib/input/`: interruptible saved journeys, free modes and alternate controls.
- `art/production/2026-09-06/`, `tool/export_art.py`: generated masters, prompts,
  export provenance and deterministic owner-authorized image processing.
- `tool/generate_audio.py`: original offline-generated sound cues. No new runtime
  dependencies, CDN renderer, remote model, analytics, ads or backend.

The immutable approved contract is located through
[the design proposal pointer](docs/design/design-proposal.md). The workflow and
receipts record its later approval and implementation; the dated proposal is
preserved as the exact decision input. Current P0.3 technical verification is recorded in the
[verification report](docs/evidence/p03/verification.md);
[P0.2 evidence](docs/evidence/p02/verification.md) and `docs/evidence/p0/`
retain the earlier proof.

The [mobile exploration contract](docs/design/mobile-exploration.md) owns P0.3's
requested changes and future environment/quest/enemy direction. The
[Field Atlas contract](docs/design/web-prototype-contract.md) retains P0.2's
accepted scope. Its [technical handoff](docs/implementation/field-atlas-handoff.md)
owns source and catalogue integration. The original B v1 art reference remains
unchanged; runtime captures are review candidates, not replacement baselines.

## Commands

Run from this game's bound linked worktree root. Heavy operations execute in
Kubernetes; no local compilation fallback is used.

```bash
./tool/gf workflow status arcane-frontier --json
./tool/gf verify arcane-frontier --profile prototype
./tool/gf preview arcane-frontier
./tool/gf preview status arcane-frontier --json
./tool/gf build arcane-frontier android
```

Web and Android compile the same Flutter/Flame source. The private preview is a
feedback surface. Automated checks and agent review do not establish player
comprehension, fun, balance over long play, or readiness for the larger sandbox.
