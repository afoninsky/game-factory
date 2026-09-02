# Program Pulse

Lifecycle status is owned by
`docs/releases/0.1.0/release-state.json`. The approved deterministic core rules
and bounded minimum-command solver are implemented in
`lib/game/program_pulse_rules.dart`; the integrated playable surface is not yet
built. Program Pulse and `com.polarthread.program_pulse` remain working
identifiers. The approved brief requires market naming research and a matching
package replacement before integrated prototype review.

## Boundaries

- Record and approve the core mechanic and prototype contract in
  `docs/design/brief.md` before implementing game-specific gameplay. Once its
  decision receipt is recorded, keep that brief byte-stable; machine state and
  immutable receipts own later lifecycle status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Treat the working package/name as an inactive core-implementation identity.
  Do not create Play state, signing material, SDKs, accounts, data collection,
  billing, ads, analytics, or store configuration before the researched final
  name/package is exactly approved.

## Deterministic core

`ProgramPulseRules.run` validates an immutable puzzle and command plan, applies
all flips before simultaneous movement, and returns immutable per-beat snapshots
for playback and scrubbing. `ProgramPulseSolver.solve` searches command plans in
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

The working Android ID `com.polarthread.program_pulse` is a publisher-prefix
proposal for core implementation only. The scaffold is publishing-ineligible
and must never be uploaded to Play. The final market name and matching package
require a refreshed exact identity decision before the reviewed prototype;
only the later prototype GO activates external authority.
