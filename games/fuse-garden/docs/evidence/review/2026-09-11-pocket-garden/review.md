# Pocket Garden mobile experience review

Review date: 2026-09-11  
Target: current working product source `1f46685412e9651643c002ef160ca664fb2aa5ab074c1d771e1cc81654b08bd3`  
Served archive: `fd37c86e435c3f917161781d025a2828b28c39872331f521670408cc7690bb01`  
Web artifact: `7bb6ac309a82cdae245a44c1f26b6272404251cefdca854f291f3e3293072bb3`  
Runtime: managed Flutter web preview in headless Chromium, light theme, `en-US`, text scale 1  
Accepted visual baseline: none; the prior 390×844 capture is rejected owner feedback, not a golden

## Evidence

All PNGs are capture-only E2 runtime artifacts, not asserted or accepted
goldens. `first-play.png`, `press-preview.png`, `prune-consequence.png`, and
`settled.png` are a single 390×844 pointer session. The browser loaded for 6.2
seconds, pressed the mature root flower centered at approximately `(165, 256)`,
captured after 180 ms, released at the same point, captured after 180 ms, and
captured the settled state after another 900 ms. That run advanced from step 2
to step 4 while the sequence was observed. The production launch seed was
time-derived and not logged, so exact same-seed visual replay of those captures
is unavailable; deterministic rule behavior is covered separately by tests.

- `first-play.png` — tall-phone active play before contact.
- `press-preview.png` — connected component and projected 81-point prune.
- `prune-consequence.png` — score update, ash conversion and surviving flower overlays.
- `settled.png` — settled ash, root marker, flowers and new forecast.
- `help.png` — integrated help over the softened live garden at 390×844.
- `result.png` — integrated breach/result/retry at 390×844.
- `compact-360x640.png` — compact-phone active play.

The managed preview reported `running`, `healthy`, `sourceCurrent: true`, and a
verified artifact after the final result-card integration. The archive identity
does not include subsequently retained review files; the narrower product-source
fingerprint is unchanged and current.

## Verdicts

### Visual attraction — PASS (E1 judgment supported by E2 captures)

At both 360×640 and 390×844 the composition reads as a garden before its text:
fruit-tree trunks and foliage frame the header, bright flower borders and
shrubs continue down both edges, the center is recognizable tilled soil, and
multi-petal flowers create saturated focal points. The board is still dominant,
but it now belongs to a full-screen place rather than a dark app shell. The
compact capture retains the same silhouette instead of cropping the garden
identity. This is an agent visual-quality judgment, not evidence of install
intent from target players.

### Integrated game UI — PASS for observed states (E1/E2)

The parchment-and-wood HUD, instruction label, help journal, botanical result
plaque and `PLANT AGAIN` action use one material and color grammar. The live
garden remains visible behind help and results. No empty viewport band remains
in the two observed phone sizes. The result surface communicates outcome,
score, four relevant summaries and immediate retry without a stock alert.

### Touch and feel — PASS for browser-visible response; Android haptics UNKNOWN (E2)

The 60×60 mature cell immediately expands the entire affected component with
gold outlines and a projected score badge. Release updates the score, converts
mature beds to broken-stem ash, retains a short flower overlay during the
ordered sweep, and settles into a new readable forecast. Drag-away cancellation
and semantic/keyboard activation remain asserted by widget tests. The requested
platform haptic calls are present but were not exercised on Android, and no
authored audio is implemented; neither is claimed as passed.

### First-use UX — PASS for visual hierarchy; comprehension UNKNOWN (E1/E2)

The opening prompt names the world object and action—hold a flower to preview
its vine—while the gold trail, source ring and diamond target explain the next
growth in-world. Thorn marks and a continuous differently textured outer ring
show the danger boundary without hue alone. The browser session successfully
performed the action and exposed the consequence. No representative first-time
player was observed, so comprehension, fairness, appeal, replay desire and
install intent remain unknown.

### Technical and accessibility — PASS for covered checks; device behavior UNKNOWN (E2)

The focused repository check passed formatting, static analysis and all 21
tests. Covered tests include deterministic rules/balance, press/release,
drag-away cancellation, semantic labels, Android/labeled tap-target guidelines,
help pause/resume, application entry, reduced-motion plumbing, and 320×700,
900×500 and 390×844-at-2×-text layout probes. Runtime semantics exposed each
390×844 bed as 60×60 and the help button as 48×48. The final managed web smoke
passed after Flame rendering was bounded to the existing 33 ms clock. TalkBack,
physical safe areas, Android haptic quality, GPU performance, and packaged app
rendering remain unknown until the required Android build/device stage.

## Preservation

Source review found no changes to `garden_rules.dart` or `garden_session.dart`.
Existing deterministic scoring, forecast cancellation, ash persistence, root
recovery, season length, breach, retry and local-best behavior remain covered by
the same tests. The new effects live in the Flame renderer and Flutter semantic
surfaces. No dependency, SDK, network, data, permission, package, audience,
commercial, monetization, signing, Play or release-contract scope changed.

## Review conclusion

The bounded owner feedback is addressed in the observed web states. The
candidate is ready for the required Android build and independent device review;
it is not owner-accepted and should not advance to release work until the normal
prototype GO/PIVOT/KILL gate.
