# Glasshouse gameplay presentation seam

`CampaignScreen` selects `GlasshouseScreen` only for a loaded, usable Glasshouse
campaign. Refuge, Service Court, recovery/Begin confirmation and historical
training retain their existing paths. The bounded owner contract is located by
[the design pointer](../design/glasshouse-gameplay-slice.md).

`GlasshouseScreen` owns transient camera/input, inspection and staged-command
presentation. Paid actions still call `CampaignSession.command`, `preview` and
`commit`; forecasts use the existing reducer on a copy. Camera coordinates,
selection and cosmetic interpolation never enter campaign saves.

`GlasshouseGame` renders existing `CampaignPack` layers in authored world cells.
The camera defaults to 48 logical pixels per cell, follows the player, supports
manual pan and anchored 0.75–1.75× zoom, and recenters without resetting zoom.
`GlasshouseEnvironment` now composes unioned floor/wall paths, world-coordinate
materials, connected raised wall faces and doorways, cached contact shadows,
and a combined inward-feathered knowledge mask. Explicit even-odd contour filling
preserves wall holes in the browser. Known-support filtering happens before
architecture and foliage are raised into the scene. The shared
`ConservatoryPainter` remains unchanged for other locations and authoring views.
Actors, props, targeting, camera and ordinary Flutter overlays retain their
existing production paths.

The Glasshouse material provenance is in `art/production/continuous-glasshouse/`;
existing ivy/fern cutouts are reused without pixel edits. `?glasshouse-stage=base`
and `?glasshouse-stage=architecture` isolate two layers of the same production
scene, lock gameplay input and hide overlays. The default stage is the complete
production UI. These switches create no campaign state or alternative game.
`tool/capture_continuous_glasshouse.mjs` loads one existing reducer-reached save
through Continue and retains A/B/C at 390×844 with equal campaign state and camera.
The current captures and compatibility evidence are in
`docs/evidence/continuous-glasshouse/`. The owner disposition and its scope are
located by [continuous Glasshouse acceptance](../design/continuous-glasshouse-acceptance.md).

`glasshouse_capture_states_test.dart` reaches saved states solely through
recorded reducer commands. `tool/capture_glasshouse_slice.mjs` loads those saves
through production Continue in an isolated browser profile, captures 390×844,
and verifies a committed step, free camera input and a committed freezing cast.
It contains no alternate game or application fixture route. Retained receipts
and captures live in `docs/evidence/glasshouse-gameplay-slice/`.
