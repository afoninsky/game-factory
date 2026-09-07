# Generation prompts

Built-in image generation used these two local references:

- `art/explorations/2026-09-05/concept-a-v2.png` — selected top-down gameplay
  language.
- `art/production/training-annex/menu-master.png` — accepted conservatory
  materials and mood.

## Shared prompt

```text
Use case: stylized-concept
Asset type: production-intent 2D mobile game environment layout example for Arcane Frontier
Input images: Image 1 is the selected top-down gameplay style reference; Image 2 is the accepted Victorian conservatory material, mood, and rendering reference. Use their clean illustrated painted language, cream stone, dark green ironwork, restrained brass/copper and magical teal-violet accents. Do not copy either reference layout.
Primary request: create a finished, player-ready, orthographic top-down dungeon location that visibly could be assembled from a reusable tile-and-overlay system.
Structural grammar: start with a coherent connected architectural envelope made from modular cream-stone wall runs, properly mitered inner and outer corners, framed openings with jambs plus lintel/arch plus threshold plus visible wall depth, and deliberate damaged-wall end caps. Every wall segment must physically meet another wall, a framed doorway, or a convincing collapsed terminal. No isolated wall fragments. No doorways that look like holes. The reachable floor must be one continuous readable surface with an obvious connected circulation route and no checkerboard or visible tile grid.
Layer grammar: above the structural base, add coherent mid-size environmental systems crossing multiple module seams; then sparse small storytelling decals, shadows, atmospheric effects, and lighting. Furniture and interactables must be built into or visibly serviced by the room: mounted, plumbed, wired, shelved, rooted, or supported. Preserve clear floor around the route without creating an empty undecorated square.
Camera and readability: near-orthographic 3/4 top-down game camera, complete room footprint visible, vertical mobile-friendly composition, readable at phone size. Include one small teal-cloaked field researcher for scale and 3–4 obvious interactable silhouettes. Playable floor bright; deep shadows only in inaccessible recesses. Strong shape hierarchy and clean occlusion.
Style/medium: polished hand-painted 2D game environment, clean non-pixel art, production concept with believable modular construction, not a loose cinematic painting and not an isometric diorama.
Constraints: architecture first, atmosphere second; coherent wall continuity; distinct macro-layout; naturalistic edge wear; no UI, labels, captions, arrows, selection markers, square outlines, visible cells, repeated prefab rows, random freestanding wall slabs, floating props, watermark, logos, or text.
```

## 01 — Buried conservatory

```text
Location: THE BURIED CONSERVATORY.
Macro topology: an elongated central glasshouse nave with two asymmetric attached nursery bays and a shallow circular propagation apse, linked by two framed doorways; one bay is partially collapsed but remains structurally legible. The circulation forms a gentle branching Y, not a rectangular empty arena.
Environmental system: continuous wrought-iron glazing ribs rise from the masonry walls; raised stone planting beds follow and soften the wall lines; one massive root network enters through the collapsed end cap and travels across a bed, arch, and floor crack as a single connected layer. Broken glass, condensation, hanging planters, moss, soil spill, and prismatic magical light provide the fine layer.
Integrated workstations: a propagation bench tied into irrigation pipes and planting beds; a specimen lens mounted on a masonry plinth; a valve cabinet attached to the wall; a seed archive niche.
Mood: eerie botanical wonder with warm lantern pools, pale daylight through damaged glazing, sage and teal-green vegetation, touches of violet magic.
```

## 02 — Flooded archive vault

```text
Location: THE FLOODED ARCHIVE VAULT.
Macro topology: two offset vaulted reading chambers connected by a narrow dry bridge and a curved perimeter gallery, creating a loop around a shallow flooded records basin; framed doors connect the chambers, and broken sections terminate in collapsed masonry. It must not share the conservatory's Y layout.
Environmental system: built-in timber-and-brass shelving follows the wall curvature and forms reading alcoves; floodwater occupies a coherent low basin with a stone lip and drainage channels; damp tide marks and reed growth sweep through several bays as continuous bands, with scattered pages only as a fine detail layer. Shelves are architectural lining, not freestanding barricades.
Integrated workstations: a wall-supported catalogue desk with mounted reading lens; a dry map table tied to a floor rail; a brass pump and gauge fixed to the basin edge; a locked folio cabinet recessed into the wall.
Mood: luminous watery mystery, cream stone reflected in desaturated turquoise water, warm desk lamps, dark timber accents and a restrained violet lens glow.
```

## 03 — Breached service hall

```text
Location: THE BREACHED SERVICE HALL.
Macro topology: a long vaulted maintenance spine bends around a central sunken service trench, with a transverse machinery court and one compact side repair bay; two bridges and framed bulkhead arches make a clear circuit. A blasted exterior breach has buttresses and rubble end caps. It must not share the other locations' branching or twin-chamber plans.
Environmental system: continuous copper and ceramic pipe chases are mounted along walls, turn corners with elbows, cross the hall on overhead supports, and feed substantial machinery foundations; soot bands, heat-cracked ceramic panels, repair seams and cable trays create broad layered patterns. Pipes must never float or end arbitrarily.
Integrated workstations: a boiler-control assembly anchored to a footing and pipe network; a wheel valve on the trench manifold; a maintenance bench recessed into the side bay; a ceramic guardian charging cradle built into a wall niche.
Mood: warm industrial occult atmosphere, cream masonry, dark green iron ribs, copper and brass glow, controlled amber furnace light with cool teal magical coolant.
```
