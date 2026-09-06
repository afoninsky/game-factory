# Arcane Frontier

**Fresh agent:** begin with [the continuation handoff](docs/implementation/continuation.md)
and its canonical Obsidian index. Earlier design-stage handoffs are historical.

The current implementation is the connected
[training annex](docs/design/training-release.md), potentially reusable as
hideout training. The owner approved implementation and a private playable
release. The earlier seeded expedition remains deferred.

**Release 0.1.4:** [Play the Conservatory](https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.4/)
or [download the Android APK](https://games.internal.afoninsky.xyz/downloads/arcane-frontier/0.1.4/apk).
[Verification and runtime captures](docs/evidence/conservatory-ordered/verification.md)
record 145 passing tests, independent review and physical Pixel evidence.
[Version 0.1.3](https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.3/)
remains available with its original training save.

The current source implements the owner-selected Conservatory Instrument UI
and ordered training cycles, preserving the illustrated top-down world.
This is a personal project for fun. The working name and local Android identity
carry no Google Play publishing authorization.

## Playable scope

The dusk glasshouse menu offers **Test**; Play and Settings are visibly disabled.
Test opens or resumes six connected areas: the Hearth, Matter workshop, Spell
gallery, Waterworks, Proving Ground and a three-chamber Field course. Spell
lecterns prepare three registered spells; summoning instruments select one to
three registered creatures. The material device places registered terrain and
movable props in the workshop. Room resets restore resources and abort the live
exercise. Devices and resets are explicit saved setup transitions, not paid
world steps. The study archive retains the earlier laboratory separately.

Crates and stones move through eight-direction Force magic. Physical pushing
is unavailable in the new annex.
Crates burn; stones can weight plates to open gates. Pursuers, charging boars,
ranged sentinels and territorial wardens join the original two creatures.
Attacks commit to visible intentions; successful Force interrupts them, while
blocked Force does not. The field course offers specimen recovery and return.

Eight resettable studies cover roots, spreading fire and a fragile sample,
a water crossing, successful versus blocked Force, moving targets, competing
moves, and simultaneous lethal damage. Prepare three of six Heat/Cold/Force ×
Touch/Line spells. Recover and return a sample, or clear a diagnostic threat.
Optional hints introduce a safe experiment and the contrasting Force situations.

The Conservatory Instrument interface puts a portrait lens, health/focus and
actual conditions above the world, with three labeled spell medallions below.
The field guide groups character details, event history, observations, room
help, camera controls and preferences; devices use explicit draft/Apply/Cancel.

Tap a destination to follow a safe eight-direction path. Dangerous routes need
a second tap. Each tile resolves a saved cycle: the player acts, each surviving
enemy takes its previously announced response in persisted order, then hazards
advance once. Lethal magic prevents retaliation. Successfully displaced enemies
lose their response; blocked Force remains paid and does not interrupt. Earlier
movement can claim a contested tile. Inspection lists visible response order.
The eight archived studies retain their original simultaneous rules.

Travel uses 160ms linear motion without an added idle pause; reduced motion
retains a cancellable 120ms cadence. Newly perceived enemies, actual threats,
damage, blocked/newly hazardous routes and manual input stop automatic travel.
Five-cell occluded perception is independent of the camera. Reading, menus and
camera gestures are free; no walking route survives backgrounding or relaunch.

Select a spell, then tap an aligned tile to cast once. Touch reaches one cell;
Line reaches three, respecting stone, blocked corners and the exact target.
Force is the only object-displacement action. There are no player route arrows
or direction prompts. Use nearby devices, or Take/Return a specimen beneath the
hero, through contextual controls. Wait advances one complete cycle.

Drag to pan; pinch to zoom between 0.75× and 1.75× with a fixed world focal point.
The HUD stays fixed. New destinations restore follow; choosing spells retains
manual camera position. Recenter retains zoom. Labeled zoom controls in the
field guide provide an alternative to multitouch.
Keyboard arrows/WASD remain cardinal alternate controls. Controller development
is deferred; the existing mapping remains available without new qualification.

Phone, foldable, tablet and desktop layouts use the same touch actions. Reported
hinges keep the camera focus and HUD in an unobstructed pane while the background
fills the display. HUD targets are at least 48 logical pixels; map zoom scales the world while controls stay fixed. Generated illustrations,
material/light effects, local sound cues and bundled fonts retain Field Atlas's
accepted visual identity. The annex and eight studies remain authored and
resettable. Seeded expeditions, progression and systemic quests are future work.

## Implementation

The proposed next magic system is documented through the
[complete design](docs/design/magic-system.md),
[ruleset comparison](docs/design/magic-system-research.md) and
[experiment findings](docs/design/magic-system-findings.md) pointers.
Its [technical evidence and reproduction commands](docs/research/magic-system/README.md)
and [integration handoff](docs/research/magic-system/implementation-handoff.md)
belong to the research-only M1 revision; they are not shipped gameplay or an
accepted implementation contract.

- `lib/game/laboratory.dart`: immutable plain-Dart state, versioned resolver,
  validation, canonical save format and action identity. `ordered_cycle.dart`
  resolves ordered training while the original simultaneous studies remain.
- `lib/game/fixtures.dart`: authored contract fixtures and optional hints.
- `lib/game/training.dart`: connected annex layout and saved setup operations.
  `content_catalog.dart` defines shared spell, material and creature catalogues;
  device UI enumerates them. `inhabitants.dart` owns deterministic perception,
  pursuit and committed attack phases as part of the shared rules library.
- `lib/game/lab_game.dart`: Flame rendering, targeting, ambient motion and
  causal cycle playback. Render time never changes gameplay state.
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
  Ordered training uses `arcane_frontier.training.v2`, its own writer lock and
  Android `training-v2.json`. Schema 3 binds `ordered-v1` and persisted enemy
  response order. Setup advances revision; only paid cycles advance step.
  Entire cycles save before transient playback snapshots are exposed. Legacy
  training-v1 bytes and observations stay intact; the previous web version can
  still open its slot. Native old training is retained without an import route.
  New training never imports old rules or replaces a legacy study slot.
- `lib/game/pathfinding.dart`: safe-first equal-cost BFS over the physical rules.
- `lib/input/`: interruptible saved journeys, free modes and alternate controls.
- `art/production/2026-09-06/`, `tool/export_art.py`: generated masters, prompts,
  export provenance and deterministic owner-authorized image processing.
- `tool/generate_audio.py`: original offline-generated sound cues. No new runtime
  dependencies, CDN renderer, remote model, analytics, ads or backend.

The immutable approved contract is located through
[the design proposal pointer](docs/design/design-proposal.md). The workflow and
receipts record its later approval and implementation; the dated proposal is
preserved as the exact decision input. Historical P0.3 verification is recorded in the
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
