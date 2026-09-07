> **SUPERSEDED EXPERIMENT — not part of the accepted location kit.**
> Retained for provenance. Use [the artwork index](../../README.md) and the cell framework handoff instead.

# Layered interior asset exports

The exporter uses seven retained, full-resolution RGB masters in this directory:
`conservatory_edge-master.png`, `archive_edge-master.png`,
`service_edge-master.png`, `threshold_arch-master.png`,
`conservatory_station-master.png`, `archive_station-master.png` and
`service_station-master.png`.

Run from the game directory:

```sh
uv run --with pillow --with numpy python tool/export_layered_interiors.py
```

Import an explicitly supplied generated origin with repeated
`--source ASSET_ID /absolute/path/to/generated.png` arguments. Copying preserves
the complete master byte for byte; an existing different master is not replaced.
Subsequent exports require only retained masters and the manifest. The exporter
does not search generation directories, infer source paths or read/edit
`prompts.json`.

Both the initial generation and subsequent transparency edits returned RGB;
their checkerboard, white or black backgrounds were baked into the images.
These outputs do not contain native source alpha. The existing owner authority
for deterministic offline background extraction is recorded in
`tool/export_art.py` and the earlier training-annex exporter. It was explicitly
confirmed for this set after inspecting those failures.

The exporter derives alpha using source-specific near-neutral color gates,
exterior connectivity, inspected seeds for enclosed gaps, and bounded gap
regions around conservatory roots and lamp scrollwork. The three edge assemblies
use the strict neutral gate for enclosed gaps throughout the silhouette. A
two-source-pixel neutral matte cleanup follows the light-background extraction.
The manifest records exact gates, regions, seeds and removed-pixel counts. This
is a reviewed extraction for these retained sources, not a general background
removal algorithm. Colored glass and pale material interiors require visual
inspection; transparent glass transmission is not reconstructed.

The prepared RGBA then uses `native_cutout()` from `tool/export_dungeon_art.py`:
trim to all nonzero prepared-alpha pixels, uniformly downsample in premultiplied
alpha to a maximum 752px content dimension, then add 8px of zero-alpha padding
on all sides. Maximum output size is 768px. Native alpha would be preserved if
a future explicitly supplied source contained it. No source dimensions are
assumed. Pillow and numpy remain authoring tools, not game dependencies.

`export-manifest.json` records expected sources even while images are pending,
and records complete provenance, SHA-256 hashes, dimensions, alpha counts,
decoded allocation, exporter/helper hashes and dependency versions as assets
arrive. All assets permit translation and uniform scaling only. Default pivots
are center-bottom presentation anchors. Any station focus proposals are based
on inspection of the generated artwork, expressed in both source and export
normalized coordinates, and do not define game behavior or touch targets.

`alpha-validation.png` shows exported pixels and
aspect-preserving samples within 180px and 280px phone width bounds on light and
dark backings. Those bounds are review sizes, not a performance or runtime
placement claim. The rightmost samples use the renderer's initial 390px-phone
envelopes, including the smaller side-wall assemblies. Seven exports occupy
approximately 9.164 MiB when decoded as RGBA8, before engine allocation overhead.
Exact dimensions, alpha counts, hashes and allocation are in the manifest.

The station wheel/book coordinates and portal opening/post contacts are visual
attachment proposals in the manifest. The portal has a sloping threshold in
its painted perspective; do not distort the sprite to make those feet level.
The assets are assembled background/architecture groups, not interchangeable
wall sockets or collision definitions. Runtime layout review remains necessary,
and visual/file checks do not establish owner acceptance or Android performance.

Export verification on 2026-09-07: all seven outputs have opaque interiors and
an entirely zero-alpha eight-pixel border. All three proposed control centers
fall on opaque pixels; the proposed clear doorway polygon is entirely
transparent. A retained-master rerun reproduced all seven PNGs, the contact
sheet and manifest byte for byte, and retained masters matched their supplied
generation-origin hashes. Light/dark inspection at export and phone sizes
confirmed removal of the conspicuous white islands beneath the conservatory
bench and in its lamp scrollwork, while preserving the cloche highlights and
lamp light. Fine painterly edges and baked glass reflections remain part of
the artwork and still require review against the actual assembled background.
