# Reusable location-authoring evidence

This directory proves the Buried Conservatory kit as a reusable, cell-based
authoring capability. It does not approve replacing Arcane Frontier's current
production training flow.

## Demonstrations

Each family was generated at seed 41 by `ConservatoryLayers.generate`, rendered
from the same 328-tile single-cell atlas, and exported through the running
Flutter web build.

| Family | Architectural distinction | Evidence |
| --- | --- | --- |
| `branching` | Accepted ten-module branching golden slice | `branching/` |
| `loop` | Nine-module courtyard circulation loop, cycle rank 1 | `loop/` |
| `spine` | Seven-module gallery sequence with declared four-node backbone | `spine/` |

Every family contains structure-only, environment-only, final 720×1120,
360×800 phone overview, 360×800 phone detail, and a generation record. The
records contain grid topology, module sockets, doors, floor/wall/walk/collision
masks, obstacles, fixtures, roots, irrigation, presentation layers, and the
atlas manifest.

## Proof chain

- `browser-check.json`: 15 same-source browser cases, family/view controls,
  semantic target sizing, fixture inspection, exit routing, walkable-cell and
  blocked-obstacle input, and runtime-error collection.
- `independent-verification.json`: parser-independent graph, connectivity,
  movement, placement, continuous-system, glazing, atlas, golden-slice, image,
  and browser-evidence verification.
- `independent-visual-review.md`: human visual inspection of representative
  overview, layer-isolation, and phone/detail captures.
- `verification-summary.json`: remote Flutter checks and Android/web artifact
  identities.

Regenerate this evidence with the commands in
`docs/implementation/location-authoring.md`. Generated evidence belongs in a
new directory; the accepted `neutral-grid/` baseline remains immutable.
