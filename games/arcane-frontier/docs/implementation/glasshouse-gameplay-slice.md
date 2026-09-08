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
`ConservatoryPainter` exposes optional gameplay materials and foreground rows;
its default authoring/other-location rendering stays intact. Generic opaque
roof material obscures unknown space without sampling hidden terrain. Known
architecture, visible actors and objects, temporary effects and Flutter overlays
retain separate depth. Actor/prop visibility uses the authoritative projection.

Runtime art is in `assets/images/glasshouse_*.png` and `mera.png`; masters and
extraction provenance are in `art/production/glasshouse-slice/`. Existing
researcher motion sheets and stone materials are reused.

`glasshouse_capture_states_test.dart` reaches saved states solely through
recorded reducer commands. `tool/capture_glasshouse_slice.mjs` loads those saves
through production Continue in an isolated browser profile, captures 390×844,
and verifies a committed step, free camera input and a committed freezing cast.
It contains no alternate game or application fixture route. Retained receipts
and captures live in `docs/evidence/glasshouse-gameplay-slice/`.
