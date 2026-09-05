# Visual exploration artifacts

Open `index.html` for the static gallery. The canonical research and design assessment is located through [the visual-direction pointer](../../../docs/design/visual-direction.md).

`manifest.json` records seven original PNGs, their exact prompts, generated source paths, reference-image hashes, dimensions and transparency checks. Generation used the built-in `image_gen.imagegen` tool. The three gallery captures are browser-rendered derivatives with separate provenance.

Validation: all generated PNG chunk checksums and compressed streams passed inspection. Chromium loaded every image and local link; the gallery has no horizontal overflow at 1450 px and 390 px. See `gallery-check.json`. These checks cover this artifact packet, not game behavior or device usability.

Both researcher images are opaque RGB files with a baked checkerboard. Neither is a transparent production sprite. The material plate is a presentation image, not a tested tile atlas. Production source, runtime dependencies and release state were not modified. Game tests and builds were not rerun for this isolated art exploration.
