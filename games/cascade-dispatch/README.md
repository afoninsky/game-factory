# Cascade Dispatch

Status: `DESIGN_PENDING` debug prototype scaffold. It is not publishing
eligible and contains no approved game-specific mechanic yet.

## Boundaries

- Create and approve the core mechanic and prototype contract through the
  `games-factory` workflow, storing its owner-reviewable brief through
  `games-factory-knowledge`; `docs/design/brief.md` is its stable repository
  locator. Keep the approved note content hash bound in that pointer and
  decision receipt; machine state and immutable receipts own later lifecycle
  status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Treat the generated package/name/profile as an inactive proposal in the first
  design packet. Do not create Play state, signing material, SDKs, accounts,
  data collection, billing, ads, analytics, or store configuration before it is
  approved.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf workflow status cascade-dispatch --json
./tool/gf deps
./tool/gf verify cascade-dispatch --profile prototype
./tool/gf preview cascade-dispatch
./tool/gf build cascade-dispatch android
```

`gf preview` compiles this same Flutter/Flame source for web on the Kubernetes
runner and exposes the verified build from a private, locked-down Docker static
server. It is the fast feedback artifact; it is not a separate web game.

The Android ID `com.polarthread.cascade_dispatch` is the publisher-prefix proposal. The scaffold is
still publishing-ineligible and must never be uploaded to Play. Initialize the
inactive release state and record the owner design decision before enabling it;
the later reviewed-prototype GO activates external authority.
