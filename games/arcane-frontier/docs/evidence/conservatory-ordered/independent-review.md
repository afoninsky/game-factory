# Independent Conservatory / ordered-cycle review

Status: **PASS for the bounded independent source, rules, lifecycle and web
review of 0.1.4+5**. No confirmed gap remains in the assessed surfaces. Physical
Android qualification and private publication are separate parent-owned receipts.

The review compares the approved C — Conservatory Instrument / ordered-cycle
delta with `a312b1f` in `codex/arcane-frontier-seeded-expedition`. The reviewer
did not author or modify production source. Implementation continued during
this review. The independently exercised preview is bound below to immutable
commit `b1d87e4cd83c1d684913e1ab571dacbc450c8eb6` and exact file hashes.
The first browser suite used `8cc7420`; the only later production change was
standard visual density, independently rechecked on the final build.

## Authority and method

Authority, in order: explicit owner selection; canonical Obsidian
`Work/GamesFactory/Games/arcane-frontier/mobile-interface-concepts.md`
(selected body `afb00896fad5738e30adcece50cee598e23e54a5bce3628d5a010e9ab94c0718`);
its selected C images and six-scenario packet under
`docs/evidence/mobile-interface-study/`; repository engineering rules.
Historical proposal wording does not undo the subsequent owner selection.

The bounded axes were fixed before candidate inspection: ordered rules and
serialization; save ownership and lifecycle; travel/input/camera;
perception/presentation; all affected C menus and accessibility; capability,
fallback and placeholder paths. Findings distinguish inspected source, executed
probes, and their actual platform scope. A passing smoke test is not a rules test.
This audit makes no claim of exhaustive correctness or player enjoyment.

Known at assignment, excluded from novel findings: the Matter cabinet still
needed draft/Apply; causal HUD and stage callback integration were in progress;
test fixtures/layout settling required correction. Parent owns Kubernetes
tests, analysis, build, physical Pixel evidence and private delivery. No local
Flutter compilation, production edit, Play action or remote Git operation was
performed by the reviewer.

## Findings and readback

| ID | Obligation / observed omission | Disposition |
| --- | --- | --- |
| GAP-order-01 | Persisted enemy order had no consumer in inspect, semantics or menus, despite the explicit inspectable-order promise. | Corrected in source: `responseOrderDescription` lists the visible subset in persisted order and feeds tile inspection/semantics; hidden identities remain private. Rules/perception assertions passed. |
| GAP-status-01 | Critical save error used two-line ellipsis, and history omitted the error, so tapping did not expose it fully. | Corrected and independently exercised with an actual failed write. `save-failure.png` visibly contains the complete error and retry instruction. |
| GAP-reveal-01 | `spottedCell` survived later actions/setup, allowing a stale reveal button after a creature disappeared or a room reset. | Corrected in source: revision/new selection/cancel/inspection clear it; the distinguishing navigation assertion passed. |
| GAP-fallback-01 | Menu conversion dropped the existing failed-background asset fallback. | Corrected and independently exercised: aborted menu-image request retains readable C controls; Test still loads the real game. |
| GAP-status-02 | Hazardous-route confirmation did not qualify for the critical path and could truncate the risk/second-tap instruction at large text. | Corrected in source: every explicit field notice uses the untruncated critical path; bounded 2× widget checks passed. Independent failure injection visibly verified the shared untruncated status path. |
| GAP-policy-01 | Six deterministic scenarios existed, but the accepted comparison across three enemy types and four policies had no measured result. | All 12 prescribed production-resolver cases executed and matched decode/reload after each cycle; exact metrics are retained in `conservatory-ordered/policy-results.json`. Sentinel Force-terrain honestly remains unfinished at the 12-cycle horizon. |

These were source-derived omissions, not falsely labelled reproduced browser
defects. A separate UI review measured 40px Linux controls caused by adaptive
density. Explicit standard density fixes that confirmed P2 issue; the independent
final browser measured 21 control rectangles at 48px or larger. No further
ordered-resolver defect was confirmed in the bounded census.

## Claim-to-evidence ledger

All source paths below are relative to `games/arcane-frontier/`. Test names refer
to concrete assertions inspected in source and executed in the final 145-test
Kubernetes run. Browser and native observations are named separately; no test is
presented as an owner playtest or manual device journey.

| Obligation | Authority / required observable | Implementation | Distinguishing evidence / present status |
| --- | --- | --- | --- |
| OBL-rules-01 | Ordered training is explicitly versioned; eight archived studies stay simultaneous. | `lib/game/laboratory.dart` dispatch by `rulesVersion`; `training.dart`; `session.dart` load validation. | Executed `ordered_cycle_test.dart` serialized-rules and legacy simultaneous-lethal assertions; `training_session_test.dart` old-study validation. |
| OBL-save-01 | Keep all old training and study bytes; new slot has independent ownership. | Native `training-save-v2` / `training-v2.json`; web `trainingV2Bridge`, `.training.v2`, `.training.v2.writer`; old adapters retained. | Independent Node bridge 4/4; browser fresh v2, old-byte preservation, corrupt replacement and unsupported-lease inverse. Native-channel isolation test passed; physical receipt is separate. |
| OBL-save-02 | Persist a stable exact enemy order and reject incompatible/corrupt saves without conversion. | Ordered JSON v3, `ordered-v1`, `enemyOrder`; decoder checks exact surviving membership and duplicate/hero exclusions. | Executed order round-trip, reversed map insertion, exact membership rejection and unsupported-rules byte preservation assertions. |
| OBL-save-03 | One complete cycle is durable before animation; interrupted or ambiguous acknowledgement must not duplicate it. | `LabSession.commit/_persist`, readback reconciliation and busy/recovery lock; cosmetic beats omitted from serialization. | Executed exactly-one-final-write, late/lost acknowledgement, ambiguous readback, suspend/release/cold tests. Independent real-browser write-failure/lost-ack and fresh-page restore passed. |
| OBL-rules-02 | Player impact and immediate deaths precede surviving enemy responses. | `lib/game/ordered_cycle.dart`: harm removes dead actors; player phase precedes ordered loop. | Executed six-scenario cases 1/2: moving construct impact precedes movement; lethal adjacent kill preserves the hero. Original HP retained. |
| OBL-rules-03 | Each survivor gets at most one fixed published response in stable order; opening paths cannot create a new action. | Persisted order loop, acted set; published targets/directions from before-state, current-board legality. | Executed gate/crate case 4 and contention case 5; first move depends on persisted order, not map insertion. |
| OBL-rules-04 | Charge/sweep cannot extend or retarget after the player moves; invalid original action is consumed. | Promised old charge path and sweep intersected with current blockers; no replacement intent until final next-cycle selection. | Executed dodged-charge, earlier-blocking-actor, sentinel sweep and wall-reveal assertions against fixed published paths. |
| OBL-rules-05 | Successful Force alone interrupts; displaced special enemy gets recovery; blocked paid Force still responds. | Ordered Force displacement set and recovery override; blocked targets excluded. | Executed case 3 boar water HP/recovery sequence and blocked-charge damage/focus, plus physical corner assertions. |
| OBL-rules-06 | Windup gives a full decision before impact; recovery is a real opening. | Existing inhabitant phases used by ordered response and next-cycle `advanceInhabitants`. | Executed ordered boar/sentinel windup and recovery assertions. Parent UI reached a real prism trio; this is not claimed as a manual full-combat playtest. |
| OBL-rules-07 | One environment pulse after responses regardless of count; defeat skips later enemies but still completes the due pulse. | Single hazard section after loop; break on hero defeat and acted subset controls phase advancement. | Executed one-versus-three enemy pulse comparison, defeat-skips-later-enemy assertion and Cold/Heat water case. |
| OBL-rules-08 | Only start-of-round fire spreads; direct ignition ages once; newborn spread waits until next cycle. | Ordered fire-start snapshot, age and spread pass. | Executed direct ignition age 3→2, newborn age3 and delayed-danger assertions. |
| OBL-input-01 | Prop manipulation is magic-only; no physical Push through touch, alternate input or resolver. | Ordered invalid-action guard; FieldController has no targeted physical interaction path; contextual Take/Return unchanged. | Executed ordered physical-push rejection and UI magic-only prop checks; input-alias census found no new physical-push route. |
| OBL-input-02 | Spell selection and valid target cast once; invalid target stays free with no auto-approach/snapping. | `FieldController.selectSpell/selectCell`: exact footprint membership; invalid return; generation guard. | Executed diagonal cast-once, off-axis free inspection/selection and UI selected-spell cancellation assertions. |
| OBL-travel-01 | Normal route uses 160ms linear tiles without additional 120ms gap; reduced motion remains cancellable at 120ms. | `presentation_timing.dart`, FieldController `_walk`; LabGame linear interpolation. | Executed timer/pause, reduced cancellation, per-step save and no-cold-route assertions; source uses linear interpolation. No physical timing benchmark is claimed. |
| OBL-travel-02 | New perception, damage, unsafe/blocked route or immediate danger stops unstarted travel; calm known motion does not. | `_walk` before/after identity sets, hazards/HP/legality, `_threatens`; no destination queue persists. | Executed hidden-wall actor, new hostile, known-calm motion, hazard and in-flight cancellation inverse cases. |
| OBL-perception-01 | Five-cell corner-safe obstacle perception is identical for actors, telegraphs, inspection, semantics and stop logic; camera cannot reveal hidden actors. | `playerCanPerceive/perceivedCreatures` consumed by LabGame, `describeCell`, and travel. | Executed five-cell/corner and hidden-inspection/stop inverse cases. Renderer, semantics and controller all consume the same perception function. |
| OBL-perception-02 | Offscreen newly seen hostile gets a named warning and deliberate reveal; no persistent stale reveal. | `spottedCell` + notice and revision/selection clearing; HUD reveal calls `game.revealCell`. | Executed stale-reveal/reset assertion; source named notice and deliberate camera reveal are wired. No claim that every new-threat orientation was manually exercised. |
| OBL-camera-01 | Pan/zoom are free, zoom .75–1.75, focal anchor and map-edge clamps; HUD stays fixed. | LabGame `panBy/zoomAt`, BoardLayout; board-only GestureDetector. | Executed anchor/hit-cell/clamp and widget HUD/save invariants; independent real multitouch exercised both release orders and remaining-finger drag without changing saved bytes. |
| OBL-camera-02 | Pan selects manual view, travel follows hero, spell preserves view; contextual recenter keeps zoom and labeled zoom alternatives exist. | Manual center, journey revision follow; character field-guide controls. | Executed movement/spell/recenter assertions; real researcher sheet exposes free labeled zoom controls, measured at 48px on final Linux build. |
| OBL-input-03 | Any second finger cancels pending tap until all lift; camera/long-press/menu cannot charge an action. | Pointer ownership flags; cancellation on scale/long press; `_modalDepth`; no gameplay on release after gesture. | Widget pinch/remaining-finger test passed; independent actual CDP release-order and stationary-second-finger inverse preserves exact saved bytes. |
| OBL-lifecycle-01 | Busy, menu, background and relaunch finish only an already committed cycle; no route or held-input replay. | Session serialized write/lifecycle queue, controller generation cancel, UI lifecycle stop and input-neutral gate. | Executed atomic lifecycle/in-flight navigation/input-neutral tests; independent cold page and idle test preserves the complete save. Native lifecycle receipt is separate. |
| OBL-ui-01 | Selected C visual identity spans menu, devices, journal, researcher, preferences, reset, outcome and recovery; existing world art retained. | `atlas_theme.dart`, MainMenu and LabScreen panels, existing bundled image assets. | Reviewer inspected actual C hub/menu/guide/researcher/preferences/recovery against selected C reference. Parent UI captures additionally show lectern/prism/events and real trio; final density views rechecked. |
| OBL-ui-02 | Portrait exposes real current/max HP/focus and water/fire/carry conditions; no fake XP/effects; three named spell/form/cost controls remain primary. | `_characterBadge`, condition derivation, `_spellButton`; 3 fixed spell entries. | Executed conditions/prepared-spells assertions. Real hub/researcher captures show current/max resources and three real spell forms/costs, with no XP or invented condition. |
| OBL-ui-03 | Causal two-line ordinary event strip omits routine steps/tutorial; critical errors/warnings remain fully readable; full history is available. | `_fieldKit` event filtering, critical scrolling; `_history`. | Executed 2× widget checks; source filters movement/tutorial events. Independent failed-write capture shows full error and retry instruction; real history/guide are reachable. |
| OBL-ui-04 | Registry devices use free drafts, explicit Apply/Cancel and clear refill/reset consequences; archive observations retained. | Device dialogs enumerate GameContent; Matter local proposed material; session setup revisions and old observation IDs. | Executed draft/cancel/apply/setup assertions and registry coverage; parent UI reached real lectern/prism drafts. Existing observation IDs remain unchanged in source/save tests. |
| OBL-ui-05 | Remove player route/direction/landing arrows and facing text; preserve meaningful enemy telegraphs and spell geometry. | LabGame draws spell-footprint corners and perceived enemy intentions; old player route/arrow drawing and facing labels are absent. | Renderer/UI source census plus actual hub/aim/prism-trio captures. Sprite facing remains an art orientation, not a player instruction or paid action. |
| OBL-a11y-01 | Body16/secondary14, targets≥48, text scaling, safe/hinge pane; labels do not rely only on color. | C theme, AtlasIconButton, button constraints, DisplayFeatureSubScreen and `_playPane`, glyph+name labels. | 145-test run includes bounded scaled/hinge/Linux checks. Independent final browser measured 21 menu/HUD/researcher controls across phone/narrow/landscape: minimum48×48; screenshots inspected. |
| OBL-fallback-01 | Loading/artwork retry, corrupt-save recovery and unsupported Web Locks practice remain explicit; failure cannot silently erase data. | Menu image fallback; LabGame asset error/Retry; session recovery; bridge fail-closed acquire. | Independent real-browser corrupt/cancel/replace, missing-Locks practice, menu-image fallback and failed-ground-image Retry all passed with saved bytes preserved. |
| OBL-capability-01 | No new SDK, dependency, permission, backend, ads, monetization or account scope. | Diff changes version to0.1.4+5 and adds only an app-private save channel/key; dependency and manifest scope unchanged. | Baseline diff shows only a new app-private save channel/key and version0.1.4+5; no dependency/permission/backend capability expansion. Final artifact/host qualification belongs to parent delivery receipt. |
| OBL-placeholder-01 | Main menu Test active, Play/Settings clearly inactive; all new controls reflect actual available content/state. | MainMenu onTest and null unavailable actions; registry-derived devices; real condition/filter data. | Real browser checks at four sizes verify Test enabled and Play/Settings disabled; actual guide/researcher controls and parent real prism trio use registered content. |
| OBL-acceptance-01 | Three-enemy/four-policy values and at least two course solutions justify the unchanged combat values. | Rules-agent experiment uses production resolver and existing definitions. | All 12 production-resolver policy metrics retained. Executed `training_test.dart:698` dry return ends HP6/focus12; frozen-water return HP6/focus10. These are deterministic tests, not owner/native manual journeys. |

## Evidence and remaining work

Reviewer-owned executed probe: `node --test test/save_bridge_test.cjs`, four
tests passed. Exact output is retained at
`.gf/evidence/arcane-frontier/conservatory-ordered-review/independent-save-bridge.log`.

Retained current verification log
`.gf/runs/gf-20260906T202357Z-677296-6890.log` was independently read: 37 files
formatted with zero changes, clean analysis, **145 tests passed**. This includes
the concrete rules, lifecycle, camera, input and UI assertions listed above.
Earlier failures were corrected before this run. Empty earlier `/tmp` redirect
logs were not a test run and are not cited as success.

The independent browser harness completed nine grouped checks with zero page
errors; every HTTP request stayed on the preview origin. It used Chromium and
Playwright against the production Flutter/Flame web build. Retained results:
`.gf/evidence/arcane-frontier/conservatory-ordered-review/independent-browser-results.json`.
Checks directly establish:

- Four menu sizes expose Test enabled and Play/Settings disabled without creating
  a save; opening Test creates ordered schema 3 in the new slot and preserves
  exact old training/study bytes.
- Actual CDP multitouch tests both finger-release orders with remaining-finger
  movement, plus a stationary second-finger cancellation; saved state stays
  byte-identical. Free guide/researcher/preferences actions also preserve it.
- A thrown write leaves the exact prior save; a write followed by a lost
  acknowledgement advances one cycle. Fresh page launch restores the complete
  save and idle time does not advance it.
- Malformed v2 bytes survive opening and canceled replacement; confirmed
  replacement affects only v2. Missing Web Locks permits only explicitly chosen
  unsaved practice and does not overwrite any slot.
- Blocking the decorative menu image leaves a usable solid C fallback and a
  working Test action.

The reviewer visually inspected the reached C hub, narrow/landscape menus,
field guide, researcher, preferences, save error, corrupt recovery, unsupported
Locks and decorative asset fallback captures. No layout/fidelity blocker was
found in those screens. The narrow main menu scrolls; this is not a claim that
all content fits simultaneously in a 320×568 viewport.

Exact binding in `source-artifact-manifest.json`: 27 changed game source/test/
platform files match the exercised commit, with per-file SHA-256 values and no
drift. Source archive:
`0ba558196bf38f15a5bc8a151cb814cd29422d4de9817771ebaf31ac2f304d12`.
Independently hashed web archive:
`ff1690303450d27bd31373430da6fc0a8ab99132feb6b9c500b025ea1ae2cc84`.
Independently fetched served `main.dart.js`:
`4d2f4f39f4857f1a3f18679be395baea0ce839bfb88614f18daf45a789b7a5b3`.

One earlier parallel browser context reached artwork recovery. Its cause is
unknown. Later isolated runs loaded the full artwork with no page errors; the
reviewer independently injected one failed ground-image request and used Retry
to restore playable controls with exact saved bytes unchanged. No specific
environmental cause or source repair is claimed for the original failure.
`artwork-retry-results.json` and failure/retried screenshots retain that inverse.

The complete 12-policy result file was independently read. It records HP loss,
focus spent, cycles and outcome for Briar hound, Flint boar and Glass sentinel
under repeated Heat, retreat/Heat, Force/terrain and Cold/route. These are bounded
agent simulations using original stats; they are not optimal play or enjoyment
evidence. The two successful course returns are executed production-rules tests
in `training_test.dart`, not owner/native manual journeys.

Unexamined scope: new expedition design, monetization, Play publication, external
services, long-term balance/enjoyment, hardware gamepad qualification, exhaustive
TalkBack behavior, every terrain/enemy/spell combination. Private catalogue
publication and preservation of previous links are parent-owned final receipts.

Final density/source recheck: `density-results.json` measures 21 rendered
controls on Linux x86_64 with minimum width48 and minimum height48 (floating-point
rounding within0.00001px). The final source delta from the first complete browser
suite is only `ThemeData.visualDensity = VisualDensity.standard`; no save/rules/
input/camera code changed. The original suite was retained rather than relabelled
as a rerun. `final-source-artifact-manifest.json` records 27 exact current-source
file hashes with zero drift. Final source archive:
`03f1c9da12d0200f4e8eb9b0f798dbf452a12bf8a7972d0e066282ac2980d025`.
Final independently hashed web archive:
`9357346487956e2bbe83a3b1dbd96f5d99f2d28591204e807ae7b5775ed8e1ed`.
Final independently fetched served `main.dart.js`:
`cd228e0894224fcb7680fc950e853b5e64591ad2a2828f98fb039281a5592169`.

## Six-facet disposition

| Facet | Scoped assessment |
| --- | --- |
| Spec | PASS: ordered semantics, version boundary, selected C controls, policy comparison and both course-test solutions are evidenced above. |
| Lifecycle | PASS: complete-cycle durability, independent ownership, save-fault reconciliation, cancellation and cold restore are tested; browser inverses passed. |
| Accessibility | PASS within measured scope: semantic names, scaled/hinge tests and corrected48px real Linux targets. Exhaustive TalkBack/hardware qualification is not claimed. |
| Placeholders | PASS: inactive entries are explicit, active controls and catalogues operate real registered content, resource/condition displays use real state. |
| Capabilities | PASS: no new SDK, permission, account, network service or monetization scope; separate app-private local save only. |
| Fallbacks | PASS: corrupt/ambiguous storage remains preserved and explicit; missing Locks offers unsaved practice; menu and world-asset recovery are exercised. |

Physical Android qualification, exact final APK identity, catalogue publication
and previous-version link preservation remain parent-owned delivery receipts.
This source/browser assessment does not claim those actions have been completed.
