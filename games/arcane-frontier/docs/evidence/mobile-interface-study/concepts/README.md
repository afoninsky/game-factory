# Mobile interface direction evidence

These are proposed static concepts, not an accepted baseline or a second game.
No production source, save state, runtime rules, assets, or menus were changed.

Open `index.html` for editable, locally rendered source; `comparison.png` is the
matched overview. Each `*-menu.png` and `*-play.png` is exactly 390 × 844 pixels.
The paired boards are `field-kit.png`, `living-grimoire.png`, and
`conservatory-instrument.png`. `family.png` shows A's lectern, character, and
journal. `field-kit-pause.png` extends the same family to pause/preferences.

## Investigation and recommendation

The current cover image communicates a ruined botanical laboratory, but the
gameplay HUD changes to unrelated rounded cream controls with tiny captions,
several competing corner buttons, and a repeated toolbar at the bottom. This
separates the interface from the illustrated world and spends too much visual
attention on utility controls. The existing actor, object, and plant artwork is
recognizable; replacing that identity is unnecessary.

**A — Field Kit is recommended.** The researcher carries a compact resource
plate and a fixed rail of three prepared spells. The field guide is the common
home of character details, observations, room navigation, pause/preferences,
and device sheets. Dark cloth/wood tones support the world; light paper supports
reading. Cream is reserved for the selected spell and open folio, giving it a
clear state meaning. Large row actions replace generic dashboard cards. The
main menu uses the same folio against the existing glasshouse illustration.

**B — Living Grimoire** makes the atlas itself the persistent shell: the world
occupies a page, events become marginal notes, and prepared spells form the
bottom page tabs. This most directly expresses the accepted book identity, but
it permanently spends map area on page structure. It requires more frequent
camera movement and risks making exploration feel like a board inside a book.

**C — Conservatory Instrument** uses the laboratory's glass and brass devices
as its grammar. The main entry is an instrument dial; spell medallions and a
portrait lens share that construction. It offers the strongest laboratory
metaphor. Its dark surfaces and symbolic forms require extra contrast and
labels, and the instrument metaphor is less natural outside the training hub.

The alternatives differ in hierarchy, composition, and navigation metaphor,
not only color. A's world remains continuous behind an equipment rail; B's
world is a bounded document; C's world sits behind an instrument console.

## Shared interaction and content boundary

- The matched fixture is illustrative: 4/6 health, 9/12 focus, standing in water,
  Force Line selected, a timber crate and Flint boar visible. Water's current
  consequence is −1 health per shared step. There is no invented Wet timer,
  experience level, currency, or other progression rule.
- All three show exactly three prepared spells with element, form, and cost,
  plus Inspect and Wait. No physical Push, compass, facing text, route arrows,
  cast vectors, or landing arrows appear. Force has a nondirectional pressure
  glyph. Contextual Use/Pickup is absent because this fixture has no applicable
  nearby device/specimen action.
- Main menus contain Play and Settings disabled and Test active. The static
  artwork has no baked-in button text. A prioritizes the currently usable Test
  entry; B preserves the middle bookmark; C makes Test the central instrument.
- The boar alert is short and explains interruption. Enemy danger would still
  use pose and restrained ground emphasis; removing redundant player direction
  controls does not imply hiding committed enemy threats.
- The character panel reserves a place for real conditions. Future timed
  effects can extend that region only when corresponding game rules exist.
- The journal's prose is sample presentation of current causal laws. Its exact
  words and displayed step numbers are not an executed observation/save trace.
- Pausing, inspecting, and opening folios remain free. The lectern and room
  recovery copy describes their actual exercise-abort/resource-reset effect.

## Visual and adaptive handoff

Keep existing Alegreya for world/folio headings and Source Sans 3 for controls
and factual text. Resource values are 16px, labels and spell cost/form are 14px,
body text is 16px. Main utility controls occupy at least 48px in the final
render. Device rows are 76px, prepared spell controls at least 88px tall. The
visible checkbox is a status indicator within its full selectable row, not a
standalone 25px target.

On light paper, Cold uses the existing darker teal, Heat copper, and Force
violet; on dark equipment surfaces their lighter counterparts retain contrast.
Selection uses a light material change and underline as well as color. Keep
text raster-independent in Flutter. Do not substitute these CSS constructs
for native semantics or import a web implementation into the game.

Recommended adaptation: retain a 48px minimum target and three stable spell
positions; make folios scroll with system text scale; shorten peripheral labels
before reducing critical type; use a side folio/rail on wide landscape; keep
overlays within one hinge pane and the map unobscured around the hero. These are
handoff recommendations, not rendered adaptation proof.

## Provenance and inspection

All visible world imagery comes from the game's existing
`assets/images/{training_menu.webp,researcher_south.png,training_charger.png,crates.png,ground.png,wall.png,water.png,roots.png,fern.png}`.
Those assets retain their original repository provenance. Existing bundled
Alegreya and Source Sans 3 fonts retain their OFL notices. Icons and layout are
editable original SVG/CSS. No Shattered Pixel Dungeon artwork, typography,
icons, text, or code appears in these mocks.

The same world layers are composed in all three variants. Floor contrast is
subdued with CSS to demonstrate hierarchy; no terrain redesign or replacement
asset is proposed or performed. The scene is not an authoritative map fixture.

`render.cjs` uses the existing local Playwright installation and Chromium to
render files directly. `render-manifest.json` records source hashes, browser,
fonts, exact target, image-load success, and browser errors. Actual final
renders were inspected for clipping, material coherence, label clarity, and
matched content. A pale Cold icon and dark pause-sheet fallback were found and
corrected before this handoff.

Individual phone captures use an integer 390 × 844 screenshot clip; the PNG
header dimensions are independently checked after capture and recorded beside
each file's SHA-256. This avoids a 390 × 845 export caused by outward rounding
of fractional locator bounds. No bitmap resizing or editing is used.

Static evidence does **not** prove pinch/pan, interruption timing, world
simulation, animation, saves, screen-reader navigation, Android behavior,
landscape, hinges, narrow phones, or enlarged text. These remain the next
implementation/prototype checks after the owner selects a direction. No
automated gameplay tests were run because no gameplay implementation changed.
