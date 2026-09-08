# Production location presentation

Start here when adding an **approved** location or biome. The production entry
point is `lib/location_presentation/core/renderer.dart: LocationRenderer`,
exported by `lib/location_presentation/production.dart`. The registry in that
file contains **one** production biome, `buried-glasshouse`. There is no default.
A missing or unregistered biome ID throws. The Glasshouse is one visual recipe,
not a style template that future locations inherit.

The current scope is a reusable rendering framework. A new production biome,
location or gameplay change still needs its own scoped authorization and visual
review. The test-only salt-foundry fixture is reuse evidence, not game content.

## Inputs and ownership

| Input | Owner and contents | Must never contain |
| --- | --- | --- |
| `SceneGeometry` | Snapshot of authoritative ground, structure, walk, collision, reciprocal doorway banks, reserved routes, interaction clearance and object footprints | Visual choices or repaired navigation |
| `BiomeDefinition` | Explicit ID, bundled assets, world materials, construction style, visibility/atmosphere settings and supported capabilities | A campaign, location layout, seed or placed instances |
| `LocationVisualPlan` | Deterministically compiled location surface recipes, supported path segments, decoration footings and object anchors | Mutable gameplay state, painting-time randomness or collision edits |
| `SceneContent` | Visible dynamic actors/objects/effects with authoritative supports and pure drawing callbacks | Alternate visibility or navigation rules |
| Decoded images | Caller-owned images keyed by the biome asset manifest | Implicit fallback assets |

`adapters/grid_scene_geometry.dart: sceneGeometryFromGrid` snapshots the accepted
`GridLocation`. It includes reserved circulation, entry/exit route, fixture
approaches and both doorway banks as protected footprints. The location adapter
must also supply **all** authoritative object footprints and any additional
interaction clearance. It never constructs or repairs walk/collision data.

The existing campaign adapter `createGlasshousePresentation` takes an explicit
biome ID and the existing Conservatory layers. It assembles Glasshouse geometry
and calls `biomes/glasshouse_plan.dart: planGlasshouse`. Other biomes use their own
planner with `LocationRenderer` directly; they must not copy this adapter's
Conservatory inputs or the renderer. The campaign's current Glasshouse consumer
is `lib/campaign/glasshouse_game.dart`.

```dart
final biome = registry.require(locationSpec.biomeId); // no fallback
final geometry = sceneGeometryFromGrid(
  authoritativeLocation,
  objectFootprints: authoritativeObjectFootprints,
  interactionClearance: authoritativeInteractionClearance,
);
final plan = compileLocationVisualPlan(geometry, biome, visualSeed);
final renderer = LocationRenderer(
  geometry: geometry, biome: biome, plan: plan, images: decodedBiomeAssets,
);
// In the real game's render loop, using its unchanged perception reducer:
renderer.updateKnowledge(visibleCells, rememberedCells);
renderer.paint(canvas, SceneStage.complete);
renderer.paintContent(canvas, dynamicContent);
// Draw targeting/threat information and UI above the scene.
// On teardown: renderer.dispose(), then dispose the caller-owned images.
```

`compileLocationVisualPlan`, the registry and location specification above are
caller-supplied names, not hidden factory defaults. Camera transforms and UI
remain game-owned. Ordinary play shows no rule grid; targeting/threat overlays
are temporary. The production camera and compact HUD are not authoring surfaces.

## Compositor contract

All geometry uses orthographic world coordinates, 32 units per rule cell. The
camera independently chooses screen scale. Connected row runs become unioned
paths with preserved holes, inward corners, outward corners and interrupted
wall endings. Image shaders sample **world coordinates across entire regions**;
never map an entire material image into each gameplay cell. Material periods,
rotation and offsets are biome choices.

A single-elevation south-facing extrusion builds connected faces and caps.
Straight reciprocal cardinal doorways get thresholds, jambs and a configurable
quadratic lintel (zero curve/skew gives a flat lintel). Contact shadows use the
connected known structural contour. There are no per-cell shadow strips.

Static base materials are cached once. Known architecture, supported details,
foreground rows and the inward visibility contour rebuild only when the union
of visible and remembered cells changes. Changing visibility within that union
updates memory dimming without rebuilding static pictures. Repeated identical
knowledge or camera-only movement reuses the caches. `cacheStats` exposes counts
for verification. Dispose is idempotent; use after disposal fails. Images are
borrowed; cached pictures and material shaders are renderer-owned. Drawing errors dispose the
partially rebuilt renderer and propagate instead of leaving stale cached art.

The combined knowledge mask clips exactly to known cells and softens **inward**.
Unknown walls, doors, path endpoints and decoration supports are filtered before
projecting their faces, shadows or overhang. Dynamic content requires every
support to be currently visible; remembered static art does not expose remembered
actors. Background atmosphere must be topology-independent. Base surface recipes
are material variation only: never encode hidden objects, doors or threats into
them. Such information belongs in supported paths, decorations or dynamic content.

Depth order is base/architecture/details, then ascending footing rows. Within a
row, dynamic content retains input order; known foreground architecture and
static decoration follow it. The game submits ground effects before objects,
actors and player within each row. A whole doorway uses the southernmost cell of its authored
bank as its depth footing, independent of bank iteration order. Foreground architecture can cover northern
actors; southern actors paint in front. Temporary effects and UI follow the
world. Tall artwork anchors to its ground footing, never its image center.

## Placement and assets

Planning runs once from explicit immutable inputs and a seeded random source.
Store final anchors, sizes, rotations, supports and drawing recipes in the plan.
Never use time, global randomness or painting order to place decoration. The
accepted Glasshouse recipe preserves its original seeded placements exactly.

Static decoration dresses existing collision footprints. Validation rejects
footings outside collision, on protected routes, doorway banks, object footprints
or interaction clearance. Each object has exactly one immutable footprint and
an anchor inside that footprint; duplicate IDs and moved anchors fail. Static
art cannot add collision. Future placement revisions replace a planner/plan,
not geometry or the compositor. Biome planners must report rejected candidate
placements or fail; they must not silently move gameplay objects to make art fit.

Footprint clearance is **ground-space clearance**. A sprite's above-ground
projection can overhang its footing, subject to knowledge and depth ordering.
Automatic pixel-level occlusion avoidance, aesthetic clutter scoring and dynamic
object relocation are not implemented. Object/decorative composition remains
known presentation debt; this framework does not claim to solve it.

`BiomeAsset` declares each key, explicit `assets/...` bundle path and role
(`material` or `cutout`). Materials require finite positive world dimensions and
finite transforms. They use mirrored world tiling; source images must support
that repeat without a visible stamp. Material assets must provide opaque coverage
for an opaque backdrop; decoded images and cutout alpha must be checked during
asset review. No material embeds actors, gameplay objects, the rule grid or a
whole room. Cutout sprites need a consistent ground anchor and transparent
padding; height, bottom overlap, mirror, rotation and shadow are explicit recipe
parameters. Missing declarations or decoded assets fail, never fall back.

Pure `SceneDrawing` implementations may add a biome's own material variation,
transitions, lighting, atmosphere and decoration. They must declare asset keys,
validate their inputs, balance canvas saves/restores, avoid mutable state and
respect their stage/support contract. They cannot inspect campaign state or
create/dispose shared resources while painting. A new drawing recipe does not
justify a compositor fork.

## Supported limits and extension rules

- Rectangular cell coordinates, 1–128 columns/rows, one elevation and the
  orthographic south-facing projection. The accepted generated layouts remain
  23×30 branching, loop and spine; the renderer does not generate new topology.
- One ground and one structural material per biome, with arbitrary continuous
  clipped overlays and supported path transitions. Multiple semantic material
  regions need an explicit geometry/plan contract extension first.
- Straight contiguous reciprocal cardinal doorways and one configured
  construction style per biome. Isometric projection, curved/discontinuous
  apertures, bridges, stacked floors, arbitrary 3D lighting and per-door styles
  are unsupported. Do not fake them with decoration. Validation rejects unsupported
  projection/apertures and invalid dimensions/capabilities.
- Static cached architecture and decoration. Dynamic gameplay objects stay in
  `SceneContent`; destructible structural topology requires a new immutable
  geometry/renderer instance and a separately approved gameplay contract.
- Supported paths require complete knowledge of their declared supports.
  New information-bearing primitives must declare their full supports and get
  secrecy/depth tests. Unrestricted material overlays cannot substitute for them.

Extend the small public inputs only when a concrete approved biome needs it.
Add an explicit capability, validation, limits, cross-biome tests and visual
review. Do not silently approximate an unsupported requirement.

## Verification and evidence invalidation

Run `./tool/gf format arcane-frontier`, `./tool/gf analyze arcane-frontier` and
`./tool/gf test arcane-frontier`. Analysis/tests/builds execute on Kubernetes.
`test/location_presentation/renderer_test.dart` proves deterministic rendering
across branching/loop/spine and multiple seeds, unchanged authoritative masks,
explicit biome selection, clearance, secrecy, foreground order and resource
lifetime. `test/location_presentation/test_biome.dart` exercises a materially
different test-only biome through the identical compositor. Keep it unregistered.

Use `./tool/gf preview arcane-frontier` to compile the production source. Capture
390×844 A/base, B/architecture and C/complete through
`tool/capture_continuous_glasshouse.mjs`, retaining reducer state and camera
metadata. Compare against `docs/evidence/continuous-glasshouse/` without replacing
those accepted files. Shared rendering changes also require an Android debug
compile; browser/compile evidence is not Android owner acceptance or release
approval. Visual changes require the appropriate owner review; automated checks
cannot accept a new appearance.

| Changed surface | Evidence to invalidate and re-establish |
| --- | --- |
| One biome's materials/assets/styles/recipes | That biome's affected A/B/C and asset/presentation review; preserve other biomes and rules |
| Placement plan/planner | Placement determinism, clearance, depth and affected biome captures; preserve topology evidence |
| Generic compositor, geometry contract, knowledge/depth/cache logic | Core tests and **every registered biome's** affected A/B/C review, from the production registry inventory |
| Authoritative topology/rules | Separate gameplay classification; never smuggle it into a presentation revision |
| Documentation only | Authoring/handoff consistency; preserve unchanged product evidence |

The currently registered production review inventory is only `buried-glasshouse`.
Its accepted source/captures and this extraction's comparison are linked from
[the framework handoff](location-presentation-handoff.md). Future biomes receive
individual visual acceptance; Glasshouse acceptance cannot grant it in advance.
Historical rejected reviews remain historical evidence.

## Protected source and historical diagnostics

Location/biome authors must not modify `campaign/campaign_model.dart`, persistence
or session stores, campaign quests/content, `location_framework/grid_location.dart`,
`location_framework/game_location_adapter.dart`, collision/walk masks, the camera/HUD, or
`location_presentation/core/` to make a local visual plan work. Changes to those
surfaces require their own scoped contract and proof. Authors normally add a
biome definition, planner, asset declarations and tests, then explicitly register
and select the approved biome.

`ConservatoryPainter`, `GridTilePainter`, their atlas and the
`/#/conservatory-study` route remain **authoring/diagnostic and historical** paths.
They preserve construction/atlas evidence. They are not the production renderer
for new locations, and their whole-location views are not gameplay acceptance.
The old framework handoff remains historical evidence for the accepted topology
and tile construction inputs. This guide supersedes its presentation guidance.
