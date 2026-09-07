# Connected, layered interiors after the rejected dungeon study

Research and image review: 2026-09-07. Scope: architectural joins, biome layers
and believable placement of existing instruments. This report proposes art and
renderer changes, not new rules or lore. The owner rejected the dungeon study;
the earlier accepted assembly technique does not imply acceptance of these rooms.

## Evidence from the current images

Reviewed `docs/evidence/dungeon-study/buried-conservatory-phone.png`,
`flooded-archive-phone.png`, `breached-service-hall-phone.png` and
`assets/images/training_menu.webp`.

The dungeon captures share a pale rectangular shell, broad empty floor and six
isolated instrument silhouettes. Small diagonal corner caps appear detached
from adjoining wall runs; rear openings have little construction detail to
distinguish a doorway from missing wall. Enlarging one arch, shelf or boiler
does not change the surrounding room sufficiently. The main-menu reference
instead connects columns, glazed roof ribs, planting, lanterns and research
objects into overlapping architectural bays. These are visual observations,
not claims derived from the external sources below.

## Eight concrete recommendations

### 1. P0 — Give every wall junction a shared connection contract

**Source fact:** Roblox's modular-environment guide demonstrates how centered
pivots cause alignment problems when an asset's orientation and thickness
change. Its kit uses consistent connection pivots and dimensions. Epic's
architectural guide explicitly includes corners, doorway walls, archways,
end caps and trim, with common building metrics. [Roblox modular assembly](https://create.roblox.com/docs/tutorials/use-case-tutorials/modeling/assemble-modular-environments),
[Epic architectural modules](https://dev.epicgames.com/documentation/fortnite/architectural-modeling-guidelines-in-unreal-editor-for-fortnite)

**Adaptation:** derive the wall face, top cap, inside return and outside return
from the same boundary and thickness. Add explicit L-corner, T-junction and
exposed-end treatments. Every visible end must terminate in another wall, a
pier, a doorway jamb or an authored broken end. Keep decorative corner piers
attached to these connections. Growth and trim can soften a correct junction;
they must not be its only connection. These are internal assembly dimensions,
not a requirement to display a square floor grid.

For the existing Canvas renderer, a unioned wall footprint can remove internal
overlaps before deriving visible contours. Flutter provides boolean path
combination; choosing the boundary representation and join policy remains an
implementation decision. [Flutter Path.combine](https://api.flutter.dev/flutter/dart-ui/Path/combine.html)

### 2. P0 — Assemble complete doors and distinguish them from breaches

**Source fact:** Epic distinguishes walls with doors from walls with doorways.
Its blockout tutorial places a door-frame assembly into a wall gap and adjusts
the adjacent walls to fit. Historic England describes Deptford's Victorian
pumping-house entrances as panelled double doors within architectural surrounds,
with steps and an overlight. [Epic door placement](https://dev.epicgames.com/documentation/unreal-engine/designer-01-project-setup-and-level-blockout-in-unreal-engine),
[Deptford engine and boiler houses](https://historicengland.org.uk/listing/the-list/list-entry/1213334)

**Adaptation:** a doorway needs two jambs, a supported lintel or arch, a threshold,
wall-depth returns and a readable continuation beyond it. Add a surviving door
leaf, hinges or an open grille where appropriate. A breach instead needs an
irregular broken edge, exposed wall thickness and debris connected to that
edge. Keep the opening clear. Export supports and overhead trim separately when
their draw order differs; a full arch illustration must not cover its own
interaction clearance.

### 3. P1 — Layer structure, use and decay independently

**Source fact:** Epic's Talisman environment reuses component meshes and adds
bolts, surface detail and damage through separate decals, including details
that follow corners or splines. This is evidence for separable structural and
surface detail, not a prescription to port its 3D rendering stack.
[Epic Talisman construction](https://dev.epicgames.com/documentation/fortnite/talisman-environment-template-in-unreal-editor-for-fortnite)

**Adaptation:** compose each room in this order: continuous floor and structural
footprint; wall faces and connections; fixtures associated with that room's
purpose; wear/growth/wet edges; existing interactables; limited overhead
fragments; interaction cues. Anchor a dirt band to a wall foot, roots to a
breach or planter, and spill marks to a damaged container or pipe. Vary the
length, interruption and distribution of those systems rather than scattering
the same few props. Dense perimeter bands and selected interior clusters should
frame quieter usable space. Keep textures in shared world coordinates.

### 4. P1 — Conservatory: connect planting, glazing and heating

**Source fact:** Kew documents the Temperate House's ironwork and glazing,
planting beds, old path foundations and original underfloor heating. It also
describes boilers/radiators, roof vents and urns that concealed heating-system
chimneys. These are functional connections between structure, ornament and
plant care. [Kew: Temperate House details](https://www.kew.org/read-and-watch/secrets-kew-temperate-house)

**Adaptation:** use a continuous planted border entering through one broken
wall, an L-shaped root/soil bank that overlaps a sound corner, and surviving
glazed ribs supported by masonry feet. Let a heating channel or pipe follow a
bed before reaching the existing valve. Place the specimen beside a preparation
area and planting, with glass fragments beneath damaged glazing. The room
should retain its identity when the large freestanding arch is hidden.
Root invasion, damage and magical research remain setting adaptations.

### 5. P1 — Archive: build storage and reading bays around water damage

**Source fact:** Historic England describes the John Rylands reading hall as an
aisle flanked by repeated arcades, galleries and smaller reading spaces. The
Cisternerne operator documents underground seepage and mineral deposits formed
as water passes through its concrete ceiling. The latter is a reservoir
reference, not a historical archive.
[Rylands spatial description](https://historicengland.org.uk/images-books/photos/item/AA42/01449),
[Cisternerne decay and seepage](https://frederiksbergmuseerne.dk/en/cisternerne/om-cisternerne/)

**Adaptation:** align shelf banks with structural bays and fit a reading or
cataloguing recess between them. Connect the lectern to that recess through
furniture scale, nearby storage and shared floor wear. Replace the uniformly
clean pool surround with damaged floor returns, damp wall-foot bands and one
irregular water extension into a collapsed bay. Add limited loose pages,
fallen shelving and mineral streaks where water enters. Keep a broad dry
gallery or spine readable; the archive identity should persist with water off.

### 6. P1 — Service hall: show a connected service system

**Source fact:** The Crossness operator records an engine house, boiler house,
fitting shop, valve house and reservoir; boilers supplied steam to engines
that drove pumping equipment. Its small-engine collection includes equipment
for pumping and driving machinery, leak/tide instruments and belt-driven
lathes. [Crossness history](https://crossness.org.uk/wp-content/uploads/2022/06/Crossness-History.pdf),
[Crossness valve house](https://crossness.org.uk/portfolio/valve-house-and-small-engines/)

**Adaptation:** join the existing ceramic boilers to a wall pipe run using
elbows, flanges and visible mounts. Terminate pipes at machinery, a wall entry
or a deliberately broken end. Place the valve on that run and give the nearby
instrument a service bench or mounting rail. Add a floor grate/trench aligned
with the equipment, removable plate fragments and localized staining. A
breached service wall should reveal interrupted services and attached rubble.
Ceramic cladding and magical power are fictional adaptations; the source
establishes organization by function.

### 7. P1 — Treat each instrument as part of a workstation composition

**Source fact:** The Royal Institution preserves Faraday's basement laboratory;
its current arrangement draws on an 1850s painting and includes apparatus he
used. Its magneto-optical experiment combined an electromagnet, glass and a
directed light path, rather than presenting unrelated isolated objects.
[Faraday's laboratory](https://www.rigb.org/explore-science/explore/collection/michael-faradays-magnetic-laboratory),
[Connected experimental apparatus](https://www.rigb.org/explore-science/explore/collection/michael-faradays-magneto-optical-apparatus)

**Adaptation:** give a station a structural anchor, support surface or mount,
one existing interactable, a visible connection to nearby equipment/storage,
and one restrained evidence-of-use layer. Recombine these as small authored
groups with explicit attachment points. A single shadow beneath an isolated
device is insufficient. Examples:

| Existing object | Visible relationship to its surroundings |
| --- | --- |
| Valve | Flange on a heating, water or service pipe; adjacent maintenance clearance |
| Specimen | Preparation/storage area beside planting or archive work; appropriate support height |
| Lectern | Reading bay with nearby shelving and a work surface at compatible scale |
| Instrument | Mounting rail or inspection station, with a cable/pipe/optical alignment ending at something |
| Lantern | Bracket, hook or service surface that lights the station |
| Sentinel | Clear floor beside a doorway or station; retain its complete silhouette |

The current sprites include floor-standing bases. Keep these on the floor
beside a bench unless a separately authored tabletop version exists. Do not
place an entire pedestal or full-height lectern on a table to suggest use.
These associations change presentation only, not object behavior.

### 8. P1 — Preserve mobile hierarchy and prove the corrected relationships

**Source fact:** Epic's lighting example separates key, fill and accent lighting
and cautions that excessive fill removes depth. Android recommends touch
targets of at least 48 × 48dp. Microsoft recommends redundant presentation of
important cues. [Epic lighting hierarchy](https://dev.epicgames.com/documentation/fortnite/lighting-starter-island-template-in-unreal-editor-for-fortnite),
[Android target guidance](https://developer.android.com/guide/topics/ui/accessibility/apps),
[Xbox accessibility guideline 103](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/103)

**Adaptation:** keep diffuse floor light sufficient for inspection, allow darker
recesses and use restrained warm fixture/cool aperture accents. Make decorative
layers quieter than interactable silhouettes and retain the existing distinct
markers. Validate the actual 360–390px view, not just exported art: inspect all
corner types, both portal edges, door thresholds, exposed ends, fixture mounts
and the direction of every visible connector. Compare each biome with its
largest hero prop hidden to see whether secondary layers carry its identity.
Show two layouts with different structural and workstation arrangements.
Layer count, passing placement tests and this report cannot establish owner
acceptance or Android performance.

## Prioritized reusable kit

| Priority | Module group | Required attachment information |
| --- | --- | --- |
| P0 | Inner/outer corner return, corner pier, T-junction and end cap | Shared wall thickness, ground anchor, compatible endpoints and face/cap roles |
| P0 | Portal jamb pair, lintel/arch, threshold and surviving door/grille | Opening width/depth, support feet, overhead layer and clear passage bounds |
| P0 | Broken wall end with separate rubble overlay | Intact wall connection on one side; irregular exposed end on the other |
| P1 | Conservatory root/planting bank, glazed rib and heating channel | Wall/bed anchors, rib support feet, root entry and pipe endpoints |
| P1 | Archive shelf bank/reading recess and wet-edge overlay | Wall baseline, usable work area, wet boundary and damaged return |
| P1 | Service pipe run/elbow/flange, mounting rail and floor grate | Matching pipe endpoints, wall mounts and machinery connection |
| P1 | Preparation bench, reading support and service station surroundings | Floor footprint, support height and explicit device attachment points |
| P2 | Glass, paper, sediment, mineral streak and localized wear overlays | Parent surface/fixture association and permitted overlap region |

These are module responsibilities, not necessarily one raster image per row
or per variant. Reuse existing materials and geometry for plain structural
surfaces; spend new artwork on distinctive silhouettes, fixtures and layered
transitions. Retain native transparency, declared perspective, source/export
provenance and permitted transforms from the existing asset pipeline.
