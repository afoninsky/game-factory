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

Select Move or a spell, select a direction/cell, and confirm. Inspect, long press,
aim, open notes, or think without advancing the world. Observe deliberately
commits one step. Keyboard arrows aim, Enter confirms, Space observes, and Escape
cancels. Held keys do not repeat commitments.

The library can resume or replace the single saved study. Restart resets that
study, including resources and observations. No kill XP or permanent reward is
awarded. Procedural dungeons, persistent progression, inhabited worlds, and local
models remain later design stages. P0 is silent; art is original code-drawn
illustration suitable for evaluating readable mechanics, not a final asset pack.

## Implementation

- `lib/game/laboratory.dart`: immutable plain-Dart state, shared-step resolver,
  validation, canonical save format and action identity.
- `lib/game/fixtures.dart`: authored contract fixtures and optional hints.
- `lib/game/lab_game.dart`: Flame rendering, targeting, ambient motion and
  concurrent impact feedback. Render time never changes gameplay state.
- `lib/ui/lab_screen.dart`: Flutter controls, semantic inspection and previews,
  preparation, recovery and adaptive layout.
- `lib/session.dart` and `lib/platform/`: serialized persistence; an entire step
  is saved before it appears. Web uses one localStorage value; Android uses an
  AtomicFile with sync and committed readback. Uncertain writes require recovery.

The immutable approved contract is located through
[the design proposal pointer](docs/design/design-proposal.md). The workflow and
receipts record its later approval and implementation; the dated proposal is
preserved as the exact decision input. Current technical verification is recorded
under `docs/evidence/p0/`.

The next presentation revision is finalized in the
[Field Atlas web prototype contract](docs/design/web-prototype-contract.md).
Its [implementation handoff](docs/implementation/field-atlas-handoff.md) maps
that contract to the existing source and catalogue. These are implementation
requirements; the running P0 behavior described above has not yet changed.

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
