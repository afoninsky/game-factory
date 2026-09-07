> **SUPERSEDED EXPERIMENT — not part of the accepted location kit.**
> Retained for provenance. Use [the artwork index](../../README.md) and the cell framework handoff instead.

# Seamless environment asset kit

Candidate assets for the isolated Flutter art study; not an accepted production
baseline. The canonical proposal is located through
[environment-assets.md](../../../docs/design/environment-assets.md).

`prompts.json` retains the brighter source-image prompts. Imagegen returned RGB
sprite sheets with baked checkerboards; `matte-edit-prompts.json` records the
subsequent chroma-background edits. `export-manifest.json` binds each retained
master, the deterministic exporter and all 18 exported images by SHA-256, with
dimensions, alpha checks, pivots, allowed transforms and repeat-edge diagnostics.
The runtime consumes individual files from `assets/images/seamless_study/`.

Re-export with the existing offline authoring tools:

```bash
uv run --with pillow --with numpy python games/arcane-frontier/tool/export_seamless_art.py
```

The exporter uses retained masters in this directory. `alpha-validation.png`
shows sprites on pale and dark backgrounds; `terrain-repeat-validation.png`
shows corrected materials repeated in both directions. Metrics establish image
properties, not aesthetic acceptance. The assembled Flutter captures and runtime
checks belong under `docs/evidence/seamless-study/`.
