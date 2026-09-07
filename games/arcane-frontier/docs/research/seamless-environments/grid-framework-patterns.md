# Neutral gameplay-grid framework: independent contract

Date: 2026-09-07. Scope: the owner's PIVOT; no biome polish and no room-sized image tiles. Sourced patterns and proposed acceptance rules are separated below. This is technical advice, not owner acceptance.

## Primary implementation patterns

- **Plan circulation, then fit modules.** Dungeon Architect separates a flow graph from bounded modules, supports main paths and cycles, and consults available door configurations. Connections have a position and outward direction, with a door for a joined connection and a wall for an unused one. Adaptation: small modules consist of gameplay cells and tile references. [Flow graph](https://docs.dungeonarchitect.dev/unreal/snap-grid-flow/sgf-create-flow-graph/), [module bounds](https://docs.dungeonarchitect.dev/unity/snap-grid-flow/sgf-modules/), [connections](https://docs.dungeonarchitect.dev/unity/snap-grid-flow/sgf-connections/).
- **Select variants by boundary signatures.** Tiled distinguishes edge, corner and mixed terrain sets. Fill matches adjacent signatures, then chooses among compatible variants. Transformations must respect graphics, including directional shadows. Adaptation: structural masks precede seeded visual variation. A neutral vector kit can use these signatures without an image atlas. [Tiled terrain sets](https://doc.mapeditor.org/en/stable/manual/terrain/).
- **Adjacency is not global connectivity.** The original WFC simple tiled model propagates adjacency constraints. DeBroglie separately offers nonlocal constraints, including connected paths. Adaptation: graph construction and final flood-fill remain independent; no WFC dependency is needed for this slice. [Original WFC](https://github.com/mxgmn/WaveFunctionCollapse), [nonlocal constraints](https://boristhebrave.github.io/DeBroglie/articles/constraints.html), [path constraints](https://boristhebrave.github.io/DeBroglie/articles/path_constraints.html).
- **Flood-fill actual movement.** Breadth-first traversal visits reachable nodes; grid movement is expressed by permitted neighbor edges. Adaptation: use gameplay cardinal movement and final collision/door rules, not a separately painted route. [Grid graphs](https://www.redblobgames.com/pathfinding/grids/graphs.html), [breadth-first traversal](https://www.redblobgames.com/pathfinding/a-star/introduction.html).
- **Systems need deliberate routes.** Godot distinguishes connecting all adjacent terrain tiles from connecting a painted path. Adaptation: pipe/root edges belong to a system graph with bends, branches and terminals; nearness does not imply connection. [Terrain connection modes](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html).

## Proposed minimum contract

1. **Cell truth.** Reuse gameplay `Cell`. A render-independent result owns floor, blocked cells/edges, reserved circulation, interaction approaches, fixture footprints and system edges. Projection is downstream; pictures never determine walkability.
2. **Graph first.** Complete nodes/edges and entry/exit roles before stamping cells. Branching is a connected tree with a degree-three junction; loop has a traversable cycle; spine has an identifiable main path with side branches. Record seed and kit version.
3. **Socket modules.** Each bounded module declares local footprint, floor mask, reserved internal routes and sockets: boundary position, outward cardinal direction, aperture width, elevation, channel/profile and permitted mates. Rotation transforms all masks and endpoints together. Unused sockets are sealed or explicitly terminated.
4. **Graph fidelity.** Every planned edge has a paired socket and realized crossing. Reconstruct cross-module adjacency from the realized mask and reject missing or invented crossings. Graph cycle rank alone cannot prove physical circulation.
5. **Derived structure.** Floor occupancy and portals determine exposed wall edges. Edge incidence determines convex/concave corners, junctions and ends. Support inner void boundaries. Variant edge/corner profiles match exactly; cosmetic variation cannot alter collision or endpoint positions.
6. **Real door assemblies.** Passage sockets, jamb structural mates, lintel, threshold and wall share position, clear width and height. A portal painted over solid collision, or a wall hole without a frame, fails.
7. **Connected systems.** Pipes/roots declare local endpoints, channel and section profile. Each nonterminal endpoint has exactly one mate. Sources reach installed consumers through the system graph. A fixture port is a real terminal/junction; a cap is explicit.
8. **Constrained obstacles.** Reject the complete obstacle footprint if it touches reserved circulation/approaches, removes reachable approaches, or disconnects final walkable floor. Check incrementally and after all layers. Never erase blocking cells afterward while leaving the obstacle art there.
9. **Neutral kit.** Consistent stone/metal values, wall thickness/height and a small connected utility system with a readable control. One-cell structure and bounded fixtures, no room image tiles. The same catalog serves branching, loop and spine.

## Failure-oriented verification

| Layer | Required proof | Reject |
| --- | --- | --- |
| Topology | Graph flood-fill; family predicates; realized module adjacency equals planned graph | Disconnected node, invented shortcut, graph cycle with no physical alternate path |
| Sockets | Enumerate all declared compatible ordered variant pairs in every supported orientation; same endpoint, opposite normal, equal profile/height/clearance | String-only compatibility, half-cell offset, same-facing ports |
| Seams | Production-rendered pair swatches plus corner and T/X neighborhoods; verify silhouette, collision and clear apertures | Missing material, thickness jump, doubled shadow, disconnected pipe bore |
| Circulation | Final cardinal flood-fill reaches every walkable cell and every approach; reserved/blocked disjoint; door collision agrees | Isolated pocket, route blocked, marker reachable but fixture approach blocked |
| Systems | Every nonterminal paired; source reaches consumers; rendered port meets its service | Floating valve, pipe stopping near fixture, cap hidden by unrelated art |
| Visual construction | Independent structure-only/environment-only review at native and actual phone size | Corner crack, unsupported lintel, disconnected appearance despite coordinate pass |

Pair tests must enumerate the catalog, not only pairs appearing in the three showcase maps. Corner neighborhoods are necessary because pairwise matches can still leave a hole where several units meet. Render swatches with the production painter including scale and clipping. Legitimate highlights need not match pixel-for-pixel, but silhouettes, sections and intended openings must join. Ambiguous pixel results require explicit visual judgment.

For each branching, loop and spine retain topology, sockets, walkability with reserved routes/approaches, collision, structure-only, environment-only, final and phone-size views. Retain seam catalog, final reached/total counts and failed-placement reasons. Final imagery hides overlays so labels cannot cover defects. A visually disconnected candidate fails before biome work even when every numeric assertion passes.

## Inspected unfinished draft limitations

Inspected `location_topology.dart`, `location_tiles.dart`, `location_layers.dart`, `location_review.dart` and gameplay `Cell` on 2026-09-07:

- `StudyCell` duplicates gameplay `Cell`; `room()`/`link()` rasterize while defining topology.
- `StudyStructuralTile` has kind/origin/rotation, no sockets or variant signatures.
- `_convertTopologyToTiles` requires one boundary loop, excluding ring floors with inner voids; its portal is selected on an outer wall rather than realizing a graph socket.
- Layers remove critical cells from blocking sets after placement, risking art/collision disagreement.
- Review samples joint points and portal bounding overlap; it does not enumerate allowed seams or independently verify their appearance.

These findings apply to the inspected unfinished drafts, not the replacement implementation.
