# P0.3 independent implementation review

**PASS — no actionable findings.** Independent read-only review of the worktree delta from `33952958c0e722eb0fcc33c3f07192c06456a9b5`. Exact reviewed file hashes and evidence references are in `review.json`. Production source and tests were not edited by this reviewer.

The approved scope is the mobile full-screen battlefield, tap pathfinding, action then tile, and eight directions for movement and Touch/Line. The canonical `mobile-exploration.md` correctly keeps quests, systemic enemies, props and generated expeditions as future design proposals. Controller ergonomics and diagonal hardware mappings are deferred. The change adds no dependency, permission, external service, monetization or publishing authority.

## Claim-to-evidence map

| Approved promise | Reviewed source and distinguishing tests | Runtime evidence reviewed |
| --- | --- | --- |
| World fills the viewport; compact HUD preserves mobile play area | `lab_screen.dart` full Stack, safe pane and camera region; `lab_game.dart` full-surface rendering and BoardLayout; 16 viewport/text matrix cases and two hinge cases in `main_test.dart` | Provided seven-size captures; independently inspected phone/fire/landscape captures and five diagnostic north Line layouts in `probe-result.json` |
| One default tile tap walks a shortest safe path; dangerous-only route requires two taps | `pathfinding.dart` BFS over the resolver's equal-cost graph; `field_controller.dart` safe-first fallback and confirmation keyed to target/state; navigation tests for detours, unreachable/occupied targets, two-tap danger plus preference | Provided physical touch journeys through briar/water, saved per-step movement and no autopickup |
| Eight directions, no corner cutting, stable cardinal rules | `laboratory.dart` appended enum values, shared `canStep`/`stepIsOpen`, every-segment stone spell corner, cardinal-only fire and unchanged Manhattan melee; navigation tests cover vacating flank, diagonal contest, independent moves, Force destination and post-Force flank; retained cardinal reference tests | Provided diagonal diagnostic actual touch movement, off-axis free input, diagonal Line and Cold Touch material change; cardinal Force blocked/working journeys |
| Select action then tile; free selection/inspection and explicit interaction | `field_controller.dart` mode-specific `selectCell`; screen action tray and physical gesture adapter; navigation and widget tests | Provided full touch cast/pickup/return/result/retry, inspection/journal, invalid off-axis input; independent north aiming probe |
| Every paid step commits once, and route cancellation never queues surprise motion | Generation cancellation in `field_controller.dart`; `LabSession.commit` remains serialized and durable; tests hold a write and interrupt, pause reduced motion, suspend, compare creature changes by value, stop on damage, cold restore | Provided modal interruption and true cold launch; independent physical drag stops a route after only its in-flight step; provided detached-CDP Pixel background/resume preserves step 19 and accepts a new Wait at step 20 |
| Recover storage problems and retain older saves | P0.3 web save/lock namespace; older slot import through validating Dart store; new native destination retains legacy source; save/session tests | Provided quota rollback, lost acknowledgement readback, uncertainty/retry, writer contention/reacquisition, validated old-slot import, corrupt-current preservation and explicit no-lock unsaved practice |
| Preserve fallback, input safety and local capability boundaries | Existing asset readiness gate, recoverable artwork overlay, modal depth guard, lifecycle suspension, release-owned platform adapters; no manifest/dependency capability delta | Provided existing artwork/fallback coverage and new storage faults; runtime requests confined to the preview origin; Pixel audio-ready and no browser errors |
| No claim of a complete sandbox or generative AI system | Canonical design note and README distinguish implemented fixed studies from future quest/environment/AI candidates | No generated-world or player enjoyment claim made |

## Independent compact-camera measurements

The probe uses a valid injected diagnostic chamber, not shipped/generated content. Complete semantic tile rectangles, rather than centers alone, were checked within the viewport. The five captures cover 800×360, 550×320, 320×568, 720×720 and 1024×768. Wait remains 48×48 in every case. A separate physical surface drag interrupted a multi-step journey; after the in-flight step, no subsequent step occurred. No page errors were recorded.

At 550×320 with north Line selected, the full target tile is `(259,79,32,32)` and the hero tile is `(259,175,32,32)`. Both exceed the conservative camera region by 3 pixels, but neither overlaps the actual visible HUD: the status pill begins around y=226 and the 1× brand ends around y=72. The screenshot confirms complete hero/target visibility. At 800×360, target y=99..131 and hero y=195..227 remain clear of the status/tray. This is not a measured 2× claim for the extra 550×320 diagnostic viewport.

## Evidence limits

- The 61 passing Kubernetes tests and clean analysis were inspected from the supplied logs, not redundantly rerun by this reviewer. Their scope is useful deterministic and UI protection; it does not establish fun or enemy difficulty.
- The independent browser probe covered 1× text. The provided widget suite covers 2× text on the required eight-size matrix and hinge avoidance. It does not prove every spell footprint under every possible cutout, hinge arrangement or text setting.
- Pixel performance/lifecycle evidence was produced by the parent and reviewed here, not independently recaptured. Its frame numbers measure foreground requestAnimationFrame spacing, not GPU raster timings. Native runtime and physical gamepad qualification remain outside this web revision.
- Final clean-source web/APK packaging, HTTPS catalogue readback and retained-version checks are parent-owned delivery steps and were not claimed complete by this implementation review.

The reviewed files were frozen in commit `0a74615789d8686f749154094a24f0f3a3a8ed02`. The independent probe used the preceding managed preview; the only subsequent product change is study hint copy, with reviewed rules/UI unchanged. Parent reports matching clean web/Android builds; final catalogue qualification remains separately recorded.
