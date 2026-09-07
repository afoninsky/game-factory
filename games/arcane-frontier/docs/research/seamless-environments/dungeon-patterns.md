# Bright dungeon and buried-ruin assembly patterns

Research date: 2026-09-07. The owner accepted the previous assembly approach and requested biome tests emphasizing dungeons, concealed places, and partly demolished spaces. This report extends that accepted approach with architectural assets; it proposes no game rules or new lore. Source-supported facts and proposed adaptations are separated below.

## Recommended first implementation

Use **open architectural cutaways**: continuous floors inside a convincing wall footprint; tall rear walls and supporting piers; low, broken, or omitted near walls; separate arch and roof fragments; and localized lighting. Preserve the accepted bright, readable material treatment. The underground impression should come from enclosure, wall thickness, supports, water marks, apertures, and structural damage.

This recommendation is an engineering/art adaptation of the masking, sorting, modular construction, and lighting patterns below. No source establishes a universally correct cutaway height or camera angle. The exact silhouette, value balance, and occlusion policy need to be judged in the existing 360–390 px mobile preview.

## Three grounded test spaces

| Proposed space | Grounded reference | Architectural translation and layout variants — proposed, not historical claims |
| --- | --- | --- |
| **Buried conservatory** | Kew documents the Temperate House's metal framework, glazing, paved floors, roof ventilation, and original underfloor heating uncovered during restoration. [Kew restoration](https://www.kew.org/about-us/press-media/temperate-house-reopening), [Kew structural and service details](https://www.kew.org/read-and-watch/secrets-kew-temperate-house) | Retaining walls and a partly exposed iron/glass skeleton should establish a former interior immediately. Use broken glazing bays, masonry footings, root entry at a breach, and a visible heating channel. Compare an elongated central nave with a side alcove against an L-shaped wing around a collapsed planting bed. Change which structural bay is open to daylight and where roots interrupt the enclosure. Keep surviving roof ribs mainly toward the rear/perimeter so they describe a roof without hiding the usable floor. The buried/collapsed condition is a fictional adaptation of the structural reference. |
| **Flooded archive / service vault** | Cisternerne's operator describes three underground reservoir chambers, granite walls, a concrete floor and ceiling, brick supports, seepage, a drain, and mineral deposits produced as water passes through the concrete. [Frederiksberg Museums: Cisternerne](https://frederiksbergmuseerne.dk/en/cisternerne/om-cisternerne/) | Use thick masonry piers, partial vault springings, wall niches, damp bands and shallow teal water to create enclosure. Place existing research objects on dry plinths or in dry recesses. Compare a dry spine between two flooded bays with an offset perimeter gallery around one larger flooded chamber. Move the breach/maintenance opening and change the pier rhythm by omitting a damaged bay. Archive fixtures come from the existing game's research setting; the reference is a reservoir, not evidence of a historical flooded archive. |
| **Breached ceramic/brass service hall** | Historic England records Crossness's round-headed openings, grouped structural bays, cast-iron architectural interior and large beam engines. Claymills retains engine floors, support columns, cast-iron stairs, removable floor plates and a gantry crane. [Crossness listing](https://historicengland.org.uk/listing/the-list/list-entry/1064241), [Claymills listing](https://historicengland.org.uk/listing/the-list/list-entry/1038427) | Build a service aisle bounded by machinery foundations, pipe runs and one breached masonry wall; reuse the game's ivory ceramic and brass identity on those functional forms. Compare a long engine aisle with a side service trench against a dogleg hall with a small annex and a broken end wall. Vary which bay has collapsed and which floor plates are absent. Maintain readable edges on recesses and broken floors. Ceramic/brass cladding is a setting adaptation; the heritage sources establish structural organization, not that material specification. |

## Production patterns and their limits

### Mask architecture separately from actors and cues

Unity's sprite masks hide overlapping portions of configured sprites. Its documentation separates visibility masks from lighting masks. This supports treating a wall/roof reveal as a presentation operation with a defined affected layer, rather than erasing the whole scene. [Unity: masking sprites](https://docs.unity3d.com/6000.0/Documentation/Manual/sprite/mask/mask-landing.html)

**Adaptation:** begin with a permanent open-front cutaway, which can be evaluated in static layout comparisons. Where a rear arch or column still covers an interactable, reserve a clear placement region or clip only that architectural foreground layer. If later gameplay needs a moving reveal, derive it from actual overlap and keep the wall footprint visible; hiding a wall must not imply that its collision disappeared. Never put interaction cues into the layer being masked.

### Ground anchors determine depth; a complete room image cannot interleave

Godot's Y sorting draws higher-Y items in front of lower-Y items. Unity's isometric renderer distinguishes batching a tilemap as one sorting item from individually sorting elements so an actor can appear between them. The latter has additional overhead. [Godot CanvasItem](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html#class-canvasitem-property-y-sort-enabled), [Unity isometric sorting modes](https://docs.unity3d.com/es/2018.4/Manual/Tilemap-Isometric-RenderModes.html)

**Adaptation:** split an arch into its supports and lintel/overhead piece, and separate a wall run into floor footprint, face and cap when their visibility differs. Preserve explicit ground anchors. Long walls that span several object depths need segmentation or an explicit foreground/back-wall role; sorting a whole room by one image centre will produce wrong occlusion. Keep floors cached as a continuous surface and sort only architecture that must interleave with objects.

### Standardize structural connections while varying room composition

Epic recommends consistent feature dimensions and modular construction to build varied spaces from a limited kit; it also distinguishes modular hallways from larger pieces useful for irregular spaces. Its Talisman production example reuses components and applies separate detail decals. [Epic modular blockout guidance](https://dev.epicgames.com/documentation/en-us/unreal-engine/designer-01-project-setup-and-level-blockout-in-unreal-engine), [Epic Talisman environment](https://dev.epicgames.com/documentation/fortnite/talisman-environment-template-in-unreal-editor-for-fortnite)

**Adaptation:** use structural bays and end connections internally, while continuous floor textures, broken corners, irregular rubble and roots prevent a visible tile board. Change room topology, doorway placement, bay count and collapse position before changing small decorations. A reflection or shuffled props alone does not demonstrate another interior arrangement. Keep distinctive collapsed assemblies sparse; rotate a room recipe only when matching directional artwork exists.

### Separate ambient readability, local illumination and shadow shape

Godot documents separate ambient modulation, local/directional lights, and polygonal shadow casters. Its shadow filtering examples make the quality/performance trade-off explicit. [Godot 2D lighting](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)

**Adaptation:** retain a readable ambient floor, add restrained warm light at lanterns and cool daylight at breaches, and use soft structural shadows for depth. Restrict dark values to recesses, wall contact, and inaccessible voids. Bright floors alone are insufficient when a pale interactable loses its silhouette: maintain the existing outline/marker system over both lit and shaded backgrounds. Essential cues must survive grayscale and must not depend on hue alone. [Microsoft XAG 102](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102), [XAG 103](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/103)

## Architectural asset contract for the Canvas renderer

The following is a proposed minimal contract, not a request for a new engine or dependency:

- **Shared surfaces:** reuse the accepted continuous floors and water. Add quiet wall-face and cap material samples if existing limestone cannot distinguish the planes. Avoid baking regularly spaced dark grout into the main walkable surface.
- **Reusable structure:** intact and breached wall ends; inner/outer corner caps; one complete and one broken pier; a doorway/arch split into supports and overhead; a broken glazed rib; a wall niche/service opening; a short pipe segment and junction; a rubble/root transition. Long plain wall faces can use textured polygons instead of a unique raster for every length.
- **Connection data:** each module records its baseline, endpoint sockets, supported facing, canonical width/height and compatible neighbours. Matching ends share cap thickness, wall height, material scale and light direction. Record collision/footprint separately from visible elevation and cutaway bounds.
- **Layer data:** identify ground, rear structure, depth-sorted support, foreground cap and overhead/revealable parts. Also record the usable opening polygon and an exclusion region for interactable placement.
- **Raster discipline:** true RGBA backgrounds, consistent orthographic camera/light, declared pivots, source/export hashes, and permitted transforms. Do not mirror perspective-shaded architecture or a broken arch just to obtain the opposite facing. Validate enclosed openings as carefully as exterior alpha; glass remains separate from the wall mask.
- **Breakup assets:** detached debris, edge damage, damp staining and roots should overlap structural joins organically. Keep these separate from the structural connection contract so damage can vary without creating gaps at every module boundary.

Flutter already exposes path clipping and boolean path combination, so polygonal wall fills and a reveal cutout can be implemented with the current Canvas approach. `saveLayer` can apply opacity to an overlapping group correctly, but Flutter documents its render-target and memory cost. Prefer permanent cutaways and precomputed paths for this first study; introduce grouped dynamic fades only if the mobile proof needs them. [Canvas.clipPath](https://api.flutter.dev/flutter/dart-ui/Canvas/clipPath.html), [Path.combine](https://api.flutter.dev/flutter/dart-ui/Path/combine.html), [Canvas.saveLayer](https://api.flutter.dev/flutter/dart-ui/Canvas/saveLayer.html)

## Proof required for the biome comparison

For each space, show two substantially different structural layouts from the same kit at normal mobile size. Retain an ordinary view, a view with foreground/overhead layers shown, and a grayscale view. Inspect doorway joins, inside corners, breached wall ends, water contacts, and an interactable positioned beside/behind a support. Check the smallest viewport and actual target rectangles; Android's 48 × 48 dp recommendation applies to touch targets, not sprite source resolution. [Android accessibility](https://developer.android.com/guide/topics/ui/accessibility/apps)

The acceptance question is whether each scene reads immediately as a distinct enclosed, buried, or damaged place while remaining easy to inspect. Do not substitute stronger darkness, more props, or a larger asset count for that evidence. Runtime frame time, Android behaviour and owner acceptance remain separate evidence; none is established by this report.
