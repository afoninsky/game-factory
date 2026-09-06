# Independent Conservatory / ordered-cycle review

Status: **in progress; source review only, runtime acceptance pending**.

The review compares the approved C — Conservatory Instrument / ordered-cycle
delta with `a312b1f` in `codex/arcane-frontier-seeded-expedition`. The reviewer
did not author or modify production source. Implementation continued during
this review; final commit, artifact bindings and exact file hashes are pending.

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
probes, and pending runtime evidence. A passing smoke test is not a rules test.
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
| GAP-order-01 | Persisted enemy order had no consumer in inspect, semantics or menus, despite the explicit inspectable-order promise. | Source correction read back: `responseOrderDescription` lists the visible subset in persisted order, used by `describeCell`; hidden identities remain private. Runtime pending. |
| GAP-status-01 | Critical save error used two-line ellipsis, and history omitted the error, so tapping did not expose it fully. | Source correction read back: critical text scrolls without ellipsis and history includes the current error. Runtime pending. |
| GAP-reveal-01 | `spottedCell` survived later actions/setup, allowing a stale reveal button after a creature disappeared or a room reset. | Source correction read back: revision/new selection/cancel/inspection clear it; distinguishing navigation assertion added. Runtime pending. |
| GAP-fallback-01 | Menu conversion dropped the existing failed-background asset fallback. | Source correction read back: image failure uses a solid instrument background. Runtime pending. |
| GAP-status-02 | Hazardous-route confirmation did not qualify for the critical path and could truncate the risk/second-tap instruction at large text. | Source correction read back: every explicit field notice uses the untruncated critical path. 2× viewport proof pending. |
| GAP-policy-01 | Six deterministic scenarios existed, but the accepted comparison across three enemy types and four policies had no measured result. | `test/game/ordered_policy_test.dart` now runs the 12 prescribed cases using production stats/resolver and compares the full trace with decode/reload after every cycle. Executed values pending. |

These were source-derived omissions, not falsely labelled reproduced browser
defects. No further ordered-resolver defect was confirmed in the bounded census.

## Claim-to-evidence ledger

All source paths below are relative to `games/arcane-frontier/`. Test names refer
to concrete assertions inspected in source; execution is not implied until the
final evidence section binds a successful run.

| Obligation | Authority / required observable | Implementation | Distinguishing evidence / present status |
| --- | --- | --- | --- |
| OBL-rules-01 | Ordered training is explicitly versioned; eight archived studies stay simultaneous. | `lib/game/laboratory.dart` dispatch by `rulesVersion`; `training.dart`; `session.dart` load validation. | `test/game/ordered_cycle_test.dart` serialized rules and legacy simultaneous lethal exchange; `training_session_test.dart` old-study validation. Source covered; runner pending. |
| OBL-save-01 | Keep all old training and study bytes; new slot has independent ownership. | Native `training-save-v2` / `training-v2.json`; web `trainingV2Bridge`, `.training.v2`, `.training.v2.writer`; old adapters retained. | Independently executed `test/save_bridge_test.cjs`: 4/4 pass, including distinct leases, old bytes and corrupt new bytes. Native-channel test inspected; native runtime pending. |
| OBL-save-02 | Persist a stable exact enemy order and reject incompatible/corrupt saves without conversion. | Ordered JSON v3, `ordered-v1`, `enemyOrder`; decoder checks exact surviving membership and duplicate/hero exclusions. | `ordered_cycle_test.dart` reversed map insertion and order round-trip; `training_session_test.dart` unsupported rules preserve bytes. Source covered. |
| OBL-save-03 | One complete cycle is durable before animation; interrupted or ambiguous acknowledgement must not duplicate it. | `LabSession.commit/_persist`, readback reconciliation and busy/recovery lock; cosmetic beats omitted from serialization. | `training_session_test.dart`: exactly one final write before beats, late/lost acknowledgement, ambiguous readback, suspend/release/cold recovery. Source covered; runtime pending. |
| OBL-rules-02 | Player impact and immediate deaths precede surviving enemy responses. | `lib/game/ordered_cycle.dart`: harm removes dead actors; player phase precedes ordered loop. | Six-scenario cases 1/2 assert moving construct HP/cell and lethal adjacent kill with hero survival; original HP preserved. Source covered. |
| OBL-rules-03 | Each survivor gets at most one fixed published response in stable order; opening paths cannot create a new action. | Persisted order loop, acted set; published targets/directions from before-state, current-board legality. | Case 4 gate/crate paths; case 5 first-move contention independent of map insertion. Source covered. |
| OBL-rules-04 | Charge/sweep cannot extend or retarget after the player moves; invalid original action is consumed. | Promised old charge path and sweep intersected with current blockers; no replacement intent until final next-cycle selection. | Tests for dodged charge, earlier blocking actor, sentinel sweep and wall reveal. Source covered. |
| OBL-rules-05 | Successful Force alone interrupts; displaced special enemy gets recovery; blocked paid Force still responds. | Ordered Force displacement set and recovery override; blocked targets excluded. | Case 3: boar water HP/phase sequence and blocked charge damage/focus; physical corner assertions retained. Source covered. |
| OBL-rules-06 | Windup gives a full decision before impact; recovery is a real opening. | Existing inhabitant phases used by ordered response and next-cycle `advanceInhabitants`. | Ordered boar/sentinel phase assertions; actual rendered combat sequence pending. |
| OBL-rules-07 | One environment pulse after responses regardless of count; defeat skips later enemies but still completes the due pulse. | Single hazard section after loop; break on hero defeat and acted subset controls phase advancement. | One-versus-three enemy test; hero-defeat later-enemy test; six-scenario Cold/Heat water case. Source covered. |
| OBL-rules-08 | Only start-of-round fire spreads; direct ignition ages once; newborn spread waits until next cycle. | Ordered fire-start snapshot, age and spread pass. | Ordered tests assert direct age 3→2, newborn age 3 and one pulse. Source covered. |
| OBL-input-01 | Prop manipulation is magic-only; no physical Push through touch, alternate input or resolver. | Ordered invalid-action guard; FieldController has no targeted physical interaction path; contextual Take/Return unchanged. | Ordered physical-push rejection and UI magic-only prop checks; source census of input aliases. Runtime pending. |
| OBL-input-02 | Spell selection and valid target cast once; invalid target stays free with no auto-approach/snapping. | `FieldController.selectSpell/selectCell`: exact footprint membership; invalid return; generation guard. | Navigation direct diagonal spell/cast-once and off-axis free inspection/selection assertions; UI selection toggle test. Runtime pending. |
| OBL-travel-01 | Normal route uses 160ms linear tiles without additional 120ms gap; reduced motion remains cancellable at 120ms. | `presentation_timing.dart`, FieldController `_walk`; LabGame linear interpolation. | Navigation timer/pause assertions, reduced cancellation, per-step save and no cold route. Actual movement timing pending. |
| OBL-travel-02 | New perception, damage, unsafe/blocked route or immediate danger stops unstarted travel; calm known motion does not. | `_walk` before/after identity sets, hazards/HP/legality, `_threatens`; no destination queue persists. | Navigation hidden-wall actor, new hostile, calm-known movement, hazard and cancellation tests. Runtime pending. |
| OBL-perception-01 | Five-cell corner-safe obstacle perception is identical for actors, telegraphs, inspection, semantics and stop logic; camera cannot reveal hidden actors. | `playerCanPerceive/perceivedCreatures` consumed by LabGame, `describeCell`, and travel. | Rules five-cell/corner test and navigation hidden actor inspection/stop inverse. Browser pan/inspect pending. |
| OBL-perception-02 | Offscreen newly seen hostile gets a named warning and deliberate reveal; no persistent stale reveal. | `spottedCell` + notice and revision/selection clearing; HUD reveal calls `game.revealCell`. | New stale-reveal/reset assertion inspected. Rendered warning/reveal pending. |
| OBL-camera-01 | Pan/zoom are free, zoom .75–1.75, focal anchor and map-edge clamps; HUD stays fixed. | LabGame `panBy/zoomAt`, BoardLayout; board-only GestureDetector. | `camera_test.dart` anchor/hit-cell/clamp tests; `training_ui_test.dart` pinch + remaining finger + unchanged revision/focus/HUD. Runtime multi-release-order proof pending. |
| OBL-camera-02 | Pan selects manual view, travel follows hero, spell preserves view; contextual recenter keeps zoom and labeled zoom alternatives exist. | Manual center, journey revision follow; character field-guide controls. | Camera movement/spell/recenter assertions; source menu labels. Browser reachability pending. |
| OBL-input-03 | Any second finger cancels pending tap until all lift; camera/long-press/menu cannot charge an action. | Pointer ownership flags; cancellation on scale/long press; `_modalDepth`; no gameplay on release after gesture. | Widget pinch/remaining-finger test; additional actual release-order browser/Pixel proof pending. |
| OBL-lifecycle-01 | Busy, menu, background and relaunch finish only an already committed cycle; no route or held-input replay. | Session serialized write/lifecycle queue, controller generation cancel, UI lifecycle stop and input-neutral gate. | Session atomic lifecycle and navigation in-flight cancel tests; actual background and cold launch pending. |
| OBL-ui-01 | Selected C visual identity spans menu, devices, journal, researcher, preferences, reset, outcome and recovery; existing world art retained. | `atlas_theme.dart`, MainMenu and LabScreen panels, existing bundled image assets. | Source conversion inspected; selected C reference comparison and representative reached screens pending. |
| OBL-ui-02 | Portrait exposes real current/max HP/focus and water/fire/carry conditions; no fake XP/effects; three named spell/form/cost controls remain primary. | `_characterBadge`, condition derivation, `_spellButton`; 3 fixed spell entries. | UI condition and prepared-spell assertions; visual proof pending. |
| OBL-ui-03 | Causal two-line ordinary event strip omits routine steps/tutorial; critical errors/warnings remain fully readable; full history is available. | `_fieldKit` event filtering, critical scrolling; `_history`. | GAP-status-01/02 corrected in source. Browser causal sequence / 2× text pending. |
| OBL-ui-04 | Registry devices use free drafts, explicit Apply/Cancel and clear refill/reset consequences; archive observations retained. | Device dialogs enumerate GameContent; Matter local proposed material; session setup revisions and old observation IDs. | UI draft/cancel/apply tests in progress; source registry coverage inspected. Runtime pending. |
| OBL-a11y-01 | Body16/secondary14, targets≥48, text scaling, safe/hinge pane; labels do not rely only on color. | C theme, AtlasIconButton, button constraints, DisplayFeatureSubScreen and `_playPane`, glyph+name labels. | Source sizes/semantics inspected; UI bounded responsive tests and screenshots pending. Native TalkBack not claimed. |
| OBL-fallback-01 | Loading/artwork retry, corrupt-save recovery and unsupported Web Locks practice remain explicit; failure cannot silently erase data. | Menu image fallback; LabGame asset error/Retry; session recovery; bridge fail-closed acquire. | Independent bridge unsupported-lock test passes; error/recovery widgets inspected. Browser failure injection pending. |
| OBL-capability-01 | No new SDK, dependency, permission, backend, ads, monetization or account scope. | Diff changes version to0.1.4+5 and adds only an app-private save channel/key; dependency and manifest scope unchanged. | Direct baseline diff inspected. New APK artifact/manifest binding pending parent. |
| OBL-placeholder-01 | Main menu Test active, Play/Settings clearly inactive; all new controls reflect actual available content/state. | MainMenu onTest and null unavailable actions; registry-derived devices; real condition/filter data. | UI semantics source inspected; reached-menu browser proof pending. |
| OBL-acceptance-01 | Three-enemy/four-policy values and at least two course solutions justify the unchanged combat values. | Rules-agent experiment uses production resolver and existing definitions. | GAP-policy-01 pending measured report; course journeys pending parent runtime evidence. |

## Evidence and remaining work

Reviewer-owned executed probe: `node --test test/save_bridge_test.cjs`, four
tests passed. Exact output is retained at
`.gf/evidence/arcane-frontier/conservatory-ordered-review/independent-save-bridge.log`.

Parent reported the first Kubernetes run as 121 pass / 9 failures; those failures
are being corrected. Empty earlier `/tmp` redirect logs were not a test run and
are not cited as success. Final verification must use retained `.gf/runs/` logs.

Unexamined scope: new expedition design, monetization, Play publication, external
services, long-term balance/enjoyment, hardware gamepad qualification, exhaustive
TalkBack behavior, every terrain/enemy/spell combination. Private catalogue
publication and preservation of previous links are parent-owned final receipts.

Final artifact identities, exact SHA-256 manifest, successful current-source
Kubernetes run, independent browser findings, and parent Pixel evidence will be
added before a scoped release assessment is issued.
