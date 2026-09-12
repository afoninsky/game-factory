# Fuse Garden

Status: `DESIGN_APPROVED` playable prototype. The approved `Forecast Ash`
mechanic is implemented in shared Flutter/Flame source; release automation
remains inactive until the exact prototype receives an owner GO disposition.

## Prototype loop

- A deterministic 7×6 garden grows along one visible, four-way two-second
  forecast. Every active state has a legal shown route; exhausting all routes
  immediately chokes the garden instead of leaving a dead clock.
- A persistent decision sign connects time to consequence as `BEST NOW → NEXT
  GROWTH → BEST AFTER`, showing opening buds and the exact harvest change. Its
  one recommendation says when waiting adds value, when waiting adds none, or
  when gathering the glowing flower is required to prevent a border loss. The
  numeric countdown and swelling young plants carry timing; there is no
  separate progress slider competing with the garden.
- Flower color is mechanical: pressing a mature flower lifts and previews only
  its four-connected same-color bed, its quadratic score, and the routes left
  after the next growth. Releasing sends a pruning spark, a medium impact, and
  a short platform click through that bed. The gathered bed returns to soil
  except for one mature non-root cut stem, which leaves textured ash.
- Burning the mature forecast source cancels exactly that growth. The first
  five forecasts remain inside the breach ring so onboarding completes before
  failure pressure begins. Root beds recover on their fixed three-step
  schedule. At most one prune is accepted between automatic growth steps, and
  the decision sign shows when that prune has been spent.
- Reaching the outer ring or exhausting all growth routes ends the season.
  Growth 18 completes only after 100 petals have been gathered; otherwise the
  harvest falls short. The HUD and contextual warning expose all three failure
  conditions before they resolve.
  Results retain total score, best burn, ash, steps, seed, and the persisted
  local best.
- Touch, pointer, keyboard activation, drag-away cancellation, reduced motion,
  large text, portrait/wide layouts, semantic cell state, and lifecycle pause
  are included in this slice.

## Experience direction

The visual revision uses a full-screen sunlit garden rather than a dashboard
shell. Fruit trees, hedges, flower borders and paths flow into one continuous
textured nursery bed: the gameplay coordinate grid remains available to rules,
touch, keyboard and semantics but is never painted. Plants grow from layered,
veined leaves and modeled buds into overlapping multi-layer flower heads with
deterministic species/color variation. Thin creeping vines replace graph-like
connectors; golden pollen carries the forecast; scattered flower buds mark the
danger edge without enclosing the bed in a green square; and permanent ash
settles as charcoal soil, pale dust, a dead leaf and a broken stem. A plant's
flower family is stored in deterministic state: maturation preserves it,
growth inherits it from the source, and root recovery restores the root family.
HUD, help and results retain the accepted cream-paper, wood-sign and botanical
language. Press, propagation, petal/dust reward and settling motion are
presentation-only and leave deterministic rules authoritative.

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
- Completed atomic state, forecast RNG, countdown, one-prune allowance, and
  local best persist through a minimal offline platform store. Cold restore and
  OS resume stay paused until the player explicitly continues; malformed saves
  clear into a visible fresh-garden fallback. Authored music remains deferred.
  The shared source requests selection haptics on preview and a medium impact
  plus the platform click on commit; audible/felt Android behavior remains
  unknown until device evidence exists.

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
