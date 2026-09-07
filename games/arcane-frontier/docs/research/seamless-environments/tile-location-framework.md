# A connected tile-location framework for Arcane Frontier

Research date: 2026-09-07. Scope: a reusable 2D location framework for the
current Flutter + Flame 1.38.2 game. This is technical research, not visual
acceptance or a request to add a dependency.

## Recommendation

Build a **graph-first, socketed-macrotile framework whose logical masks are the
authority; use autotiling only to choose the visual skin**:

```text
topology family + seed
  -> connected location graph
  -> room/chunk modules joined at compatible ports
  -> walk / wall / wet / reserved masks
  -> terrain and wall tile selection
  -> anchored workstations and obstacles
  -> decoration and overhead layers
  -> deterministic validation or a typed failure
```

Dormans' original work separates the intended level structure from the space
generated to accommodate it. That is the missing separation here: connectivity
must exist before tiles and props are chosen.
[Dormans, *Adventures in Level Design*](https://www.pcgworkshop.com/archive/dormans2010adventures.pdf)

The most comparable implementation is Edgar. It combines an explicit level
graph with handmade room templates, connects templates only at compatible doors
without overlap, and closes unused potential doors with authored blockers.
Arcane Frontier should adopt that small pattern in plain Dart, not import the
Unity tool.
[Edgar source and overview](https://github.com/OndrejNepozitek/Edgar-Unity),
[room/door contract](https://ondrejnepozitek.github.io/Edgar-Unity/docs/basics/room-templates/),
[door-blocker example](https://ondrejnepozitek.github.io/Edgar-Unity/docs/3d/examples/basics/)

## Why the current pass disconnects visually

The retained exports are documented as complete background/architecture groups
with center-bottom anchors and translation/uniform scaling only. Their own
README says they are **not** interchangeable wall sockets or collision
definitions.
[Production asset README](../../../art/production/layered-interiors/README.md)
The [assembled comparison](../../evidence/layered-interiors/biome-comparison.png)
shows the consequence: large greenhouse, shelf and pipe illustrations are
repeated as freestanding pictures while the floor and wall shell form a separate
visual system. They do not share exact endpoints, thickness, perspective seams
or continuation rules. No placement algorithm can make arbitrary pairs read as
one built environment.

At inspection time, the study tests already swept 60 seeds for repeatable
geometry, route samples, access points, wall joints and portal clearance.
[Study test](../../../test/art_study_scene_test.dart) Those checks are useful,
but cannot replace a modular art contract; the study source is also actively
being revised. This is primarily a representation and review problem, not a
prompt-wording problem.

## Minimal framework contract

Use four distinct units:

| Unit | Owns |
| --- | --- |
| `LocationGraph` | Entry, exit, landmark/work-room roles and required edges; families such as branching nave, archive loop and service spine |
| `ModuleTemplate` | Multi-cell footprint, logical masks, boundary ports, layer payloads and named object anchors |
| `TileVariant` | One local floor, wet-edge or wall transition selected from neighbouring semantic cells |
| `ObjectRecipe` | A workstation, obstacle or decorative cluster attached to an allowed anchor |

Generate each location graph connected by construction: start with a tree or an
authored graph-grammar result, then add optional loop edges. Do not scatter rooms
and try to repair them afterward. After module placement, flood-fill the **actual
walk mask** from the entry and require the exit, every required port and every
interactable access point in the same component. The second check catches an
abstract edge physically blocked by a wall, water or obstacle.

A module port is more than `door`. It needs side/direction, cell interval,
passage width and clearance, kind, wall thickness/cutaway profile, material
family, visual contact interval, connector art, unused-port blocker and allowed
transforms. Two modules connect only when opposed ports match and their
footprints do not overlap. The graph edge owns one continuous passage plus its
jambs, lintel/arch, threshold and returns; props cannot move or hide it.

For local floor, path and wet/dry transitions, store canonical edge/corner
signatures. Tiled distinguishes corner, edge and mixed terrain sets; complete
two-terrain corner or edge sets use 16 patterns, while mixed sets can reach 256
and can sometimes use a reduced 47-pattern blob set. Its Patterns view exposes
missing cases. This favors several small semantic sets over one combinatorial
"everything connects" atlas.
[Tiled terrain sets](https://doc.mapeditor.org/en/stable/manual/terrain/)

Matching labels are insufficient: every allowed pair must also paint the same
contact position, thickness, perspective and lighting across its seam. Before
biome art, build a neutral connection test map containing every straight, inner
corner, outer corner, T, cross, end, door, breach and height-transition case.

## Layers and obstacles

Use one fixed, independently toggleable order:

| Order | Layer | Examples |
| ---: | --- | --- |
| 0 | semantic/debug | walk, wall, wet, reserved route, room and port IDs |
| 1 | ground | opaque floor |
| 2 | transitions | edges, thresholds, quiet wear |
| 3 | installed underlay | beds, drains, grates, rugs, pipe runs |
| 4 | low structure | low walls, rubble, true static obstacles |
| 5 | world Y-sort | actors, workstations, props by foot point |
| 6 | overhead | high walls, arches, glazing, canopy, cutaway masks |
| 7 | effects/cues | light accents and interaction feedback |

Tiled supports ordered tile, object, image and group layers. Object layers hold
free-positioned polygons/polylines and per-object properties; tile-object
instances inherit typed properties, and tile collision shapes can be inspected
on the map.
[Tiled layers](https://doc.mapeditor.org/en/latest/manual/layers/),
[custom properties](https://doc.mapeditor.org/en/stable/manual/custom-properties/),
[collision editor](https://doc.mapeditor.org/en/stable/manual/editing-tilesets/#tile-collision-editor)

Every placeable definition should separate sprite/pivot, visual and overhang
bounds, render band, collision and player-clearance footprints, access point,
required anchor/surface tags, allowed transforms and attachment endpoints.
Reserve ports, door throats, mandatory routes and interaction approaches first;
then place installed systems, workstations, obstacles and finally non-blocking
decoration. Accept a candidate only if it fits its allowed mask, intersects no
exclusion, preserves flood-fill reachability and does not occlude a protected
interaction region. Roll back the object, never the required connection.

Flame components provide `priority` for draw order and `SpriteBatch` for atlas
regions when profiling later justifies batching.
[Flame priority](https://docs.flame-engine.org/latest/flame/components/components.html#priority),
[SpriteBatch](https://docs.flame-engine.org/latest/flame/rendering/images.html#spritebatch)
Rendering order must not determine collision or reachability. Tiled is a good
visual authoring option, but `flame_tiled` is not currently a game dependency;
adopting it should be a separate measured decision. The runtime contract should
remain plain Dart and renderer-independent.

## Why WFC cannot be the topology guarantee

WFC's original repository defines local similarity through allowed small
patterns and describes its simple tiled model as adjacency-constraint
propagation. It also notes that long-distance correlations fall off quickly in
unconstrained/easy tilesets and that collapse can end in contradiction.
[Original WFC repository](https://github.com/mxgmn/WaveFunctionCollapse)

Therefore locally valid neighbours can still form separate loops, islands or
sealed regions. That is an inference from the stated constraint scope, not a WFC
bug. If WFC is used, first lock the graph-required passage and door mask, then
let it choose surface/decorative variants inside the remaining zones. It must
have a bounded retry/failure result and never own reachability.

## Verification and human review

Return either an immutable `LocationRecipe` or a typed diagnostic. Record the
topology family, seed, module/tile IDs, object placements and generator/schema
versions; a bare seed is not durable when algorithms or assets change.

Static kit checks should require all topology roles to have modules, all required
tile signatures to resolve, every port to have an opposite and blocker, allowed
transforms to preserve sockets, and an all-pairs seam sheet to contain no gap,
double wall or clipped cap.

Each recipe must prove graph edges realized exactly once, ports matched or
closed, flood-fill reachability with player clearance, obstacle exclusions,
installed-system endpoints and explicit memory/count/retry budgets. Seed sweeps
should measure coverage of topology families, modules, ports, tile signatures
and object recipes—not just count seeds. Exhaust small combinations where
tractable and retain each failing recipe as a regression fixture. This is the
property-based testing model: state invariants and exercise them on generated
inputs.
[Claessen and Hughes, *QuickCheck*](https://doi.org/10.1145/351240.351266)

Automation cannot decide whether a room reads as one believable place. Tanagra's
mixed-initiative work gives the generator fast variation and playability checks
while retaining human constraints and judgment. That is a better division than
asking an image model to be the final designer.
[Tanagra original paper](https://doi.org/10.1145/1822348.1822376)

For each review candidate, show the same recipe at actual portrait phone size as
topology/ports, semantic masks and flood-fill, tile/collision bounds, structure
only, environment without its hero prop, final gameplay and grayscale. Select
the simplest, most branched, looped, densest, sparsest and rare-connector cases;
do not present two arbitrary seeds. The human rubric is: joined construction,
uninterrupted circulation, biome identity without a hero prop, functional
workstation attachment, credible obstacles, readable interactions and tolerable
repetition.

## Recommended stop point

1. Retain the current large illustrations as references or one-off hero
   assemblies, not tiles.
2. Author one neutral greybox kit: exact masks, module outlines, ports, blockers
   and the connection test map.
3. Prove branching, loop and spine locations and have a human approve their
   construction at phone size.
4. Paint Victorian stone/glass/metal inside the locked seam guides. Image
   generation may propose material or ornament, but must not redefine contacts.
5. Add biome systems and objects at named anchors, run coverage sweeps, and
   review selected renders.

Stop after the first kit produces several materially different locations that
all satisfy this sentence: **every location realizes a connected approved graph
through paired visual ports, and later layers can decorate but cannot alter that
truth.**
