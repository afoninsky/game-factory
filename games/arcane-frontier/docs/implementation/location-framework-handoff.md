# Historical tiled/study location-framework handoff

> **Not the production authoring entry point.** This retained handoff describes
> the accepted Buried Conservatory study and the old cell/atlas diagnostic path.
> Do not follow its former "next objective", `lib/location_framework/`,
> `/#/conservatory-study`, or `/#/art-study` instructions to author a production
> location. Start instead with [production location authoring](location-authoring.md)
> and [the current presentation handoff](location-presentation-handoff.md).
> The historical material below remains provenance only.

This is the implementation entry point for the accepted **neutral construction
framework** and **Buried Conservatory visual/structural foundation**. The immutable
[owner acceptance](../evidence/buried-conservatory/owner-acceptance.json) binds the
exact source files, four source PNGs, exported atlas/record and seven accepted
captures. Current art decisions belong to the canonical Obsidian note located by
[environment-assets.md](../design/environment-assets.md); this document describes
the implementation and retained evidence, not a competing design brief.

> Continuation: the subsequently authorized multi-family authoring capability is
> documented in [reusable location authoring](location-authoring.md). This handoff
> remains the immutable baseline and provenance record.

The historical handoff recorded **apply the same Conservatory kit to loop and
spine locations** as a possible next objective. That is not an active objective
and must not be resumed from this document. Restoration, archive cleanup and
this retained provenance do not authorize another biome, gameplay integration or
release work.

## Choose the correct implementation

| Surface | Entry point | Scope |
| --- | --- | --- |
| Neutral construction | `/#/art-study`; [grid_study_screen.dart](../../lib/location_framework/grid_study_screen.dart) | Branching, loop and spine; graph/socket/mask diagnostics and code-painted one-cell kit |
| Accepted Conservatory | `/#/conservatory-study`; [conservatory_screen.dart](../../lib/location_framework/conservatory_screen.dart) | Fixed branching seed 41; real RGBA cell atlas, connected glazing, installed services and phone camera |
| Superseded cutout exploration | [lib/art_study](../../lib/art_study) | Archived source only. Its `/legacy-art-study` route is retired; do not extend it or use its capture tools for production work. |

Neither active study replaces the training game's renderer, combat or saves.
The old directory name `art_study` and `lib/location_framework` are not the
production framework. New production work begins with
[location-authoring.md](location-authoring.md) and
`lib/location_presentation/production.dart`.

## Grid generation and invariants

[grid_location.dart](../../lib/location_framework/grid_location.dart) is plain
Dart, importing the existing gameplay `Cell` and cardinal `Direction` from
`game/laboratory.dart`. Its entry point is:

```dart
final location = GridLocation.generate(
  family: LocationFamily.branching, // loop or spine are also supported
  seed: 41,
);
final route = location.path(location.entry, location.exit);
final reached = location.floodFill();
final evidence = location.toJson();
```

Generation proceeds in this order:

1. Build `TopologyGraph` before stamping cells. Branching is a tree with a junction;
   loop has cycle rank one; spine has a named four-node backbone and side alcoves.
   Seeds reflect the embedding and vary decoration; they do not invent arbitrary
   graph families.
2. Realize each graph node with one `GridModule`. The macro lattice is 3×4; modules
   occupy 7×7 cells with stride 7 and one-cell outer margin, producing a 23×30 grid.
   Chambers have a 5×5 interior, galleries a 3×3 interior. Three-cell-wide arms reach
   **only** graph-requested border sockets. A module is an arrangement, never an image.
3. Union module floors, derive the eight-neighbour wall shell, then fill enclosed
   singleton voids as structural backing. Large courtyard components remain void.
   Reconstruct actual inter-module adjacency and require equality with graph edges.
4. Reserve connected centerlines, widened by one cell where floor exists. Install
   two fixtures with wall-mounted service ports and adjacent reachable approaches.
   Route one connected pipe system and one separate root system.
5. Propose obstacles and accept each whole proposal only if it avoids reserved
   circulation/approaches and cardinal flood fill reaches **every** remaining walk
   cell. Never repair a painted obstruction by silently clearing collision later.
6. Reject invalid candidates through `diagnostics`: connectivity, endpoints,
   source/cap/fixture semantics, wall support, approaches and actual graph realization.

`walk` is authoritative for movement. `collision` contains walls and occupied floor;
void outside `floor` is also nonwalkable. Use `path`, `floodFill` and fixture
`approach` directly rather than deriving a second navigation map from art.

`ModuleSocket` requires three unique contiguous edge cells, opposite directions
and reciprocal alignment. `DoorSeam.cellsA/cellsB` are the clear floor opening;
jambs occupy the adjacent supported wall banks. Door art is an oriented top-down
cutaway and threshold, not a raised lintel or a closed-door gameplay state.

The following retained seed-41 records make regressions inspectable:

| Family | Modules / graph edges | Final walk / reserved | Fixtures / obstacles / doors |
| --- | ---: | ---: | ---: |
| Branching | 10 / 9 | 290 / 184 | 2 / 12 / 9 |
| Loop | 9 / 9 | 229 / 183 | 2 / 11 / 9 |
| Spine | 7 / 6 | 163 / 126 | 2 / 9 / 6 |

The accepted Conservatory uses the complete
[branching-grid.json](../evidence/neutral-grid/branching-grid.json) unchanged:
304 floor cells, 186 wall cells, 85 pipe cells and 16 root cells. The loop's repaired
wall pockets at `(8,21)` and `(14,21)` remain a distinguishing regression; its
77-cell courtyard must not be filled as an incidental consequence.

## Decorative plan and typed endpoints

[ConservatoryLayers.golden()](../../lib/location_framework/conservatory_layers.dart)
currently constructs **only branching 41**. `location`, `irrigation`, `roots` and
`workstations` expose the existing model and systems. No decoration creates a new
blocking footprint. The 12 floor planters dress existing obstacles. Fifty wall
plant cells form five anchored support runs; each has a parent/children, mask,
physical wall support and reciprocal glazing connections.

Nearby irrigation/root references are contextual, not invented connections into
those systems. Actual irrigation terminates at mounted fixtures. Glazing has its
own declared profiles. `protectedCells` keeps planting clear of circulation,
fixture bodies/approaches, original services and doorway banks.

NESW bits are **1 / 2 / 4 / 8**. `TileConnections.canJoinTiles` checks profile,
width/elevation and reciprocal open/closed sides; `allAllowedKitSeamPairs`
enumerates the neutral kit. A closed/closed seam is allowed adjacency, not an
assertion that two networks connect.

| Section | Width in cells | Other contract |
| --- | ---: | --- |
| Floor / wall | 1 | Elevation 0 |
| Pipe | .18 | Elevation .35; fixture mount is an explicit terminal |
| Root | .10 | Elevation .08; curved interior, straight endpoint collars |
| Glazing center spine | .10 | Edge offset .5 |
| Two glazing rails | .05 each | Offsets .1875 and .8125 |
| Glass region | .625 | Offset .5; transparent pane, preserved at seams |

Glazing offsets use global **x** along north/south edges and global **y** along
east/west edges. Opposite edges keep the same offset. All 270 directed rail/glass
ports on the fifty supports have an exact reciprocal match. Troughs and foliage
remain within their supporting cell and preserve endpoint collar windows.

## Rendering and atlas contract

[conservatory_tiles.dart](../../lib/location_framework/conservatory_tiles.dart)
bakes the atlas from four retained sources in
[assets/images/conservatory_tiles](../../assets/images/conservatory_tiles) plus
socket-preserving geometry. [Source prompts](../../art/production/conservatory-tiles/prompts.md)
record provenance. No full-location painting or room-sized cutout participates.

`ConservatoryTileKit.load()` returns a kit owning one `ui.Image`, its `slots` and
`manifest`. The screen caches that future and disposes the image on exit; the
loader is not a process-wide cache. `paint(canvas, id, destination)` samples the
manifest's source rectangle. `pngBytes()` exports the same atlas actually drawn.

| Family / IDs | Count | Selection |
| --- | ---: | --- |
| `floor/<phase>` | 64 | `floorPhase(cell)`: world-aligned 8×8 phase |
| `wall/<mask>/<phase>/<variant>` | 128 | NESW mask, `wallPhase(cell)` 2×2 phase, two variants |
| `pipe/<mask>/<variant>`, `root/<mask>/<variant>` | 64 | Existing system mask and two variants |
| `trellis/<mask>/<variant>` | 48 | Existing support graph; intact, broken or open pane |
| `plant`, `planter`, `soil`, `moss` / `<variant>` | 12 | Three bounded variants each |
| `workstation`, `door`, `jamb` / `<orientation>` | 12 | Four orientations: north, east, south, west |

All **328 content rectangles are 64×64 with a 1×1 gameplay footprint**. Two-pixel
extruded gutters produce a 1088×1428 RGBA atlas with 68-pixel packing stride. Read
`slots`/manifest rectangles; never sample it in unpadded 64-pixel steps. Arbitrary
material-phase randomization is not a valid seam. Damage, roots and foliage may
vary inside cells while their declared edge sections stay fixed.

[conservatory_renderer.dart](../../lib/location_framework/conservatory_renderer.dart)
layers substrate/floor, supported masonry and doors, glazing architecture, services,
planting and fixtures. Glazing remains visible in both Structure and Environment
views because it is the physical support for those beds. Environment dims floor
context. Camera overview/detail, pan/zoom and 48-screen-pixel fixture hit regions
belong to the study screen; camera changes never change a gameplay cell or path.

## Retained evidence and reproduction

Start with [owner-acceptance.json](../evidence/buried-conservatory/owner-acceptance.json),
[generation-record.json](../evidence/buried-conservatory/generation-record.json),
[visual review](../evidence/buried-conservatory/independent-visual-review.md),
[accepted views](../evidence/buried-conservatory/README.md) and
[verification.json](../evidence/buried-conservatory/verification.json).
These files, source art and the exported atlas are in the repository. Old `.gf`
logs, retired worktree paths and a running private preview are not prerequisites.
Historical binary/log retention is indexed by
[location-framework-retention.json](location-framework-retention.json), which
resolves old artifact paths into main's
`.gf/worktree-archives/arcane-frontier-art-20260907/gf` archive. The private preview
is stopped during worktree cleanup; its recorded URL is historical, not a promise
of a live service. Source and accepted visual evidence remain usable without that
archive or preview.
The [retirement receipt](location-framework-retirement.json) records the completed
fast-forward to main, verified archive and removal of only the art worktree/branch.

The accepted check had **222 passing tests** and clean analysis. Neutral tests
cover 150 generated layouts and full-section seams at integer/fractional scales.
Conservatory tests render **17,152 ordered mask/phase/variant seam cases at each
of 64 and 15.65 pixels**: 34,304 composed cases, with all center/rail/glass sections,
closed-edge leakage, integrated coverage, corners, doorway orientations and alpha
bounds checked. Actual browser evidence covers seven views and the phone camera's
movement/blocked-tap/fixture-coordinate contract. Android compilation passed;
physical-device performance and production gameplay integration were not established.

The [final handoff verification](../evidence/buried-conservatory/handoff-verification.json)
records the combined current-main result: **265 tests**, clean analysis, a fresh
web and Android build, all seven captures pixel-identical to acceptance, and the
retired cutout images absent from both bundles. Historical receipts keep their
original hashes and test counts. Strict verification also checks both receipts
linked by owner acceptance, so later annotations cannot silently invalidate them.
The [independent transfer review](../evidence/buried-conservatory/handoff-review.json)
found no remaining blockers before commit and worktree retirement.

For read-only verification of the retained acceptance, from the repository root:

```sh
python3 games/arcane-frontier/tool/verify_conservatory_export.py \
  games/arcane-frontier/docs/evidence/buried-conservatory \
  --verify-accepted-baseline --output-dir /tmp/arcane-conservatory-verification
```

This standard-library helper independently flood-fills the exported final mask,
compares the complete grid to accepted branching 41, checks RGBA atlas bounds and
matches every glazing profile to its neighbour and atlas declaration. Strict mode
also verifies every file in the immutable acceptance receipt, plus the retained
production atlas/manifest copies. Reports go to `--output-dir`; accepted evidence
need not be rewritten. Without strict mode, the helper checks current golden-slice
construction but does not require unchanged art hashes. It does not confer new
visual acceptance or yet validate a Conservatory loop/spine scene.

For a read-only reproduction of this historical study, first create/bind a game
worktree as required by `AGENTS.md`, then use the normal Kubernetes and
same-source tools:

```sh
./tool/gf workflow status arcane-frontier --json
./tool/gf check-game arcane-frontier
./tool/gf preview arcane-frontier
./tool/gf preview status arcane-frontier --json
```

Set `preview_url` to the returned preview base URL, then capture into a **new**
directory rather than overwriting acceptance:

```sh
review_dir="$(mktemp -d -t arcane-conservatory.XXXXXX)"
node games/arcane-frontier/tool/capture_conservatory.mjs "$preview_url" "$review_dir"
python3 games/arcane-frontier/tool/verify_conservatory_export.py "$review_dir"
```

Neutral evidence uses `capture_grid_study.mjs` and `verify_grid_exports.py` in the
same tool directory. The browser harness requires Node with built-in WebSocket
support and Chromium; the Python verifiers have no third-party dependencies.

## Extension boundary and known limits

For the next requested objective, keep this branching acceptance intact and reuse
the **same kit** for loop and spine. The missing seam is the fixed `golden()`
decorative planner and Conservatory study/export assumptions, not a need to replace
the topology generator or commission new location paintings. Introduce that change
only in the next task, retaining three-family topology/approach tests and adding
each new biome-layer realization and actual phone/structure/environment review.

This is a bounded two-module, three-topology framework. Seeds provide reflected
embeddings and safe object variants, not an unrestricted dungeon grammar. New
modules, elevations, cross-system fittings, closed doors or footprint changes need
explicit contracts and tests. Runtime baking has not been profiled on a physical
device. The accepted scene remains clean/formal with visible planting cadence and
restrained ruin/danger; acceptance is of this foundation, not proof of every future
biome, encounter, performance target or release condition.
