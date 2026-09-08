# Reusable production presentation handoff

`LocationRenderer` is the production compositor for new, explicitly selected
biomes. Immutable geometry, biome visual rules and deterministic location
placement are separate inputs. The existing Glasshouse campaign now uses this
interface; the old combined Glasshouse environment class has been removed.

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

[Verification and exact source bindings](../evidence/location-presentation-framework/verification.json)
link the checks, artifact hashes, protected-source comparison, independent review
and current registered-biome inventory. The tested full product fingerprint is
`ced0eb6388844f2f8bb65ef871c6f1837f02ed906f27bdd7fdb7931f0b1059a6`;
the web fingerprint is
`92cded1d4ef3f994b935cacdf280dd337205e512c0fac660d532eced313a3846`.
The web and Android debug build used source archive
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

[Checks](../evidence/location-presentation-framework/checks.json): formatting,
analysis with zero issues, 327 tests, same-source web build/smoke and Android debug
compile pass. Tests exercise both biomes across branching/loop/spine and seeds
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

The scoped Games Factory goal is `arcane-frontier-db4e581c6547b900`, target
`playable-verified`. The canonical workflow receipt and final completion state
are retained under `docs/evidence/workflow/` and the Git-common workflow journal;
[completion binding](../evidence/location-presentation-framework/completion.json)
links the exact verification receipt. This is a framework handoff, not a release
handoff.
