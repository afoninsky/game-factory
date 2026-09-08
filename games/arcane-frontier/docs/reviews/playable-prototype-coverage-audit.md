# Playable prototype coverage audit

Snapshot: `862d786` (`main` after the location-framework handoff)

Known issue at audit start: the Buried Glasshouse uses the accepted close,
continuous RPG presentation, while Field Refuge and Breached Service Court use
the legacy whole-location tile map. This audit covers presentation and action
reachability only. It does not reconsider balance, authored rules, quests,
progression, audio, or release scope.

| Obligation | Authority | Implementation and observable evidence at snapshot | Concrete test | Status |
| --- | --- | --- | --- | --- |
| `OBL-SITE-VIEW` Every campaign site is explored at RPG scale with follow, pan, zoom, visibility, and inspection | `docs/design/playable-prototype.md` | `CampaignScreen` delegates only `glasshouse` to `GlasshouseScreen`; Refuge and Service Court use `CampaignPainter` fitted to the whole map | `campaign_ui_test.dart` asserts only the Glasshouse scene | Gap |
| `OBL-BIOME` Each site selects an explicit, distinct production biome without changing geometry | `docs/design/location-framework.md`, `docs/design/playable-prototype.md` | Production biome registry contains only `buried-glasshouse`; the location adapter is hard-coded to that biome and plan | `renderer_test.dart` proves explicit selection but only one production biome | Gap |
| `OBL-TRAVEL` Begin/continue, depart to either field site, reach the exit, and return are reachable from the visible UI | campaign rules and prototype contract | Reducer implements `depart` and `return`; legacy controls expose both departures and route/return; close renderer exposes only field return | UI test covers begin, persistence, and Glasshouse departure only | Partial |
| `OBL-ACTIONS` Move, inspect, speak/contact, interact, preview/cast three prepared spells, channel, and wait use the authoritative preview/commit boundary | campaign rules | Reducer and both UI paths exist; close renderer is Glasshouse-specific and its inspection special-cases only the spring valve | Model tests cover reducer; no cross-site close-view UI coverage | Partial |
| `OBL-COMBAT` Visible hostiles publish intentions; player and actors take damage; victory/escape remain possible | campaign rules | Reducer, intent cues, HP/ward rendering, spell forecast and return command exist; the Service Court cannot show them in the accepted renderer | `campaign_model_test.dart`, `glasshouse_capture_states_test.dart` | Partial |
| `OBL-REFUGE` Refuge visibly supports preparation, departures, archive/settlement/development, and defeat recovery | campaign rules | Reducer and legacy control cards exist; no in-world Refuge view or close-view action surface | Model and legacy UI tests | Partial |
| `OBL-PERSIST` Begin/continue and every committed transition use the campaign session/save; defeat recovery returns to Refuge without advancing off-site clocks | campaign save contract | `CampaignSession` is shared by both UI paths; reducer implements recovery | `campaign_session_test.dart`, `campaign_model_test.dart`, `campaign_ui_test.dart` | Covered |
| `OBL-LOOP` A player can launch, prepare, travel, interact/fight, return or recover, then continue the same campaign in one presentation | prototype contract | Rules support the loop, but the UI switches between incompatible renderers and Service Court lacks the accepted play surface | No end-to-end three-site close-view test | Gap |

Baseline verification: `./tool/gf test arcane-frontier` passed 328 tests before
production changes. The repair must close the gaps above without altering the
campaign reducer, save schema, generated topology, or Glasshouse biome.

## Closure evidence

The implementation replaces the split campaign presentation with one
`CampaignLocationScreen` and `CampaignLocationGame` for all three sites. Refuge
and Service Court have explicit registered biomes and deterministic visual
plans; the established Glasshouse biome remains unchanged. Authoritative site
geometry, collision, objects, actors, reducer, preview/commit boundary and save
schema remain the source of gameplay truth.

The UI regression suite now traverses Refuge to Glasshouse and Refuge to Service
Court, waits for each real production scene to load, and checks that both field
sites expose the same close scene and action controls. Existing reducer and
session tests continue to cover combat, intentions, return, recovery and saved
continuation. `./tool/gf test arcane-frontier` passed all 329 tests after the
repair (run `gf-20260908T140912Z-1167177-30202`). All obligations above are
therefore closed for this bounded browser prototype; qualitative owner feedback
on play and object placement remains deliberately open.
