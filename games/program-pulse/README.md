# Program Pulse

Status: `DESIGN_PENDING` debug prototype scaffold. It is not publishing
eligible and contains no approved game-specific mechanic yet. Program Pulse
and `com.polarthread.program_pulse` are working identifiers; the approved brief
requires market naming research and a matching package replacement after the
core mechanic works and before integrated prototype review.

## Boundaries

- Record and approve the core mechanic and prototype contract in
  `docs/design/brief.md` before implementing game-specific gameplay. Once its
  decision receipt is recorded, keep that brief byte-stable; machine state and
  immutable receipts own later lifecycle status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Treat the generated package/name/profile as an inactive proposal in the first
  design packet. Do not create Play state, signing material, SDKs, accounts,
  data collection, billing, ads, analytics, or store configuration before it is
  approved.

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
