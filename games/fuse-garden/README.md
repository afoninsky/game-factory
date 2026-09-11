# Fuse Garden

Status: `DESIGN_APPROVED` playable prototype. The approved `Forecast Ash`
mechanic is implemented in shared Flutter/Flame source; release automation
remains inactive until the exact prototype receives an owner GO disposition.

## Prototype loop

- A deterministic 7×6 garden grows along one visible two-second forecast.
- Pressing a mature flower lifts and previews its whole connected vine and
  quadratic score; releasing sends a pruning spark through the cluster. Young
  growth clears, mature non-root growth leaves textured ash, and root beds can
  recover.
- Burning the mature forecast source cancels exactly that growth. The first
  five forecasts remain inside the breach ring so onboarding completes before
  failure pressure begins. A visible root forecast recovers sealed gardens.
- Reaching the outer ring ends the season; surviving 30 steps completes it.
  Results retain total score, best burn, ash, steps, seed, and the best score in
  the current app session.
- Touch, pointer, keyboard activation, drag-away cancellation, reduced motion,
  large text, portrait/wide layouts, semantic cell state, and lifecycle pause
  are included in this slice.

## Experience direction

The visual revision uses a full-screen sunlit garden rather than a dashboard
shell. Fruit trees, hedges, flower borders and paths frame a rich soil bed;
young plants grow from leafed stems into large multi-petal flowers with
deterministic color variation. Golden pollen carries the forecast, a thorn-and-
stone edge marks danger, and permanent ash has a cracked patch and broken-stem
silhouette. HUD, help and results use the same cream-paper, wood-sign and
botanical-wreath language. Press, propagation, petal reward and settling motion
are presentation-only and leave deterministic rules authoritative.

## Boundaries

- Keep the approved core mechanic and prototype contract in the
  `games-factory` workflow, storing its owner-reviewable brief through
  `games-factory-knowledge`; `docs/design/brief.md` is its stable repository
  locator. Keep the approved note content hash bound in that pointer and
  decision receipt; machine state and immutable receipts own later lifecycle
  status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Treat the generated package/name/profile as approved product intent but an
  inactive release contract until reviewed-prototype GO. Do not create Play
  state, signing material, SDKs, accounts, data collection, billing, ads,
  analytics, or store configuration before that disposition.
- Durable cold-launch save/recovery and authored audio remain deferred. The
  shared source requests light platform haptics for preview/commit, but their
  Android behavior remains unknown until device evidence exists.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf workflow status fuse-garden --json
./tool/gf deps
./tool/gf verify fuse-garden --profile prototype
./tool/gf preview fuse-garden
./tool/gf build fuse-garden android
```

`gf preview` compiles this same Flutter/Flame source for web on the Kubernetes
runner and exposes the verified build from a private, locked-down Docker static
server. It is the fast feedback artifact; it is not a separate web game.

The Android ID `com.polarthread.fuse_garden` is the approved publisher-prefix
proposal. The prototype must not be uploaded to Play; the later exact-artifact
GO disposition activates the bounded closed-testing contract.
