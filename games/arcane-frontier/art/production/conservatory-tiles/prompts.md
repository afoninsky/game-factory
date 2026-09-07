# Buried Conservatory source-art prompts

Generated with the built-in `image_gen` tool on 2026-09-07. No CLI/API fallback.
These four sources are materials or single-cell sprites; none is a room image.
The production atlas is baked by `ConservatoryTileKit` from these images plus
socket-preserving trim, corner, threshold, pipe, root and trellis geometry.

## floor-material.png

Use case: stylized-concept. Asset type: one seamless square game floor MATERIAL TEXTURE, for a reusable top-down mobile game tile kit, NOT a room or location. Primary request: luminous aged ivory limestone and pale celadon Victorian conservatory floor, very subtle irregular octagonal stone insets, restrained fine antique brass botanical inlay, worn smooth mineral surfaces, occasional tiny hairline cracks. Strict orthographic directly overhead, flat albedo-like even light with hand-painted premium game material richness, no perspective, no cast shadows, no objects, no walls, no plants, no borders, no labels. Entire image is the material, seamlessly repeatable on all four edges. Large calm readable ivory areas, only sparse low-contrast celadon and golden details. Bright mobile-readable palette, sophisticated buried Victorian greenhouse with lost magical technology. Not pixel art, not greybox, not a complete location. 1024x1024 square.

## plant-rosette.png

Use case: stylized-concept. Asset type: ONE tiny reusable top-down botanical game sprite, genuine transparent background, not a room, not a large scenery cutout. Subject: a compact lush Victorian conservatory planting cluster viewed exactly overhead, a clear rosette silhouette of broad jade, emerald and fresh lime fern fronds with two small pale mint leaves and a tiny amber bioluminescent bud. Painted premium 2D mobile game asset with dimensional leaf shading and warm rim light, rich but calm colors. All stems meet one visible central root crown. Circular footprint centered inside a square canvas with generous transparent empty margins; no pot, no floor, no soil disc, no shadow outside the plant, no border, no text. Bold readable silhouette when scaled to 24px; avoid many microscopic leaves. Camera strict top-down orthographic, no perspective. This is a single-cell overlay sprite for a bright buried Victorian steampunk-and-magic conservatory. 1024x1024, transparent background.

## wall-material.png

Use case: stylized-concept. Asset type: one seamless square MATERIAL TEXTURE for cell-sized conservatory WALL/CORNER tiles, not a building, room, object or scene. Entire image is aged deep jade and petrol-green glazed Victorian architectural ceramic over mineral stone, fine mottled verdigris, hairline crazing, restrained worn warm brass flecks. No bricks, no outlined blocks, no frame, no panel grid, no motifs at the image border, no text. Rich hand-painted high quality game material, flat even orthographic illumination with no directional shadow. Dark enough to separate walls from luminous ivory floors but saturated emerald rather than grey or black. Seamlessly repeatable edges. Quiet broad texture so 16px tiles remain clear. 1024x1024.

## workstation.png

Use case: stylized-concept. Asset type: ONE reusable single-cell top-down game sprite, genuine transparent background. Subject: a compact wall-mounted Victorian conservatory irrigation and botanical research workstation, a small ivory enamel and aged brass instrument desk with one prominent luminous turquoise glass specimen reservoir, a brass pressure dial, copper tubing and a tiny amber valve wheel, all physically mounted together on one rounded rectangular dark jade metal housing. Exact overhead orthographic camera, clearly reads as one functional connected apparatus, premium painted 2D game asset, broad forms readable at24px. A single pipe inlet protrudes a little from the middle of the TOP edge of the housing, attached to tubing reaching the glass reservoir. Center on square canvas with generous transparent margin. No room, no floor, no wall behind it, no furniture collection, no loose objects, no text, no logo, no perspective, no shadow beyond its compact footprint. Bright polished copper and cyan glass stand out against green planting. Victorian steampunk plus subtle magic, not sci-fi electronics. 1024 square transparent.

The tool returned1254×1254 source images. Atlas cell content is64×64 with2px
extruded gutters; footprint is exactly one gameplay cell. The raster bake, not
the source-image dimensions, defines the deployable tile size.

## Workstation readability revision

Edit this single-cell game workstation sprite for legibility at 24 pixels. Preserve its Victorian brass and jade botanical research identity, one joined housing, one top-center pipe inlet, genuine transparent background and exact orthographic overhead view. DRASTICALLY SIMPLIFY: remove all tiny bottles, book, flowers, scattered tools, extra tubing and tiny markings. Keep only one LARGE simple luminous cyan circular glass cultivation vessel covering most of the housing, one SMALL amber valve wheel beside it, and one bold copper pipe physically joining inlet to vessel. Three major readable forms only. Broad clean painterly shading, chunky ivory and brass rim, simple dark jade base, no perspective sides, no complex engraving. Centered compact silhouette, empty transparent margin, all art inside one square footprint. This must look like a beautifully painted readable game sprite, not a photograph or full scene. No text.

The first edit returned an opaque checkerboard and was rejected. Background extraction prompt:

Use case: background-extraction. Edit this sprite only to remove the entire grey-and-white checkerboard background. Output a genuinely transparent PNG with an alpha channel, NOT a painted checkerboard. Preserve the brass/jade/cyan workstation sprite, silhouette, colors and framing exactly. All pixels outside the object must be transparent alpha zero. No backdrop, no shadow outside silhouette, no checkerboard, no other changes.

Final source: `assets/images/conservatory_tiles/workstation.png`, copied from built-in output `exec-d2aabdfb-bc70-4d8a-a49b-9fe788a6ab72.png`. Actual RGBA alpha range 0–255 verified. The four committed PNGs in `assets/images/conservatory_tiles/` are the complete rebuild inputs. Generated-image filenames identify provenance only; no file outside the project is required. Deterministic cell baking applies the quieter floor wash, stone trim, endpoint geometry and plant variants; no generated location image participates.
