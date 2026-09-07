# Focused gameplay coverage audit

## Subject

- Build: web source archive `cd3539fb51dfcdeb8fb5ea1e3fb853a672b9817f935b9b023972e97cb853fe23`, product source `948c5a516cb20c5e1549e89925b011389bd6f1abdfe1ca4d9b4d1cc25f154fc3`.
- Authority order: owner-approved Arcade tester note; repository README; implementation; tests and runtime observations.
- Audited artifacts: the accepted note, session/cadence/menu/game/screen changes, their distinguishing tests, current web preview, and the Android launcher package.
- Known exclusion: a pre-audit queued-dish discontinuity at the decision-to-movement boundary was found, repaired, and covered before this final snapshot. It is excluded from novel findings below.

## Method

- Frozen axes: Arcade versus Step, initial/decision/movement/kitchen/restart boundaries, tap and swipe availability, dish identity/target assignment, score producers, cadence consumers, visible queue/feeder consumers, and store/web/Android icon consumers.
- Pruning: unchanged routing, failure semantics, audio, persistence schema, platform services, and release state were not expanded into a whole-game audit.
- Harness: deterministic Dart and widget tests, three 353×792 Chromium captures from the same Flutter/Flame preview, byte-level icon comparison, and Android APK resource inspection.

## Summary

No confirmed gap was found in the final snapshot: zero implementation,
presentation, probe, specification, or intent gaps in the frozen scope. Recall
is unknown on a live build.

## Covered high-risk obligations

- `OBL-CONTENT-01` — A run-scoped deterministic bag supplies unique dishes within a kitchen and avoids an immediate same-dish/same-target assignment when possible. Authority: accepted note. Implementation: `lib/ui/kitchen_food.dart:62`. Observable: dish assignments in the game and accessibility labels. Distinguishing tests: `test/ui/kitchen_food_test.dart:39` and `:71`.
- `OBL-INPUT-01` — Arcade exposes every turntable before arrival while Step stays just-in-time. Implementation: `lib/game/one_flip_ahead_session.dart:159` and `lib/ui/one_flip_ahead_screen.dart:820`. Observable: the initial Arcade turntable is outlined before a dish reaches it. Distinguishing tests: `test/game/one_flip_ahead_session_test.dart:72` and `:88`; widget presence at `test/main_test.dart:378`.
- `OBL-PRESENTATION-01` — A queued dish travels top-to-feeder and remains at the feeder across movement start without duplication. Implementation: `lib/game/one_flip_ahead_game.dart:250`, `:274`, and `:918`. Observable: `arcade-feed-top.png`, `arcade-feed-source.png`, and `arcade-first-movement.png`. Distinguishing tests: `test/main_test.dart:85`, `:101`, and `:136`.
- `OBL-TIMING-01` — Only successful non-tutorial Arcade deliveries gradually shorten both decision and movement cadence, with a 72% floor and no level transition. Implementation: `lib/game/one_flip_ahead_cadence.dart:16`, `lib/game/one_flip_ahead_session.dart:240`, and `lib/ui/one_flip_ahead_screen.dart:357`. Distinguishing test: `test/main_test.dart:69`. Step and tutorial are the inverse cases.
- `OBL-SCORE-01` — Arcade awards 100 per unique delivery and 200 only for a clean non-tutorial kitchen; Step keeps streak and efficiency scoring. Implementation: `lib/game/one_flip_ahead_session.dart:240` and `:280`. Distinguishing tests: `test/game/one_flip_ahead_session_test.dart:228`, `:256`, and `:278`.
- `OBL-SCORE-02` — Arcade exposes only the total, with no reason popup or result breakdown. Implementation: `lib/ui/one_flip_ahead_screen.dart:920` and `:1622`. Distinguishing widget test: `test/main_test.dart:700` rejects the previous `points · dishes` result copy; Arcade leaves the Step-only efficiency bonus at zero.
- `OBL-ASSET-01` — Store, web, Android source, and packaged Android launcher resolve to the same 512 px pizza icon. Source files all hash to `8dc50a8ed5a6d274f404677d4c664f99065cf4bfbccbf63893fe2cc5a0e3e3fc`; the APK-contained `res/drawable-nodpi-v4/kitchen_launcher.png` has the same hash. `launcher-icon-48.png` confirms the dish remains recognizable at launcher size.

## Findings

None in the final snapshot.

## Unexamined scope

- Representative-player comprehension, appeal, long-session perception of the acceleration curve, and retention.
- Android launcher rendering under individual OEM masks; the packaged resource is verified, but no physical-device install was part of this locally verified target.
- Unchanged audio/haptics, lifecycle persistence, Play configuration, signing, and release delivery.

## Effect evidence

- Novel confirmed findings: none in the final snapshot.
- Adjudicated false positives: none.
- Coverage delta: added direct probes for menu bag behavior, advance preparation, cadence bounds, Arcade score branches, total-only results, top-to-feeder positioning, and the movement boundary; added runtime and Android icon evidence.
- Recall: unknown on a live build.
