# Reusable production presentation handoff

`LocationRenderer` is the production compositor for new, explicitly selected
biomes. Immutable geometry, biome visual rules and deterministic location
placement are separate inputs. The existing Glasshouse campaign now uses this
interface; the old combined Glasshouse environment class has been removed.

## Framework status: 1.1, fresh-context audit

This is the final repository-owned handoff for the reusable production
framework. Version 1.1 confirms that a new author can discover the production
seam from repository instructions alone and exercise it without treating the
tiled Conservatory study as a production route.

- Entry point: `lib/location_presentation/production.dart`, exporting
  `LocationRenderer`; production registration is `productionBiomes` in that
  file. Selection is mandatory: the sole accepted registered biome is
  `buried-glasshouse`.
- Exercise evidence: `test/location_presentation/renderer_test.dart` creates a
  test-local registry for unregistered `test-salt-foundry`, then renders the
  admitted `loop` layout at seed `82` with the semantic `salt-survey-console`
  object and visible survey content. It uses `LocationRenderer`, a separately
  compiled salt-foundry plan and immutable geometry; it does not call or copy
  Glasshouse planning code. Salt Foundry is test-only and receives no visual
  acceptance or production registration.
- Supported capabilities: rectangular 1–128-cell, single-elevation,
  orthographic south-facing scenes; connected regions; straight reciprocal
  cardinal doorways; one ground and one structural material per biome;
  deterministic supported paths, decoration and object anchors; depth-aware
  content; and inward visibility/remembered static architecture.
- Known limits: multi-elevation, isometric/curved/discontinuous apertures,
  semantic multi-material regions, dynamic topology, automatic pixel-level
  clutter/occlusion avoidance and per-door construction styles require a
  contract extension. Dynamic actors are visible only on currently visible
  supports; this is not an Android, release, gameplay-balance or visual
  acceptance for a future biome.

### Exact next-location start

1. Read `AGENTS.md`, then `location-authoring.md`; do not use
   `location-framework-handoff.md`, `/#/conservatory-study`, `/#/art-study`, or
   `lib/location_framework/` as a production authoring path.
2. Obtain the separate scoped authorization for the location/biome. Add a
   `BiomeDefinition` with its explicit assets and capabilities, register it in
   `productionBiomes` only when that biome is approved, and select its ID
   explicitly. There is no default or Glasshouse fallback.
3. Snapshot authoritative `SceneGeometry`, including routes, doorway banks,
   object footprints and interaction clearance. Write a deterministic biome
   planner/`LocationVisualPlan` from immutable geometry and an explicit seed;
   never change gameplay geometry to fit art.
4. Construct `LocationRenderer`, update it with the existing perception
   reducer, render scene content with full supports, and dispose only
   renderer-owned resources. Run the guide's placement, visibility, asset,
   depth and visual evidence requirements before calling the location accepted.

### Fresh-context audit evidence (2026-09-08)

The [source-bound fresh-context receipt](../evidence/location-presentation-framework/fresh-context-audit-v1.1.json)
records the discovery trace, invariant coverage, repaired ambiguity, exact test
and documentation hashes, runner logs and unchanged production-core hashes. The
audit passed `./tool/gf format arcane-frontier`,
`./tool/gf test arcane-frontier` with 328 tests, and
`./tool/gf analyze arcane-frontier` on
the required Kubernetes runner. A same-source `./tool/gf preview arcane-frontier`
capture reran `tool/capture_continuous_glasshouse.mjs` without changing accepted
evidence. Its A/B/C SHA-256 values exactly matched
`docs/evidence/continuous-glasshouse/`:
`d8134a5377b688e6509039a66e738f00c2c8f178d9bd3b719a6381944bd9bab0`,
`d2b00600c9f4ea74b7a84a4e5913a12e35f2d11d78865926a1d7404749c8da40`, and
`bad2333c219347de88caaa9466e9a83cc0ec747ff12b8e40f99d5585379a5c48`;
the capture report recorded revision 12, player `(19,14)`, and no runtime
errors. The test-local Salt Foundry exercise and these comparisons preserve the
sole registered Glasshouse baseline.

Start with [the authoring guide](location-authoring.md) and the game's
[AGENTS.md](../../AGENTS.md). The public entry point is
[`LocationRenderer`](../../lib/location_presentation/core/renderer.dart),
exported by [`production.dart`](../../lib/location_presentation/production.dart).
Glasshouse rules and placement live in `biomes/glasshouse.dart` and
`biomes/glasshouse_plan.dart`; the generic core contains no biome assets or style.
The registry requires explicit selection and currently lists only
`buried-glasshouse`.

The guide specifies input ownership, connected materials and construction,
visibility, depth, resource lifetime, placement/asset contracts, extension rules,
protected gameplay source and granular evidence invalidation. It replaces the
old guide's production tile-painter recommendation. Historical tile/atlas
renderers remain diagnostic paths.

## Evidence and preservation

[The version 1.0 extraction verification](../evidence/location-presentation-framework/verification.json)
retains its original checks, artifact hashes, protected-source comparison,
independent review and registered-biome inventory. Its bindings are historical;
the [version 1.1 fresh-context receipt](../evidence/location-presentation-framework/fresh-context-audit-v1.1.json)
binds the current handoff and test exercise. The version 1.0 full product fingerprint was
`ced0eb6388844f2f8bb65ef871c6f1837f02ed906f27bdd7fdb7931f0b1059a6`;
its web fingerprint was
`92cded1d4ef3f994b935cacdf280dd337205e512c0fac660d532eced313a3846`.
That web and Android debug build used source archive
`01ee0a977412ea9b5f3d349525b88b6d55d460bc62748c9bf86670cec77b62e9`.

The new real-engine 390×844 captures are
[A: base materials](../evidence/location-presentation-framework/A-base-materials.png),
[B: connected architecture](../evidence/location-presentation-framework/B-connected-architecture.png)
and [C: production](../evidence/location-presentation-framework/C-production.png).
All three are **byte-for-byte identical**, including PNG hashes, to the owner's
accepted source `053e8a7716bf91719cf48e4f99f36d1d8b699349` captures.
[Pixel comparison](../evidence/location-presentation-framework/pixel-comparison.json)
reports zero changed pixels and zero channel difference. The capture report
retains the same reducer-reached exploration state (revision 12, player 19,14),
production Continue path and empty runtime-error list. Camera class, UI, reducer,
campaign content, persistence, construction and bundled assets remain unchanged.

[Version 1.0 checks](../evidence/location-presentation-framework/checks.json)
historically recorded formatting, analysis with zero issues, 327 tests,
same-source web build/smoke and an Android debug compile. Those extraction tests
exercise both biomes across branching/loop/spine and seeds
17, 41 and 82, preserving authoritative walk/collision data. Distinguishing tests
cover repeat raster output, missing biome/assets, immutable geometry, clearance,
hidden supports, foreground order, doorway bank order, knowledge-cache reuse,
shader/picture disposal and failed drawing cleanup. The salt-foundry fixture is
materially different and exists only under `test/location_presentation/`.
It is not registered, shipped as a biome or granted visual acceptance.

Independent technical review found and resolved bank-order-dependent doorway
depth and missing explicit material-shader disposal. Doorways now use a canonical
southern footing; images remain caller-owned while shaders and pictures are
released by the compositor. The corrected ordering does not alter the accepted
A/B/C images. No agent visual PASS or new owner disposition is substituted for
the original scoped owner acceptance.

## Handoff boundary

The framework supports one elevation, orthographic south-facing construction,
straight cardinal doorways, one ground and one structural material with
continuous overlays, and supported depth/knowledge-aware art. Unsupported
projection/apertures, missing biomes/assets and invalid geometry/styles fail
clearly. New multi-elevation or semantic multi-material requirements need an
explicit contract extension and review of every registered biome.

Placement is now independently replaceable and deterministic. Ground footings
respect collision, routes, doors, authoritative objects and interaction
clearance. Automatic pixel-level clutter/occlusion avoidance is outside the
current contract. Object/decorative composition remains the owner's open,
nonblocking presentation debt.

The original acceptance and previous rejections remain unchanged historical
records. This handoff preserves one Glasshouse baseline and establishes a
reusable rendering approach. Future biome appearances need separate review.
Android compilation is compatibility evidence only; device acceptance, release
approval, gameplay fun and balance remain unproven. No second production biome,
location, installation or release was performed.

The source-bound version 1.1 audit receipt above is the stable handoff evidence.
Read the exact current workflow occurrence and completion state from the
Git-common journal through `./tool/gf workflow status arcane-frontier --json`;
do not copy a mutable status snapshot into this document. The [version 1.0
completion binding](../evidence/location-presentation-framework/completion.json)
remains historical evidence for goal `arcane-frontier-db4e581c6547b900`. This
is a framework handoff, not a release handoff.
