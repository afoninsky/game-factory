# Neutral golden slice — construction review

This candidate implements the owner's explicit PIVOT. One cell-based kit realizes
branching, loop and spine graphs. It is an isolated same-source Flutter review
surface. The owner subsequently accepted its construction, excluding greybox
appearance; the accepted visual foundation is [Buried Conservatory](../buried-conservatory/owner-acceptance.json).

[Open the interactive review](http://192.168.1.110:48591/#/art-study).
Choose a topology and review layer; use New seed for a reflected arrangement.
Tap open floor or a gold mounted control to exercise the final walk mask and
reserved interaction approach. The data icon exposes the generation record.

![Three phone-size locations from the same kit](phone-comparison.png)

## Requested evidence

All showcase views use seed 41. Native review viewport: 720×1120; phone: 360×800.

| View | Branching | Loop | Spine |
| --- | --- | --- | --- |
| Topology | [Graph](branching-topology.png) | [Graph](loop-topology.png) | [Graph](spine-topology.png) |
| Sockets | [Ports](branching-sockets.png) | [Ports](loop-sockets.png) | [Ports](spine-sockets.png) |
| Walkability | [Final mask](branching-walkability.png) | [Final mask](loop-walkability.png) | [Final mask](spine-walkability.png) |
| Collision | [Solids](branching-collision.png) | [Solids](loop-collision.png) | [Solids](spine-collision.png) |
| Structure only | [Construction](branching-structure.png) | [Construction](loop-structure.png) | [Construction](spine-structure.png) |
| Environment only | [Systems](branching-environment.png) | [Systems](loop-environment.png) | [Systems](spine-environment.png) |
| Final | [Assembly](branching-finalView.png) | [Assembly](loop-finalView.png) | [Assembly](spine-finalView.png) |
| Phone size | [360×800](branching-phone.png) | [360×800](loop-phone.png) | [360×800](spine-phone.png) |
| Generation record | [JSON](branching-grid.json) | [JSON](loop-grid.json) | [JSON](spine-grid.json) |

Also retained: [diagnostic overview](diagnostic-overview.png),
[tile-mask catalog](kit.png), and [960×540 landscape / seed 42](landscape.png).

## Verified construction

- Kubernetes analysis is clean; 210 tests passed. `grid_location_test.dart` checks
  150 generated layouts, exact graph realization, reciprocal three-cell sockets,
  source-to-fixture services, reserved routes, all approaches and rejection of
  obstacles that isolate any walkable pocket.
- `grid_renderer_test.dart` enumerates all 8,192 allowed ordered typed seam/variant
  pairs at 14, 32, 14⅔ and 29⅓ pixels per cell. Full section coverage, closed-port
  leakage and production L/T/X/four-cell corner neighborhoods are checked.
  Door-bank support and clear passage are checked separately.
- [Browser checks](browser-check.json): 26 cases, zero runtime errors. Final views
  have two 48×48 logical-pixel targets inside the viewport without overlap;
  control approach inspection and exit-route navigation succeed.
- [Independent Python flood fill](independent-flood-fill.json) reads the exported
  final masks, not the Dart generator's reachability result:

| Layout | Reached / walkable | Reserved cells | Reachable controls | Door assemblies |
| --- | ---: | ---: | ---: | ---: |
| Branching | 290 / 290 | 184 | 2 | 9 |
| Loop | 229 / 229 | 183 | 2 | 9 |
| Spine | 163 / 163 | 126 | 2 | 6 |

Review source: [implementation contract](../../implementation/neutral-grid.md),
[primary-source patterns](../../research/seamless-environments/grid-framework-patterns.md),
[independent visual verdict](visual-review.md).

## Rejected candidates and correction

The first renderer passed centerline seam checks but showed antialiased square
hairlines. Solid tile fills now join without edge antialiasing; full-width and
fractional-scale regression checks were added.

The next candidate passed all walkability checks but had two enclosed one-cell
voids at the loop's lower doorway shoulders. Root and independent reviewer both
rejected their appearance as accidental corner holes. The generator now derives
wall infill at (8,21) and (14,21), retaining the 77-cell courtyard and the exact
floor, fixture and obstacle layout. The correction changes structure itself;
no decoration hides it. All 150 layouts are checked for enclosed singleton voids.

![Rejected voids and corrected wall infill](corner-rejection-and-fix.png)

## Scope and reproducibility

Doors are neutral top-down cutaways with supported jambs and a clear threshold;
raised lintels, door animation and elevated architectural art are not represented.
The code-native tile kit contains no room-sized images. Two module footprints,
three graph families and seeded variants form a bounded framework. New profiles,
elevations and modules require their own compatibility and visual checks.

This is the original construction evidence; its historical review predates the
owner acceptance linked above. The neutral views remain diagnostic, and no
training-renderer replacement is included. Android compilation and exact artifact
hashes are retained in [verification.json](verification.json); no physical
device runtime or performance claim is made by these browser captures.

Run from the bound game worktree:

```bash
./tool/gf test arcane-frontier
./tool/gf analyze arcane-frontier
./tool/gf preview arcane-frontier
node games/arcane-frontier/tool/capture_grid_study.mjs http://192.168.1.110:48591/ games/arcane-frontier/docs/evidence/neutral-grid
python3 games/arcane-frontier/tool/verify_grid_exports.py games/arcane-frontier/docs/evidence/neutral-grid
```

Verified product fingerprint:
`b04e966154792649a6331c5c09b04476eb36ce643bb4287a33d320629e74ef3d`.
Web archive SHA-256:
`cf3b1d40b41b2cf4f88a51c9c93be22f7bb45a793c6239fbf798b19d19d30abd`.
Kubernetes check run: `gf-20260907T145926Z-1284101-13844`.
Raw local logs: `.gf/neutral-check-4.log`, `.gf/neutral-preview-3.log`,
`.gf/neutral-browser-final-candidate.log`.

Historical `.gf` paths below are relocated through the [retention record](../../implementation/location-framework-retention.json).
