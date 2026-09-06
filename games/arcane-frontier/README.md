# Arcane Frontier

Private P0 magic laboratory, using the approved illustrated top-down presentation
and simultaneous action steps. This is a personal project for fun. The working
name and local Android identity carry no publishing authorization.

## Playable scope

Eight resettable studies cover roots, spreading fire and a fragile sample,
a water crossing, successful versus blocked Force, moving targets, competing
moves, and simultaneous lethal damage. Prepare three of six Heat/Cold/Force ×
Touch/Line spells. Recover and return a sample, or clear a diagnostic threat.
Optional hints introduce a safe experiment and the contrasting Force situations.

Touch directions move once per press; select a spell to aim, then Cast. Adjacent
board taps preview a move for confirmation; distant taps inspect. Aim, Inspect,
Journal and settings are free. Wait deliberately commits one shared step.
Keyboard arrows/WASD move or aim, R enters/commits Aim, Enter confirms, Space
waits (or casts while aiming), I inspects, J opens the journal and Escape backs
out. Xbox-position controls use D-pad/left stick, RT, A/B/X/Y, LB/RB, LT, View
and Menu through the same semantic actions. Hold-repeat is disabled. Settings
include confirmation movement, handedness, reduced motion, sound and prompt
family; remapping remains deferred.

P0.2 uses the Field Atlas interface, generated illustrations exported with real
alpha and directional motion frames, material/light effects, local sound cues,
and bundled Alegreya/Source Sans 3 fonts. Phone, foldable, tablet and desktop
layouts preserve complete touch controls; reported hinges keep essential content
in unobstructed panes. The eight studies remain fixed/resettable. No XP,
permanent rewards, procedural expedition or local generative model is added.

## Implementation

- `lib/game/laboratory.dart`: immutable plain-Dart state, shared-step resolver,
  validation, canonical save format and action identity.
- `lib/game/fixtures.dart`: authored contract fixtures and optional hints.
- `lib/game/lab_game.dart`: Flame rendering, targeting, ambient motion and
  concurrent impact feedback. Render time never changes gameplay state.
- `lib/ui/lab_screen.dart`: Flutter controls, semantic inspection and previews,
  preparation, recovery and adaptive layout; `lib/ui/atlas_theme.dart` owns tokens
  and stable accessible button labels.
- `lib/session.dart` and `lib/platform/`: serialized persistence; an entire step
  is saved before it appears. Web owns the `arcane_frontier.p0.2.v1` slot through
  an exclusive Web Lock and imports the validated old P0 slot only if absent.
  Android uses its compatible AtomicFile with sync and committed readback.
  Corrupt data is preserved; unsupported durable storage offers explicit unsaved
  practice. Background views release ownership and reacquire/reload on resume.
- `lib/input/`: shared semantic controls, free modes, fresh-press gamepad filtering.
- `art/production/2026-09-06/`, `tool/export_art.py`: generated masters, prompts,
  export provenance and deterministic owner-authorized image processing.
- `tool/generate_audio.py`: original offline-generated sound cues. No new runtime
  dependencies, CDN renderer, remote model, analytics, ads or backend.

The immutable approved contract is located through
[the design proposal pointer](docs/design/design-proposal.md). The workflow and
receipts record its later approval and implementation; the dated proposal is
preserved as the exact decision input. P0.2 technical verification is recorded in the
[verification report](docs/evidence/p02/verification.md); `docs/evidence/p0/`
retains the earlier proof.

The [Field Atlas contract](docs/design/web-prototype-contract.md) owns P0.2's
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
