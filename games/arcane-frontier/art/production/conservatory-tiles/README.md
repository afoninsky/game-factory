# Buried Conservatory cell kit

Owner-accepted visual and structural foundation; see
[the immutable receipt](../../../docs/evidence/buried-conservatory/owner-acceptance.json).
This kit styles the accepted neutral seed 41 grid; it does not replace the game's training renderer or style loop/spine.

`tile-atlas.png` and `tile-manifest.json` are exported from the **same RGBA atlas
painted by the Flutter scene**, not an illustration of an imagined kit. Each of
328 content rectangles is 64×64 pixels with a one-cell footprint and two pixels
of extruded gutter. Atlas size: 1088×1428. Use the manifest rectangles, not 64-pixel
steps through the packed image.

| Tile family | Count | Selection |
| --- | ---: | --- |
| Ivory floor | 64 | World-aligned 8×8 material phase |
| Stone wall, inner/outer corners, junctions | 128 | NESW mask × 2×2 phase × 2 interior variants |
| Irrigation | 32 | NESW socket mask × 2 variants |
| Roots | 32 | NESW socket mask × 2 variants |
| Glazed iron trellis | 48 | NESW mask × intact/broken/open pane |
| Plant / planter / soil / moss | 12 | 3 variants each |
| Workstation / threshold / jamb | 12 | 4 orientations each |

A module is a cell arrangement. **No room-sized image is a tile.** Four generated
source images are two materials and two compact sprites in
`assets/images/conservatory_tiles/`; [prompts](prompts.md) record their provenance.
The baker is `lib/location_framework/conservatory_tiles.dart`. Render order and
independent layers live in `conservatory_renderer.dart` and `conservatory_layers.dart`.
The renderer caches its atlas for the study screen and disposes it on exit.

## Assembly contract

Generate `ConservatoryLayers.golden()`, consume its unchanged `location` for
movement/collision, and select tile IDs from masks and world phase. Floor phases
must advance with cell coordinates; randomly picking arbitrary phase tiles is
not an allowed seam. Wall cosmetic marks remain inside the matching profile.
Roots, irrigation and trellis use reciprocal typed endpoints. Glazing additionally declares paired rail sockets at offsets 0.1875/0.8125 (width 0.05) and a central glass region of width 0.625; workstation inlets
connect to original mounted service cells. Planting is bounded to existing wall
supports or the 12 pre-existing obstacle cells, never a new blocking footprint.
There are 50 wall plant cells in five anchored runs. Decoration does not alter
reserved circulation or fixture approaches.

Doorways are supported top-down cutaways: oriented jambs and edge thresholds
around the existing three-cell openings. No closed-door or raised lintel state
is implied. The slice proves one biome on one accepted layout, not arbitrary
biome compatibility, streaming, combat or device performance.

## References

The kit uses edge constraints and variants as described in the
[Tiled terrain documentation](https://doc.mapeditor.org/en/stable/manual/terrain/).
Extruded gutters address the source-rectangle sampling behavior documented by
[Flutter drawImageRect](https://api.flutter.dev/flutter/dart-ui/Canvas/drawImageRect.html).
Topology-first rationale and sources remain in
`docs/research/seamless-environments/grid-framework-patterns.md`.

See `docs/evidence/buried-conservatory/README.md` for rendered views and verification.

The architectural reference is a Victorian glasshouse, rather than a generic
plant-filled masonry room. Kew documents the Palm House's historical green-tinted
glazing, curved panes and connected perimeter hot-water services in
[its own account](https://www.kew.org/read-and-watch/palm-house-secrets-facts).
The game interpretation uses aged iron supports, pale green glazing and connected
botanical services; its damage and magical instrument details are fictional.
