# P0.2 independent scoped assessment

Review date: 2026-09-06. Authority: the canonical Field Atlas web prototype
contract, its implementation handoff, the accepted Field Atlas art reference,
and the unchanged P0 resolver specification.

## Reviewed identity and evidence

- Reviewed gameplay/UI implementation commit: `cabfff1056d12fe2b07f61b05ac77d60970f3b4d`.
- Latest bounded packaging review: `7a8bd096b03d0fb652b07e891c909a8a67196010`
  (`0.1.1+2`); replacement build and final HTTPS network proof are pending.
- Preview6 archive: `45a3c74f708acf145c0749e9ebae988eb646c7d36e0b01dbaa8e67e4d133c9f4`.
- Product-source fingerprint: `61cb6961f169f746a230fb27c65aa36befc105cb09746de461faff0fbe9b5d20`.
- The independent final-focus probe compared the served main script with the
  retained archive. Both hash to
  `570635a2babe9b9eec055b3619640bc6f7d83669c8041d1ae724a640bbdd814f`.
- `.gf/runs/gf-20260906T083303Z-3496856-2986.log` reports clean analysis and
  49 passing tests. This supersedes the earlier 45-test receipt and includes
  the added 360×800 and 1280×800 viewports at both 1× and 2× text scale,
  alongside the existing viewport cases and both reported hinge orientations.

The all-eight-study replay ran on preview5. The only implementation delta from
that reviewed revision to `cabfff1` adds explicit recovery/artwork Retry focus;
the accompanying regression test changes no game behavior. Previous captures
and scenario results therefore remain evidence for their unchanged paths.
Changed recovery behavior was separately exercised on preview6. Evidence is
kept scoped to the revision and surface it actually exercised.

The later `f13dc0b` qualification and `7a8bd09` packaging commits change no
gameplay, UI, native adapter, web adapter or asset files relative to `cabfff1`.
The sole production delta is the four-line font-family alias described below.
Prior gameplay, lifecycle and layout evidence remains applicable to those
unchanged paths; it does not establish the replacement artifact's network
behavior or final deployed identity.

## Bounded fallback-font packaging review

The final HTTPS probe found an implicit Roboto download from Google despite
the bundled theme fonts. Flutter 3.47.2 marks its default font as provided when
the asset manifest contains a family named `Roboto`; otherwise it schedules
the remote download. Font registration uses the manifest family name, so
registering the existing SourceSans3 asset under this alias addresses that
branch without altering the font file or theme. This was independently checked
against the [pinned CanvasKit font loader](https://raw.githubusercontent.com/flutter/flutter/3.47.2/engine/src/flutter/lib/web_ui/lib/src/engine/canvaskit/fonts.dart).

The four-line `pubspec.yaml` change is correct for the diagnosed cause. The
referenced asset exists; its existing license remains bundled; dependencies,
theme families and executable source are unchanged. No source blocker was
found. Final replacement web/Android artifacts and an exact-version HTTPS
probe showing no external HTTP requests are still required. In particular,
the alias is source evidence for removing this unconditional request, not
proof that every reached glyph or framework fallback stays local. The probe
must cover the current game screens and confirm successful local font loading.

## Claim-to-evidence ledger

| Dimension | Audited claim | Evidence and adjudication | Scoped result |
| --- | --- | --- | --- |
| Specification | The fixed laboratory retains all eight studies, six available spells, exactly three prepared spells, shared-step effects and findings; touch, keyboard and controller semantics preserve the same rules. | Resolver/source comparison; distinguishing rule/input tests; `../p02-browser/runtime-checks.json` contains 12 successful assertions spanning all eight study flows, observation/idle behavior, cold launch, keyboard input and injected controller input, with zero page errors. Seeded expeditions and permanent progression are honestly deferred. | No unresolved defect found in the audited P0.2 scope. Physical controller behavior and player enjoyment are not established. |
| Lifecycle | Commands cannot overlap or replay through background/reconnect; saved state is complete and authoritative before subsequent play. | Session tests distinguish delayed writes, failed acknowledgement, unknown readback and latest-lifecycle-request ordering. Browser recovery probes exercise actual browser storage/locking. Independent `final-focus-review.json` additionally proves controller Retry can fail while storage remains broken, then recover on a second fresh Confirm without spending a step. The corrected Pixel receipt records Android Settings foreground, actual hidden→visible events, no action from a held injected trigger and exactly one action from a fresh trigger. | Source, exercised browser paths and the recorded physical-device background/resume path pass. Injected controller events do not qualify physical controller hardware. |
| Accessibility and adaptive UI | Required operations have semantic labels and visible controls; controller focus is clear; compact/tablet/fold layouts preserve actions; reduced motion preserves feedback. | Inspected phone, compact, landscape, foldable, tablet and desktop captures; layout/text-scale and both hinge-orientation tests; stable-label source review; `focus-icon.png` and `focus-text.png` show full-control borders; `reduced-during.png` and `reduced-after.png` show stationary feedback and expiry; final recovery focus passes a widget test and independent browser replay. | No remaining issue in reached states. This is not comprehensive assistive-technology acceptance; TalkBack and physical controller use remain unverified. |
| Placeholders and presentation | The review build uses real illustrated assets, fonts and sound files; missing essential artwork cannot expose blind world actions; no inert future-feature controls are presented. | Runtime scene/cover/journal/preparation captures; source census found no placeholder handlers or coming-soon controls; independent failure/retry captures show blocked world actions and successful recovery. Aiming-after-pan captures show every required Line cell inside the 320×568 board. | Pass for inspected assets and reached states; no blanket guarantee for every possible screenshot or animation frame. |
| Capabilities | P0.2 stays within the approved local capability scope: Flutter/Flame, local saves/preferences, gamepad adapters and local audio; no service-backed AI, ads, accounts or analytics. | Dependency and main-manifest inspection; browser/native adapter review; bundled font/art/audio declarations and local CanvasKit build. The later network probe exposed an implicit remote font fallback; the bounded alias fix is reviewed above. Independent PCM inspection found peak amplitude 0.1600036621 in all nine cues. Six voices at the maximum 0.8 gain are bounded by 0.7680175781, approximately −2.293 dBFS. | No deliberate capability expansion found; final local-only network behavior remains pending replacement-artifact verification. Audio activation is evidenced; an independent subjective listening review is not claimed. |
| Fallbacks | Quota failures, uncertain writes, legacy imports, competing views, corrupt saves, unsupported locking, artwork failures and audio failures preserve safe control and state. | `../p02-browser/recovery-checks.json`: seven real-browser assertions, zero page errors. `preview5-runtime-review.json`: one-time artwork failure refetched successfully, exact save unchanged, actions restored, zero page errors. `final-focus-review.json`: persistent failure followed by successful controller Retry, zero page errors. Throwing-audio test and source exception boundary preserve UI input. | Pass for the exercised fallback families. |

## Independent findings closed

The reviews found and rechecked fixes for stale lifecycle resumes, right-stick
escape from inspection, audio exceptions crossing UI bookkeeping, missing
controller volume adjustment, artwork input gating and failed-image caching,
recovery input routing/focus, aiming visibility and prior pan, study-specific
onboarding, reduced-motion event retention, and focus borders drawn over control
content. No reported code defect remains open within this scoped review.

The Settings DOM hit-test warning was an adjudicated harness limitation, not a
product defect: a visible button receives a real center click correctly despite
Flutter's empty top-level semantic container causing Playwright's DOM
actionability preflight to refuse it. The retained harness checks visible
bounds before bypassing that preflight. No production DOM workaround was used.

## Remaining qualification limits

- Physical controller use, native controller ergonomics, TalkBack and player
  enjoyment remain **unverified**. Injected events are explicitly identified.
- The final Pixel foreground record is
  `../p02-browser/pixel-performance-final.json`: 60,006 ms, 5,233 observed frame
  intervals, p95 approximately 11.2 ms and p99 approximately 22.2 ms, zero
  errors, audio activation true. These are foreground browser
  `requestAnimationFrame` intervals, not GPU raster measurements. The parent
  supplied this run; this reviewer inspected its retained output rather than
  operating that physical-device run.
- `../p02-browser/pixel-lifecycle-corrected.json` supersedes the earlier
  `pixel-lifecycle.json`, whose transition was masked by Playwright/CDP focus
  emulation. The corrected probe detached CDP while Android Settings was
  foreground, recorded actual hidden→visible events, preserved the save while
  an injected trigger remained held, and committed one step after a fresh
  trigger; it reports zero errors. This reviewer inspected the receipt, script
  and run log; the parent operated the physical-device run. The exercised
  browser background/resume path is qualified, with physical controller
  hardware and native Android lifecycle behavior still outside this probe.
- The 80 ms reduced-motion capture uses a controlled browser clock, followed
  by a 650 ms expiry advance. It proves rendered feedback, not device timing.
- Android compilation passed previously. The parent reports healthy qualified
  `f13dc0b` builds, but those predate the fallback-font alias. Replacement
  clean-source Android/web artifacts and the final `0.1.1` HTTPS network proof
  remain pending; temporary indexing of an earlier build is not final handoff.
- This assessment does not certify catalogue publication, a final browser
  deployment identity, or a full release. The final delivery evidence must
  retain its own source/artifact binding.

Conclusion: no unresolved P0.2 source implementation blocker was found in the
audited code and reached browser states. The font packaging fix passes bounded
source review, with replacement-build and network confirmation pending.
The remaining items above are explicit
qualification/delivery limits, not invented product decisions or proof of
player satisfaction. No production files were edited by this review.
