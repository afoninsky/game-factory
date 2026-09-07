# Buried Conservatory golden slice

One branching layout, seed 41, rendered by the game's Flutter source at
`/#/conservatory-study`. The owner accepted the underlying neutral construction;
this biome's appearance and structure are now accepted as the framework foundation.
See [the owner acceptance](owner-acceptance.json). Loop and spine remain neutral.

| View | Evidence |
| --- | --- |
| Structure only | [structure.png](structure.png) |
| Environment only, with dim floor context | [environment.png](environment.png) |
| Final assembled scene | [finalView.png](finalView.png) |
| 360×800 phone overview | [phone.png](phone.png) |
| 360×800 phone detail at 2× | [phone-detail.png](phone-detail.png) |
| Landscape | [landscape.png](landscape.png) |
| Actual reusable RGBA atlas | [tile-atlas.png](tile-atlas.png) |
| Cell rectangles, masks and profiles | [tile-manifest.json](tile-manifest.json) |

The cream stone floor, raised architectural trim, supported door cutaways,
irrigation, roots, planting and mounted cyan/brass controls are independent cell
layers. Every painted tile has a one-cell footprint. Environmental decoration
occupies existing walls and obstacle cells; it creates no new collision.
The [asset kit](../../../art/production/conservatory-tiles/README.md) describes
selection, source art and reuse constraints.

## Evidence and limits

`generation-record.json` exports the exact grid used for rendering and navigation.
`independent-verification.json` records complete JSON equality against the accepted
neutral branching export and independent cardinal flood fill: **290/290 walk cells,
184 reserved cells, two reachable fixture approaches, 12 obstacles, nine doors**.
The 328-tile atlas is exported from the renderer itself; it is not a painted kit mockup.

Tests enumerate 17,152 allowed ordered seam combinations at both 64 and 15.65
pixels (34,304 rendered checks), plus L/T/X/four-cell corners, transparent sprite
bounds and all four doorway orientations. Phase constraints are part of seam
compatibility; arbitrary phase randomization is not allowed.
`browser-check.json` records actual Flutter views, fixed 48-screen-pixel fixture
hit regions and navigation checks. Overview shows the whole layout; Detail and
pan/pinch expose the same cells at a closer scale. Neither view changes gameplay.

The first three art assemblies were independently rejected before this handoff:
first for strong floor repetition and flat wall bands; next for isolated-looking
rosettes and roots that looked like service tubing. A third pass made those connections visible but still lacked greenhouse architecture; iron glazing and mounted beds address that remaining finding. Construction checks passing
did not qualify those appearances. Final review and exact build provenance are
recorded alongside these files.

This is an isolated review scene, not integrated combat or world generation.
Browser captures demonstrate appearance and interaction, not Android device
performance, save compatibility or a closed-door animation. Owner visual and structural acceptance is recorded; this does not establish
physical-device performance or authorize release.

## Reproduce

From the bound game worktree:

```sh
./tool/gf check-game arcane-frontier
./tool/gf preview arcane-frontier
review_dir="$(mktemp -d -t arcane-conservatory.XXXXXX)"
# Use the current URL returned by gf preview.
node games/arcane-frontier/tool/capture_conservatory.mjs "$preview_url" "$review_dir"
python3 games/arcane-frontier/tool/verify_conservatory_export.py "$review_dir"
```

## Accepted capture verification (historical)

**222 tests passed**, clean analysis; same-source Android debug compilation passed.
All seven browser captures passed with zero runtime errors. Both phone camera
states selected the same floor cell and rejected blocked taps; fixture targets
remained exactly 48×48 screen pixels. The exported glazing graph independently
matched all 270 directed rail/glass ports on the original 50 wall supports.
Exact source, artifact and atlas hashes: [verification.json](verification.json).
That immutable receipt predates owner acceptance; its pending-review text records
that earlier stage. [Owner acceptance](owner-acceptance.json) supersedes that status.
The later main-integration checks are in
[handoff-verification.json](handoff-verification.json).

[Independent visual review](independent-visual-review.md): ready for owner visual
review at capture time. The owner subsequently accepted this result. Its clean,
formal appearance, repeated planting cadence and restrained ruin/danger are known
characteristics of the accepted foundation, not reasons to reopen it implicitly.

[Combined layer board](review-board.png) · [Native phone views](phone-board.png)

Current transfer entry point: [location framework handoff](../../implementation/location-framework-handoff.md).
Historical local artifact/log paths are resolved by [the retention record](../../implementation/location-framework-retention.json).
