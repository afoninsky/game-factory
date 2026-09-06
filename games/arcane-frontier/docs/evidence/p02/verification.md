# Field Atlas P0.2 verification

Verified 2026-09-06 for the approved private web proof, version `0.1.1+2`.
The [contract pointer](../../design/web-prototype-contract.md) locates owner
scope; this report records implementation evidence. The fixed eight studies
remain the gameplay boundary. Seeded expeditions, progression and local models
remain later work.

## Source and review identity

Reviewed gameplay/UI implementation: `cabfff1056d12fe2b07f61b05ac77d60970f3b4d`.
The final packaging correction registers the existing Source Sans 3 asset as
CanvasKit’s default fallback family; final fingerprints are in the delivery
record. The identities below bind the earlier comprehensive runtime review.

- Shared product fingerprint: `31a906fb02e7a95a70940e862b5ee32d079515a72f2f97bfc6970843d5c7e4fa`.
- Web fingerprint: `61cb6961f169f746a230fb27c65aa36befc105cb09746de461faff0fbe9b5d20`.
- Final reviewed preview archive: `45a3c74f708acf145c0749e9ebae988eb646c7d36e0b01dbaa8e67e4d133c9f4`.
- Its served main script: `570635a2babe9b9eec055b3619640bc6f7d83669c8041d1ae724a640bbdd814f`.

The [independent assessment](independent-assessment.md) maps specification,
lifecycle, accessibility, placeholders, capabilities and fallbacks to source,
tests and observed runtime behavior. Final clean build and HTTPS delivery
identities are retained in `.gf/evidence/arcane-frontier/p02-delivery.json`;
this review preview is not a claim about that later archive's checksum.

## Checks and observed behavior

| Claim | Evidence | Result |
| --- | --- | --- |
| Rules, input and persistence remain deterministic | [Prototype runner log](prototype-check.log): Kubernetes-backed `gf verify arcane-frontier --profile prototype` | READY; clean analysis; all 49 tests passed. |
| Every fixed study can be exercised through the actual UI | [Browser replay](runtime-checks.json) | 12 assertions covering all eight studies, free observation, result/retry, exact cold-launch save restore, keyboard and injected controller; zero page errors. |
| Save failures and competing views do not lose or duplicate steps | [Recovery replay](recovery-checks.json) | Seven browser scenarios pass: quota rollback, lost acknowledgement, uncertain readback/Retry, validated legacy import, exclusive tab ownership, corrupt data preservation and unsupported-lock practice. |
| Recovery can be operated with a controller | Independent `final-focus-review.json` under `.gf/evidence/arcane-frontier/p02-review/` | Retry remains focused across persistent failure and succeeds on a later fresh Confirm without advancing the world. |
| Required actions remain usable across device sizes | Layout tests plus [browser density check](density-checks.json) and retained captures | Eight sizes at 1×/2× Flutter text scale, both hinge orientations, DPR 1/2/3, compact landscape and tablet/desktop layouts. World viewport remains at least 200 logical pixels high; core touch controls remain visible. |
| Reduced motion, focus and artwork recovery remain legible | Independent browser captures/probes | Stationary outcome feedback appears and expires; focus borders surround controls; failed essential artwork disables world actions and Retry refetches without changing the save. |
| Actual phone background/resume does not replay held input | [Pixel lifecycle](pixel-lifecycle-corrected.json) | Android Settings was foreground, actual hidden→visible events recorded with CDP detached; held injected RT makes no step, a fresh press makes one. |

The layout matrix is 320×568, 360×800, 390×844, 800×360, 720×720,
768×1024, 1024×768 and 1280×800. Browser OS text-scale emulation was requested,
but is not used as proof that Flutter honored it; explicit Flutter 2× tests
supply that evidence. Hinge tests simulate reported display features. Browser
captures and replay scripts are retained under
`.gf/evidence/arcane-frontier/p02-browser/`; independent probes and captures
are under `.gf/evidence/arcane-frontier/p02-review/`.

## Phone performance and asset bounds

The [final Pixel record](pixel-performance-final.json) used Pixel 7a,
Android 17/API 37, Chrome 152, viewport 411×789 at DPR 2.625. During 60,006 ms
of touch movement, casts, fire/impact effects and idle, 5,233 frame intervals
had p95 **11.2 ms**, p99 **22.2 ms**, maximum **77.6 ms**, and zero page errors.
This meets the contract's percentile budgets. These are foreground browser
`requestAnimationFrame` intervals, not GPU raster timings or a promise of no
isolated slow frames. Browser audio activation returned true after touch.

The first Home probe was invalid because Playwright's attached debugging
session kept visibility emulated as visible. Its `pixel-lifecycle.json` is
retained as superseded evidence; only the corrected detached-CDP probe above
qualifies an actual phone background transition.

All 31 runtime PNGs have a conservative decoded RGBA bound of **54.59 MiB**,
below the 128 MiB texture budget. Generated art masters, prompts and the export
manifest are under `art/production/2026-09-06/`; owner-authorized deterministic
processing exports true alpha and eight directional motion atlases. Inspection
covered transparency on dark surfaces, actor frame bounds and live scenes.
Bundled fonts retain their OFL licenses.

Nine original PCM cues each peak near 0.16 full scale. Six concurrent voices at
the maximum 0.8 gain sum to at most 0.7681 (approximately −2.29 dBFS), preserving
headroom. UI and world gains are separate. No new runtime dependency, hosted
renderer, analytics, account service, ads or generative service was added.

## Final packaging correction

HTTPS network inspection found that Flutter still downloaded an implicit Roboto
fallback, even though every design font was bundled. The pinned
[Flutter 3.47.2 font loader](https://raw.githubusercontent.com/flutter/flutter/3.47.2/engine/src/flutter/lib/web_ui/lib/src/engine/canvaskit/fonts.dart)
loads that fallback unless the manifest registers its family. The manifest now
aliases the existing Source Sans 3 asset under that internal fallback family.
No font file or visible theme changes. The final catalogue probe rejects any
external HTTP font/renderer request and binds the served main script to its
archive. Final build and network evidence supersede the packaging identities
above; unchanged gameplay, device and layout evidence remains scoped as recorded.

## Qualification limits

Physical controller hardware, native controller ergonomics, TalkBack and player
enjoyment remain unverified. Controller evidence above uses injected events.
The device measurement is Chrome on Android; the native Android build is
separately qualified by its artifact receipt and has not been installed or
accepted by the owner in this revision. No release or Play authority is implied.
Visual inspection covers the retained states and transitions, not every possible
future frame. The next product evidence is the owner's response to the playable
Field Atlas interface and experimental spell interactions.
