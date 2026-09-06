# Field Atlas P0.3 verification

Private web feedback revision `0.1.2+3`, scoped by the
[mobile exploration contract pointer](../../design/mobile-exploration.md).
This revision implements full-viewport presentation, eight-direction movement
and spells, safe-first tap-to-path navigation and action-then-tile touch input.
It retains the eight authored studies. Systemic quests, generated expeditions
and advanced enemy archetypes remain design proposals.

[Independent review](independent-assessment.md) reports PASS with no actionable
findings for commit `0a74615789d8686f749154094a24f0f3a3a8ed02`.
Its [own browser probe](independent-browser-checks.json) verifies complete hero
and north Line tiles clear of the actual HUD in five viewports (including
550×320), plus physical drag cancellation. Required 2× text coverage comes from
widget tests; it is not claimed as independent browser coverage.

## Claim-to-evidence map

| Changed promise | Distinguishing evidence |
| --- | --- |
| Eight-direction movement shares physical corner rules with creatures and Force | `test/navigation_test.dart`: all eight paid directions and save round trips; both blocked flanks, vacating occupancy, diagonal contests, separate moves and post-Force blocked flank. |
| Diagonal spells have predictable footprints | Navigation tests: stone corner at first and later Line segments; roots remain targetable; Force landing corners. [Browser diagonal check](diagonal-checks.json): physical Touch/Line casts and safe ice entry in a labeled diagnostic chamber. |
| Tap-to-walk is deliberate and interruptible | Navigation tests: safe detours, unavailable destinations, two-tap dangerous-route confirmation, per-step saving, pending-write tap cancellation, reduced-motion interruption, suspension and changed creature intentions. Browser modal interruption does not resume a route. |
| Touch alone supports the complete loop | [Browser replay](runtime-checks.json): direct physical world taps bypassing HTML semantics; spell, walk, inspect, explicit pickup/return, result, retry and exact cold launch. Briar, water and Force outcomes verified. |
| Existing study rules remain stable | [Kubernetes tests](tests.log): all original cardinal reference traces pass, including all eight studies, fire propagation, failed displacement, simultaneous damage and save validation. Existing enemy melee stays cardinal. |
| Full world surface with reachable overlays | `test/main_test.dart`: exact viewport-sized Flame surface; eight sizes at 1×/2× text scale; both hinge orientations. Browser captures cover small phone, portrait, short landscape, square foldable, tablets and desktop; 48px primary HUD targets. |
| Persistence isolates the new revision | [Recovery replay](recovery-checks.json): previous-save import without mutation, preserved corrupt current slot, exclusive tab ownership, unavailable-lock practice, quota rollback, lost acknowledgements and unknown-save recovery. New native AtomicFile reads the older file only when absent. |
| No new capability or asset source | Existing illustrated PNGs, bundled fonts, local audio and offline game remain. Browser HTTP requests stay on the serving origin. No new dependency, model, SDK, backend or Play authority. |

[Scoped prototype verification](prototype-check.log) reports READY. The test
run passes all **61 tests**, and static analysis reports no issues. Existing
physical-controller behavior is retained as an alternate path; new controller
qualification is deferred by owner direction.

Runtime scripts, diagnostic fixture provenance and screenshots are retained at
`.gf/evidence/arcane-frontier/p03-browser/`. Tests use synthetic rooms only for
specific rule/input proofs; this does not represent shipped procedural content.
The original accepted art reference remains unchanged; new runtime captures
show this requested layout revision.

## Actual phone check

[Pixel 7a performance](pixel-performance.json) records 60,001 ms of foreground
Chrome at 411×789 and DPR 2.625 with physical CDP touch movement/casts and ambient
effects: 5,365 frame intervals, p95/p99 **11.2 ms**, maximum **166.3 ms**, zero
page errors and successful audio activation. These are browser animation-frame
intervals, not GPU raster timings or a guarantee against isolated slow frames.

The [background check](pixel-lifecycle.json) records real hidden→visible events
while Android Settings was foreground and CDP was detached. The running route
stopped at step 19, remained at step 19 after returning, and a fresh Wait alone
advanced to step 20. No route resumed automatically.

## Delivery and limits

The [delivery record](delivery.json) binds the clean source archive, web bundle,
APK identity/signer and running catalogue image. [HTTPS checks](catalogue-checks.json)
match downloaded main script/APK to the qualified artifacts and initialize both
retained older versions. The [final HTTPS touch replay](https-runtime-checks.json)
passes the complete journey, exact cold restore and same-origin asset requests
against the delivered build, with no page errors.
Android is compiled from the same shared source and independently host-qualified;
this web feedback revision does not claim an installed native runtime test.
Player enjoyment, long-term sandbox balance, physical controllers and TalkBack
remain unverified. The environment/quest/enemy proposal requires a separate
bounded implementation and playtest before any balance claims are made.
