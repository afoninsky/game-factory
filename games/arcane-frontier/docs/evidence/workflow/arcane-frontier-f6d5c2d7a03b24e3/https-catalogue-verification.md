# HTTPS catalogue verification

Date: 2026-09-08

## Outcome

The Arcane Frontier playable prototype is available from the private HTTPS
catalogue at:

`https://games.internal.afoninsky.xyz/play/arcane-frontier/0.2.0-worktree.aafoninskiy-arcane-frontier-playable-prototype.71fa56f7/`

The reported save-ownership screen was caused by opening the prior preview on a
remote plain-HTTP origin. Web Locks are unavailable there because it is not a
secure browser context. The private catalogue supplies HTTPS and preserves the
existing exclusive-writer save contract; the application does not bypass or
weaken ownership.

## Bound source and artifact

- Git commit: `71fa56f78c1cea5221993c5065c8b1fbad78f83c`
- Web source archive: `cd34cd3b2ec390934a03d42c93761bcdd5016a663aa1b77bd93373df393e69c6`
- Product source: `8257df29e14fe0ac8f8af4785c4effd0390f4f2c7c48d1d95a76990251f95d57`
- Web artifact SHA-256: `2661e44f1901a6e2b212d9a3f4e83b36fac801cb530da4485967c1d877d0f8f2`
- Build run: `gf-20260908T162626Z-1504647-23829`

The catalogue container discovers this artifact through read-only repository
and worktree mounts. This is an internal browser prototype deployment, not an
Android, Google Play, signing, public-production, audience, capability, or
monetization transition.

## Verification

- `./tool/gf preview arcane-frontier`: healthy; current source; verified
  artifact; Flutter runtime and HTTP checks passed.
- `./tool/gf verify arcane-frontier --profile prototype`: `READY`.
- Save bridge Node suite: 6/6 tests passed, including exclusive ownership,
  transient reacquisition, and fail-closed behavior without Web Locks.
- Full game suite: 329 tests passed; static analysis reported no issues.
- A headless Chromium run against the exact HTTPS URL completed menu, new
  expedition, refuge, travel to Buried Glasshouse, committed Wait, persistence,
  cold page reload, and Continue from the byte-identical save.
- Browser result: secure context `true`; Web Locks `true`; save round trip
  `true`; zero runtime errors; zero undersized semantic controls.
- Browser result SHA-256: `16e61ef0a0ed54fe27d3c79917a103282c40a770e78dcd2d398d50c507591ece`.
- Continued-state screenshot SHA-256:
  `00dc14f8257a5d08c369b28786f1d36751930d0c37971ae71735d8da641628b9`.

The verifier now sends real pointer input to Flutter instead of treating a DOM
`.click()` on the accessibility overlay as proof that the game handled the
interaction. On failure it records the visible state and Web Lock state, which
prevents a synthetic-input miss from being misdiagnosed as a save failure.
