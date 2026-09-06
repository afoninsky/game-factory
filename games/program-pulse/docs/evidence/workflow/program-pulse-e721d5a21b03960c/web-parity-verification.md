# Web parity verification

Date: 2026-09-05

Result: PASS

## Automated checks

- `./tool/gf check-game program-pulse`: PASS. Formatting was unchanged,
  analysis reported no issues, and all 57 VM tests passed on the Kubernetes
  runner.
- `bun test` in `test-catalogue`: PASS, 18 tests and 0 failures. This includes
  the regression check for the Flutter font-fallback CSP directives.
- `bun run typecheck` in `test-catalogue`: PASS.
- `./tool/gf build program-pulse web`: PASS. Artifact SHA-256:
  `0b8b4448e152ba10dc72ece35d02b88abcc9a0ee8c0c8d7aaec07c39c2c12165`.
- `./tool/gf build program-pulse android`: PASS. Debug APK SHA-256:
  `d20b7ccf11710fb0ae251a93f72216cb1fad86491343a6b84e7de08490b3f13f`.

## Browser runtime review

The current production Flutter web artifact was exercised in headless Chromium
at a 412 x 915 mobile viewport, both through the managed preview and through a
temporary test-catalogue instance at the versioned
`/play/program-pulse/0.1.1/` route.

- Title, subtitle, settings labels, and button labels rendered visibly.
- PLAY and ARCADE advanced into gameplay.
- The UI and prep effects were requested and played.
- Both looping music elements were active after the user gesture: base volume
  `0.30`, percussion volume `0.08`, with advancing playback positions and no
  media errors.
- Preference writes were present in browser local storage.
- Chromium reported no console problems after the interaction.

The managed same-source preview was healthy at verification time, with HTTP and
Flutter-runtime checks passed and the artifact checksum verified.

## Cross-artifact parity review

The web archive contains all ten checked-in Android `res/raw` WAV files at its
declared Flutter asset path. Each archived web WAV has the same SHA-256 as its
Android source file, so both backends consume identical music and sound bytes.
The native MethodChannel contract and event names are unchanged; the new web
backend implements the matching preference, score, music lifecycle, adaptive
mix, ducking, variation, sound setting, and haptics-capability behavior.

Browser autoplay rules remain platform-owned: initial music playback is started
or retried from a valid user interaction. This does not remove a game function
and prevents autoplay rejection from silencing the remainder of the session.

## Scoped review

No unrelated gameplay rules, score calculation, puzzle generation, or Android
audio implementation changed. The catalogue policy expansion is limited to
Flutter's `fonts.gstatic.com` font endpoint; arbitrary remote style and script
origins remain disallowed. No release or production publication action was
performed.
