# Route Forge asset provenance

This inventory covers player-visible assets and Play listing art for production
v1 releases `0.1.0+1` and `0.1.1+2`. No stock game art, competitor asset,
trademark, or copied board is included.

| Asset | Source and ownership record | Derived release files |
|---|---|---|
| Launcher / splash mark | Generated specifically for Route Forge with OpenAI's built-in image-generation tool on 2026-08-31, then selected and checked by the repository agent. Authoritative source: [`source-assets/branding/route-forge-icon.png`](../../source-assets/branding/route-forge-icon.png), SHA-256 `b70c31726b7afbfe8ea6c4f4049456643ecb97e5d579533c1b82be2a15da0114`. It contains no text, third-party logo, or supplied reference image. | Android `mipmap-*` launcher PNGs and `drawable-nodpi/launch_image.png`, mechanically resized from the authoritative source. |
| Board, route pieces, knots, tutorial diagram, and completion pulse | Original project code drawn with Flutter/Flame canvas primitives in `lib/game/route_forge_game.dart` and `lib/ui/route_forge_screen.dart`. | Rendered at runtime; no copied bitmap art. |
| Interface icons | Material Icons supplied by the pinned Flutter SDK under its declared open-source notices. | The Material Icons font is bundled by Flutter. |
| Five feedback sounds | Original synthesized waveforms produced by [`tool/generate_audio.dart`](../../tool/generate_audio.dart). | Android loads `android/app/src/main/res/raw/route_*.wav` as raw resources; web packages those exact files as Flutter assets. |
| Play feature graphic | Generated specifically for Route Forge with OpenAI's built-in image-generation tool on 2026-09-01 by extending the authoritative launcher mark into a text-free landscape maze. The generated output was center-cropped and resized mechanically to the required 1024×500 PNG. [`store-assets/feature-graphic.png`](../../store-assets/feature-graphic.png), SHA-256 `d71b9271f68ba748c699765c19951e58c99c9a51e5ea9348463871ee0d73d77d`. | Google Play main listing feature graphic. |
| Play gameplay screenshots | Truthful Route Forge runtime captures retained by the release process. [`store-assets/generated-puzzle.png`](../../store-assets/generated-puzzle.png), SHA-256 `64075b34732b66f3cc0806091abe999732986ee30994b25deca297fe0cad1e3c`, is the hardened-MVP generated-board capture from `.gf/evidence/route-puzzle/2026-08-31/production-mvp/05-inner-main-puzzle.png`. [`store-assets/tutorial-route.png`](../../store-assets/tutorial-route.png), SHA-256 `dffb04498b4e4ae76468eebc0e4ae558659d7cb811569547cc3f6ed6e86c8668`, is entry `03-select-tutorial-piece.png` from the exact `0.1.1+2` candidate's retained 16-KB scenario evidence and was cropped vertically to 1080×2160. | Google Play main listing phone screenshots. |

The launcher prompt requested a centered, text-free geometric mark with two
equal amber endpoint rings and exactly one cyan route, using Route Forge's
midnight navy, dark teal, cyan, and amber palette. A targeted second pass
removed an unintended disconnected cyan path and a white sparkle while keeping
the rest of the generated design unchanged.

The feature-graphic prompt requested a wide, premium puzzle-game composition
that preserved the launcher mark's deep navy maze, one glowing cyan route, and
two equal amber endpoint rings. It explicitly prohibited text, badges, device
frames, characters, third-party marks, and watermarks. The final checked asset
contains no generated copy and does not depict UI that differs from the game.

## Dependency notices

- Flutter 3.47.2: BSD-style licence in the pinned SDK `LICENSE`.
- Flame 1.38.2: MIT licence, Blue Fire.
- Android/Kotlin/AndroidX and transitive Flutter package notices are emitted by
  the build into the packaged Flutter `NOTICES.Z` asset.
- `flame_test`, `flutter_test`, and `flutter_lints` are development-only and do
  not ship as game runtime features.

Recheck this inventory whenever a visual, audio file, font, SDK, or runtime
dependency is added or replaced.
