> **HISTORICAL EXPERIMENT — superseded by the accepted cell framework.**
> These captures and verdicts describe earlier artifacts; they do not approve this implementation today.
> See [the handoff](../../implementation/location-framework-handoff.md).

# Environment asset assembly evidence

2026-09-07 · proposed implementation; owner acceptance pending.

Open the [running Flutter study](http://192.168.1.110:48591/#/art-study).
Choose a biome, tap a marked object, and use **New layout**, **Terrain only** and
**Grayscale**. The screenshots here are captures of this renderer, not generated
scene illustrations. The canonical proposal is located through
[environment-assets.md](../../design/environment-assets.md).

## Implemented candidate

Six continuous terrain materials and twelve transparent sprites are reused across
Glasshouse, Reed Archive and Kiln Orchard compositions. Ground uses a shared
world-space `ImageShader` origin inside irregular, feathered paths. Connected path
surfaces are unioned before drawing. Objects use foot anchors, uniform scale and
depth ordering. Seeds vary contours, branch junctions, object assignments and
cluster placement; alternating layouts reflect geometry without reflecting the
lit sprite artwork. A distinctive fallen column or stump appears at most once.

The [primary-source research](../../research/seamless-environments/patterns.md)
compares terrain autotiling, continuous shape fills and stochastic texturing.
This candidate implements continuous shape fills with independently placed
objects. It introduces no production dependency.

The [export manifest](../../../art/production/seamless-study/export-manifest.json)
retains source and output hashes, dimensions, transparent padding, pivots, allowed
transforms and repeat-edge diagnostics. The 18 runtime PNGs total 5,217,073 bytes;
their estimated decoded RGBA8 image storage is 13,260,036 bytes (12.65 MiB).
This excludes GPU copies, render targets, cached drawing commands and the rest of
the app. The retained exporter reproduces the files from the source masters.

## Verified evidence

- `./tool/gf check-game arcane-frontier`: **179 tests passed**, formatting and
  analysis passed. The composition tests cover all three biomes over 60 seeds
  each, including route connectivity, objects on painted land, non-overlapping
  interaction bounds, scenery exclusion, landmark count and deterministic replay.
- [Browser checks](browser-check.json): **eight cases passed**, zero captured
  JavaScript/Flutter runtime errors or layout overflows. Cases include three
  biomes, a second seed, terrain-only, grayscale, 360 × 800 portrait and
  960 × 540 landscape. Chromium uses software rendering for these checks.
- World targets are at least 68 logical pixels wide in the tested phone cases;
  the review controls have 48-pixel targets. Actual clicks exercise the diamond
  marker, object inspection, the next layout, terrain/grayscale toggles and
  scrolling to the last object control. Terrain-only mode removes world targets.
- All twelve sprite exports have genuine alpha and transparent perimeters.
  [Alpha backing inspection](../../../art/production/seamless-study/alpha-validation.png)
  and [repeated materials](../../../art/production/seamless-study/terrain-repeat-validation.png)
  retain the offline export checks. Runtime captures show no rectangular joins
  or baked checkerboards at the inspected sizes.

| Capture | Purpose |
| --- | --- |
| [Glasshouse](glasshouse-phone.png) | Brighter stone, vegetation and readable devices |
| [Reed Archive](reed-archive-phone.png) | Water boundaries and connected causeway |
| [Kiln Orchard](kiln-orchard-phone.png) | Dry ground and sparse vegetation |
| [Second layout](glasshouse-variant-phone.png) | Different composition from the same files |
| [Terrain](glasshouse-terrain.png) | Exposed joins and continuous texture coordinates |
| [Grayscale](glasshouse-grayscale.png) | Object silhouettes and redundant diamond cues |
| [Selection](glasshouse-selected-phone.png) | Result of tapping the visible diamond |
| [Small phone](glasshouse-small-phone.png) / [landscape](glasshouse-landscape.png) | Adaptive layout and object target size |

Web product-source SHA-256:
`65872735b7fc5513d4cd21fd9bc6e8a41fc3011b8b9c813fbf74eda03ec33252`.
Web artifact SHA-256:
`c2c531b2b84b66685000cb364b82c2058c6fefd64dcb7ae3a8da265534025d58`.
The Android compile and host-qualification result is retained in the bound
worktree's `.gf/art-handoff.json`, alongside the command logs and canonical APK
receipt under `.gf/artifacts/`. It is compile evidence, not a device playtest.

## Scope and remaining judgment

These are outdoor asset-composition fixtures using authored layout families,
not the game's W2 world generator. The same six objects deliberately exercise
the kit in each biome; they do not establish encounter or resource placement
rules. Additional architectural and inhabitant assets would be needed for the
menu painting's enclosed spaces and a wider range of threatening encounters.
The owner must judge whether this brighter material and assembly direction fits.

Gameplay integration still needs geometry derived from real world topology,
collision/interaction bindings, actor states and navigation/occlusion checks.
Foliage may overhang path shoulders. Android frame time, device memory, outdoor
screen readability and player comprehension remain unmeasured. The isolated
`/art-study` route does not operate devices or advance saved game state.

Reproduce the captures after `./tool/gf preview arcane-frontier`:

```bash
node games/arcane-frontier/tool/capture_art_study.mjs \
  http://192.168.1.110:48591/ \
  games/arcane-frontier/docs/evidence/seamless-study
```
