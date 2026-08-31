# ADR 0001: Use Flutter and Flame

- Status: accepted
- Date: 2026-08-31
- Decision owner: project owner

## Context

Games Factory needs a free, Linux-hosted, command-driven framework for small 2D
games implemented and debugged by AI agents. The initial games are deterministic,
offline-first grid, touch, timer, and vector/sprite experiences. Android is the
first publishing target, but reuse on other platforms is a product requirement.

The framework research scored native Android highest for an Android-only scope
and Flutter + Flame close behind for agentic development. The Android-only score
did not value future platform adoption strongly enough for the owner's intended
portfolio.

## Decision

Use Flutter 3.47.2, its bundled Dart 3.13.2, Flame 1.38.2, and `flame_test`
2.3.1 for the first vertical slice.

- Plain Dart owns deterministic rules and state transitions.
- Flame owns the game loop, playable canvas, input components, and temporal
  feedback.
- Flutter widgets and Flame overlays own menus and accessibility-heavy product
  UI.
- Stable CLI, tests, Android SDK tools, and emulator evidence are the required
  workflow. Skills and experimental MCPs are optional accelerators only.

Native Kotlin/Compose is not the portfolio framework because it does not satisfy
the cross-platform requirement. libGDX remains a fallback only if the Flutter
vertical slice exposes a material production constraint.

## Consequences

- Linux agents can analyze, test, build Android/web/Linux, and automate Android
  devices without a user-operated IDE.
- Android ads, consent, billing, and Firebase will require Flutter plugins plus
  native release verification; those adapters are deferred until the gameplay
  prototype passes its behavioral gate.
- iOS and macOS remain buildable only on macOS/Xcode, and Windows desktop on
  Windows. Cross-platform source reuse does not remove platform-host constraints.
- The first vertical slice must prove deterministic tests, responsive input,
  lifecycle behavior, runtime evidence, and Android packaging before the stack
  is treated as production-proven.
