# Neutral cell location framework

The owner-directed PIVOT is implemented in `lib/location_framework/`. This is a
bounded construction slice, not a replacement for training gameplay or final art.
The authoritative art decision remains [the environment contract](../design/environment-assets.md).
Research and primary-source links: [generation patterns](../research/seamless-environments/grid-framework-patterns.md).

## Data pipeline

1. `GridLocation.generate` completes a seeded `TopologyGraph`: branching tree,
   loop with a tail, or main spine with side alcoves. Nodes precede cell stamping.
2. Fit seven-by-seven chamber/gallery modules on macro positions. Each graph edge
   requires reciprocal three-cell passage sockets with opposite directions and
   equal profile, width and elevation. Reconstruct realized adjacency and require
   exact equality with the planned graph.
3. Union module floor cells; derive the surrounding wall mask, including inner
   boundaries. Fill enclosed single-cell structural voids while preserving large
   courtyard components and the floor mask. Derive NESW masks and select one of two cosmetic variants per cell.
4. Reserve module circulation and portal approaches. Install two controls on a
   routed wall pipe system; generate a separate root system with source/cap ends.
5. Propose bounded obstacles. Reject a whole proposal if it touches reservations,
   blocks an approach or disconnects any remaining walkable floor. Never clear
   collision after painting an obstacle.
6. Validate reciprocal endpoints, structural door banks and final cardinal flood
   fill. The existing gameplay `Cell` and `Direction` define coordinates/movement.

The result exports graph, modules/sockets, masks, collision, reserved cells,
fixtures/approaches, system tiles, obstacles, endpoints and diagnostics as JSON.
`walk`, not the image or a separately maintained navigation mesh, admits movement.
Wall and obstacle cells are explicit collision; void is also nonwalkable.

## Kit and rendering contract

`GridTilePainter` paints one cell at a time. No room image or external art asset
participates. Module size describes a cell arrangement, not a drawable tile.
`GridLocationPainter` projects the result without changing masks or topology.

| Profile | Endpoint width (cell units) | Elevation | Compatibility |
| --- | ---: | ---: | --- |
| Floor | 1 | 0 | Equal profile, width, elevation; reciprocal direction |
| Wall | 1 | 0 | Equal profile, width, elevation; reciprocal direction |
| Pipe | 0.18 | 0.35 | Same pipe section; fixture is an explicit terminal |
| Root | 0.10 | 0.08 | Same root section; separate source/cap graph |
| Passage | 3 | 0 | Three aligned cells, opposite-facing module sockets |

NESW bits are 1/2/4/8. Sixteen masks, four profiles, two variants and four
orientations produce 8,192 declared allowed ordered seam/variant pairs. Variant
marks stay inside the cell and cannot move a port or change collision. Adjacent
solid fills disable edge antialiasing to prevent fractional-scale hairlines;
exposed contours and pipe curves retain antialiasing. Full-width raster tests
cover integer and fractional cell scales, plus L/T/X and four-cell corners.

Doorways are **top-down cutaways**: supported jamb blocks and a threshold keep a
three-cell clear aperture. This slice does not depict or validate a raised lintel,
wall elevation projection, opening animation or closed-door gameplay state.
Mounted controls occupy one floor cell and connect to a neighboring wall service.
Every control has a reserved reachable approach and a 48-logical-pixel hit region.
The browser harness checks hit-region size, bounds and separation for each showcase.

## Integration boundary

`grid_location.dart` has no Flutter or `dart:ui` dependency. A future game scene can
consume `walk` for movement, `collision` for solids and fixture approaches for
interaction, while painting from the same result. The current review route uses
these exact rules for tap navigation and control approach checks. It is not a
combat, persistence, streaming or performance prototype.

Variation is deliberately bounded: two module footprints, three topology families,
seeded reflections, cosmetic variants and safe obstacle placement. Arbitrary module
rotation, wider doors, irregular footprints or new elevations require new socket
catalog entries and seam tests. Neutral shapes make construction inspectable;
Victorian/steampunk/magic biome dressing is deferred until owner acceptance.
