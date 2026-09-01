# Route Forge asset provenance

This inventory covers player-visible assets in Android release `0.1.0+1`.
No stock game art, competitor asset, trademark, or copied board is included.

| Asset | Source and ownership record | Derived release files |
|---|---|---|
| Launcher / splash mark | Generated specifically for Route Forge with OpenAI's built-in image-generation tool on 2026-08-31, then selected and checked by the repository agent. Authoritative source: [`source-assets/branding/route-forge-icon.png`](../../source-assets/branding/route-forge-icon.png), SHA-256 `b70c31726b7afbfe8ea6c4f4049456643ecb97e5d579533c1b82be2a15da0114`. It contains no text, third-party logo, or supplied reference image. | Android `mipmap-*` launcher PNGs and `drawable-nodpi/launch_image.png`, mechanically resized from the authoritative source. |
| Board, route pieces, knots, tutorial diagram, and completion pulse | Original project code drawn with Flutter/Flame canvas primitives in `lib/game/route_forge_game.dart` and `lib/ui/route_forge_screen.dart`. | Rendered at runtime; no copied bitmap art. |
| Interface icons | Material Icons supplied by the pinned Flutter SDK under its declared open-source notices. | The Material Icons font is bundled by Flutter. |
| Five feedback sounds | Original synthesized waveforms produced by [`tool/generate_audio.dart`](../../tool/generate_audio.dart). | `android/app/src/main/res/raw/route_*.wav`. |

The launcher prompt requested a centered, text-free geometric mark with two
equal amber endpoint rings and exactly one cyan route, using Route Forge's
midnight navy, dark teal, cyan, and amber palette. A targeted second pass
removed an unintended disconnected cyan path and a white sparkle while keeping
the rest of the generated design unchanged.

## Dependency notices

- Flutter 3.47.2: BSD-style licence in the pinned SDK `LICENSE`.
- Flame 1.38.2: MIT licence, Blue Fire.
- Android/Kotlin/AndroidX and transitive Flutter package notices are emitted by
  the build into the packaged Flutter `NOTICES.Z` asset.
- `flame_test`, `flutter_test`, and `flutter_lints` are development-only and do
  not ship as game runtime features.

Recheck this inventory whenever a visual, audio file, font, SDK, or runtime
dependency is added or replaced.
