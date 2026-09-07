# Reusable location authoring

This is the fresh-agent entry point for building a Buried Conservatory location
without chat history or retired artifacts. The accepted branching seed-41
foundation and its provenance remain in the
[finalized handoff](location-framework-handoff.md). Current product authorization
is located by [the design pointer](../design/location-authoring.md).

The authoring path is deliberately bounded: one 23×30 cell grid, chamber/gallery
modules, branching/loop/spine topology families, the accepted 328-entry
single-cell Conservatory atlas and decorative layers that never change collision.
It is reusable within that contract; it is not an unrestricted dungeon grammar.

## Create a location

Choose a topology family and seed, then generate one authoritative construction:

```dart
final layers = ConservatoryLayers.generate(
  family: LocationFamily.loop,
  seed: 41,
);

final location = layers.location;
final path = location.path(location.entry, location.exit);
final reached = location.floodFill();
if (location.diagnostics.isNotEmpty || layers.diagnostics.isNotEmpty) {
  throw StateError('Rejected authored location');
}
```

Use `LocationFamily.branching`, `loop` or `spine`. Seeds reflect the fixed macro
embedding and vary safe object/material choices; they do not invent a fourth
topology. `ConservatoryLayers.golden()` remains an exact compatibility alias for
branching seed 41.

The generator owns the order of operations: graph, socketed modules, floor/wall
masks, reserved circulation, installed fixtures and systems, whole-obstacle
admission, final walk/collision derivation, then one-cell decoration. Do not
maintain a parallel art navigation map or clear collision after placing art.

## Render and inspect

Load one `ConservatoryTileKit`, retain it for the screen lifetime and render all
families through `ConservatoryPainter`. The same painter exposes `structure`,
`environment` and `finalView`; those are review layers over identical gameplay
truth, not separate scenes. The atlas manifest supplies padded source rectangles.
Never infer unpadded 64-pixel atlas strides and never substitute a room image.

The isolated route accepts query parameters and also provides 48-logical-pixel
family, camera and fixture controls:

```text
/#/conservatory-study?family=loop&seed=41&view=finalView
/#/conservatory-study?family=spine&seed=41&view=environment
/#/conservatory-study?family=branching&seed=41&view=structure
```

This route is the authoring/review surface. It remains separate from the default
training presentation and its save lifecycle.

## Game-facing construction boundary

When a future approved gameplay location needs the authored geometry, convert
the same layers rather than copying their masks:

```dart
final construction = ConservatoryGameLocationAdapter.fromLayers(layers);
```

`GameLocationConstruction` exposes game `Terrain`, solid `Feature` entries,
authoritative walk/collision sets, entry/exit and mounted interaction points.
Its constructor independently rejects disconnected movement, mask drift,
walkable collision and unreachable or unsupported interactions. The adapter does
not create `LabState`, actors, objectives, saves or a renderer, so this seam is
connected for later game construction without selecting an unapproved production
replacement.

The first expedition is the first production consumer of this seam. Its
`CampaignPack` binds roles to reachable semantic anchors, never pixels:

```dart
final manifest = CampaignGenerator.generate(seed);
final pack = CampaignPack(manifest);
final court = pack.locations[CampaignSiteId.serviceCourt]!;
if (pack.diagnostics.isNotEmpty) throw StateError(pack.diagnostics.join('\n'));
```

The refuge uses branching geometry, the glasshouse loop geometry and the court
spine geometry. `BoundPoint` assigns inhabitants, material units, records,
mechanisms and the movable weight only after construction. Every point must be
unique, on the authoritative walk set and reachable from entry. Dynamic blockers
(closed gate, timber, weight and the living specimen) are then layered by the
campaign reducer without changing the structural masks. Horizontal transforms
convert display/input coordinates at this boundary; authoritative saved cells
remain in authored coordinates.

## Structural and visual admission rules

- Every planned graph edge must be the exact reconstructed inter-module
  adjacency and own one reciprocal three-cell socket/door seam.
- `walk` is movement truth. Walls, installed bodies, obstacles and void are not
  walkable. Every final walk cell, the exit and both approaches must be reached
  by the same cardinal flood fill.
- Obstacles are admitted as whole footprints only before final collision is
  published. They may not touch reserved circulation or fixture approaches.
- Pipes and roots are separate connected typed systems. Fixtures terminate the
  pipe through matching profile, width, elevation and direction.
- Trellis/glazing runs occupy structural wall supports, keep one declared anchor
  per run, and require reciprocal center/rail/glass ports at the same global
  transverse offsets.
- Floor planters dress existing obstacle footprints. Decoration never introduces
  another blocker or obscures an interaction approach or doorway bank.
- A candidate needs structure, environment, final, portrait overview and
  portrait detail review. Passing coordinates alone cannot admit a visibly
  disconnected wall, doorway, system or workstation.

## Verify a change

During implementation use the smallest affected checks; the final proof is:

```bash
./tool/gf format arcane-frontier
./tool/gf check-game arcane-frontier
./tool/gf build arcane-frontier android
./tool/gf preview arcane-frontier

preview_url="$(./tool/gf preview status arcane-frontier --json | jq -r .url)"
review_dir="$(mktemp -d -t arcane-location-authoring.XXXXXX)"
node games/arcane-frontier/tool/capture_location_framework.mjs \
  "$preview_url" "$review_dir"
python3 games/arcane-frontier/tool/verify_location_framework.py "$review_dir"
```

Copy a reviewed proof set into a new evidence directory; never overwrite
`docs/evidence/buried-conservatory`, whose exact source/capture hashes are the
accepted branching baseline. Re-run the accepted verifier separately whenever
golden compatibility is a claim.

## Extension limits

New module shapes, macro dimensions, elevations, door widths, closed doors,
cross-system fittings, multi-cell decoration or another biome require new typed
contracts and distinguishing tests. Campaign population, persistence, combat
integration and mobile rendering are now demonstrated by First Expedition; they
do not broaden the generator beyond its three admitted topology families.
