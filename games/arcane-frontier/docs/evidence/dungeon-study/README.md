> **HISTORICAL EXPERIMENT — superseded by the accepted cell framework.**
> These captures and verdicts describe earlier artifacts; they do not approve this implementation today.
> See [the handoff](../../implementation/location-framework-handoff.md).

# Interior biome assembly evidence

2026-09-07 · **Rejected by the owner.** Retained historical comparison.

The owner identified disconnected wall corners and incomplete doors, interiors
that looked alike, and instruments without a believable relation to their
surroundings. The technical checks below did not establish aesthetic acceptance.
See the [revision research](../../research/seamless-environments/layered-interiors.md).
The live preview URL is mutable and may now show a later revision; the images
and fingerprints in this folder describe only the rejected candidate.

The [live Flutter study](http://192.168.1.110:48591/#/art-study) opens the
interior comparison. Choose Conservatory, Archive vault or Service hall;
**New layout** changes the arrangement. **Structure only** exposes the floor,
wall and water geometry; **Grayscale** checks silhouettes and interaction cues.
The [canonical direction](../../design/environment-assets.md) records the
accepted assembly and locates the game's visual baseline.

## Implementation

Three new biome recipes reuse the accepted continuous surface and object system.
Each has two structural arrangements, varied further by a deterministic seed.
Floor masks, usable openings, water, dry galleries, wall footprints and projected
wall faces are explicit geometry. Texture coordinates remain continuous across
connected surfaces. Near walls are cut away; protected object bounds keep
architecture and scenery clear of the six interaction targets.

Five new runtime images supplement the previous eighteen: two repeatable
materials (vault floor and wall stone) and three transparent architectural
accents (broken arch, archive shelves and copper service pipes). Their
[export manifest](../../../art/production/dungeon-study/export-manifest.json)
records dimensions, alpha, source/output hashes and allowed transforms. The
retained exporter uses the source masters; architecture is uniformly scaled,
never mirrored to manufacture another facing. Estimated decoded RGBA8 storage
for the new images is 8.55 MiB, about 21.20 MiB for the complete kit, excluding
GPU copies, render targets and other application memory.

The [primary-source research](../../research/seamless-environments/dungeon-patterns.md)
grounds the structural choices in Victorian conservatories, underground
reservoirs and engine houses, and documents modular construction, cutaways,
depth ordering and mobile interaction guidance. Historical references inform
the fictional spaces; they do not establish game lore or approve biome art.

## Runtime comparisons

| Space | Arrangement 41 | Arrangement 42 | Value check |
| --- | --- | --- | --- |
| Buried conservatory | [Phone](buried-conservatory-phone.png) | [Variant](buried-conservatory-variant.png) | [Grayscale](buried-conservatory-grayscale.png) |
| Flooded archive | [Phone](flooded-archive-phone.png) | [Variant](flooded-archive-variant.png) | [Grayscale](flooded-archive-grayscale.png) |
| Breached service hall | [Phone](breached-service-hall-phone.png) | [Variant](breached-service-hall-variant.png) | [Grayscale](breached-service-hall-grayscale.png) |

Also retained: structure views for the [conservatory](buried-conservatory-structure.png),
[archive](flooded-archive-structure.png) and [service hall](breached-service-hall-structure.png),
[selection](buried-conservatory-selected.png),
[360 × 800 phone](buried-conservatory-small-phone.png),
[960 × 540 landscape](buried-conservatory-landscape.png), and the
[outdoor regression](outdoor-regression.png). These are captures of the actual
Flutter renderer, not generated scene illustrations.

## Verification

- `./tool/gf check-game arcane-frontier`: **188 tests passed**, formatting and
  analysis clean. The strict sweep covers all six biomes over 60 seeds each,
  including route connectivity, dry accessible floor, deterministic replay,
  landmark count, distinct interior arrangements, and exclusion of complete
  interaction bounds from projected architecture and scenery.
- [Browser checks](browser-check.json): **15 cases passed**, with zero captured
  runtime errors or layout overflows. These cover both arrangements of each
  interior, all three structure and grayscale views, small portrait, landscape,
  and the accepted outdoor scene. Actual clicks exercise object inspection,
  diamond markers, layout changes, both review toggles, scrolling, biome and
  indoor/outdoor controls. World targets measure at least 68 × 92.8 logical
  pixels in these captures; checked review controls retain 48-pixel targets.
- The outdoor scene is [pixel-identical](outdoor-comparison.json) to its accepted
  reference after comparing the actual 390 × 520 world region.
- Independent inspection of fourteen interior captures found no visible square
  texture seams, alpha fringes or hidden interaction cues. The enlarged
  architecture, enclosure and two archive gallery structures are visible at
  phone size. All 23 runtime image hashes match their export manifests.
- Browser comparison and Android compile receipts are retained in the bound
  worktree's `.gf/dungeon-handoff.json` after verification. Physical Android
  performance is not established by either a browser capture or a compile.

Web product-source SHA-256:
`56d58f94171329bf4e02e058b98e3a523645b10c05b3530912b81876dc9a8aec`.
Web artifact SHA-256:
`97fc1c6ce4bbede618a9f1b09c0dd48672fcce0019c105fa71f2041302934d0c`.


## Visual judgment still open

The rooms share a pale masonry shell and broad clear floor. Their identity
currently depends strongly on one large architectural feature; roots, roof
remnants and services integrated into walls are sparse compared with the main
menu painting. Archive coping reads as a bounded cistern rather than spreading
inundation. These are concrete aesthetic review points for the owner, not
additional accepted design decisions.

## Scope

The study is an isolated asset-composition renderer with authored layout
families, not the W2 game world generator. It never loads or advances a save.
Six shared objects deliberately expose visibility and target-placement issues;
they are not encounter or resource distribution rules. Gameplay integration
still needs real topology, collision/interaction bindings, actor states and
navigation/occlusion checks. The three new architecture accents are a limited
starter set; dynamic roofs, moving wall reveals and a complete inhabitant
catalogue are outside this comparison. Physical Android frame time, memory use
and outdoor screen readability remain unmeasured. Owner judgment of each
biome's visual result remains pending.

Reproduce after `./tool/gf preview arcane-frontier`:

```bash
node games/arcane-frontier/tool/capture_art_study.mjs \
  http://192.168.1.110:48591/ \
  games/arcane-frontier/docs/evidence/dungeon-study interiors
```
