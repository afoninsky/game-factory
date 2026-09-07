> **SUPERSEDED EXPERIMENT — not part of the accepted location kit.**
> Retained for provenance. Use [the artwork index](../../README.md) and the cell framework handoff instead.

# Dungeon asset exports

Five generated masters support the dungeon biome study in the approved
Victorian, steampunk and magic direction. These are reusable asset candidates;
the assembled dungeon variants remain subject to owner review.

Run from the game directory:

```sh
uv run --with pillow --with numpy python tool/export_dungeon_art.py
```

The existing `tool/export_art.py` records the owner's 2026-09-06 authorization
for deterministic offline image processing. Pillow and numpy are authoring
tools only. `export-manifest.json` records their versions, exact generated
origins, retained master and output SHA-256 hashes, dimensions, alpha counts,
pivots, allowed transforms, exporter hashes and decoded RGBA allocation.

| Asset | Export size | Treatment |
| --- | --- | --- |
| `vault_floor` | 512 × 512 | Full RGB master reduced to 512; shared smoothstep wrap overlap |
| `wall_stone` | 512 × 512 | Same; intended for wall faces |
| `broken_arch` | 768 × 759 | Native alpha trim, uniform reduction, 8px transparent padding |
| `archive_shelves` | 768 × 720 | Same |
| `copper_pipe_cluster` | 758 × 768 | Same |

Sprites retain their supplied alpha and colors. Premultiplied Lanczos
resampling prevents invisible RGB from bleeding into edges; there is no chroma
key, opacity threshold, color replacement or reconstructed transparency. Trim
bounds include every nonzero source-alpha pixel. All outputs permit translation
and uniform scaling only. Sprite pivots are centered at the bottom of visible
bounds; collision footprints and wall connection sockets are not inferred from
the painted illustration.

The surfaces reuse `repeatable()`, `seam_metrics()` and `sha256()` from
`export_seamless_art.py`. A 64px overlap on each axis blends the source wrap,
then the resulting 448px square returns to 512px. No mirrored pattern is baked
into the export. Boundary/interior mean RGB-delta ratios are 1.42/1.06 for the
floor and 1.39/1.07 for the wall. These describe edge discontinuity, not visual
novelty.

`alpha-validation.png` shows each exported sprite at native size on light and
dark backgrounds, plus aspect-preserving phone-size samples supplied by the
renderer contract. `terrain-repeat-validation.png` shows 2 × 2 repetitions at
native texture size. Visual inspection found no conspicuous colored fringe or
square backing after export and no obvious surface wrap seam. Colored pixels
exist in the source silhouettes, so larger future display sizes should be
reviewed again. The wall's horizontal weathering bands repeat visibly across
large uninterrupted areas; use it on clipped wall faces, with structural
breaks and varied texture offsets.

The five outputs occupy 8.554 MiB decoded as RGBA8, before renderer caches or
GPU overhead. This is an allocation estimate, not a device performance result.
The three architectural illustrations are unsplit: placement must keep their
walls, shelving and arches clear of interaction cues. At a 390px phone width,
the supplied bounds produce approximately 63 × 62px arch, 53 × 50px shelves
and 76 × 77px pipe-cluster sprites; fine ornament is secondary to silhouette.
