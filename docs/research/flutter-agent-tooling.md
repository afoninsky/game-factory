# Flutter and Flame agent-tooling assessment

Status: accepted bootstrap guidance, researched 2026-08-31.

## Installed skills

Only four high-adoption, first-party skills were installed. They are optional
workflow guidance, not build dependencies.

| Skill | Source | Audited revision | Value here |
| --- | --- | --- | --- |
| `dart-add-unit-test` | `dart-lang/skills` | `c530d2c728b0e6c37a4cbbe032e65b824799b37d` | Deterministic rules and state-transition tests |
| `dart-run-static-analysis` | `dart-lang/skills` | `c530d2c728b0e6c37a4cbbe032e65b824799b37d` | Analyzer-driven diagnosis and repair |
| `flutter-add-widget-test` | `flutter/agent-plugins` | `864cf8797b190ddb81e4875db6dd6bab89641f62` | Menus, overlays, semantics, and bounded widget tests |
| `flutter-build-responsive-layout` | `flutter/agent-plugins` | `864cf8797b190ddb81e4875db6dd6bab89641f62` | Phone/tablet and cross-platform layout decisions |

At audit time these official skills had approximately 14,000 to 32,000
skills.sh installs. No credible Flame-specific skill met the same quality and
adoption threshold. `flame_test` is the dependable game/component test surface.

The runtime-error, coverage, layout-fix, architecture, widget-preview, and
integration-test skills were not installed because they overlap stable CLI
behavior, impose premature architecture, or currently depend on experimental
machinery. In particular, generic integration guidance that waits for an idle
frame is unsafe for a continuously ticking Flame game.

## MCP and runtime diagnostics

The official local Dart MCP server is free and credentialless, but its own
documentation still marks it experimental/work in progress. It is not installed
or required. Reconsider it only when its analyzer, runtime, or widget-inspection
features save measurable effort; `flutter analyze`, tests, `flame_test`, device
automation, screenshots, and logs remain the reproducible path.

Flame's bundled DevTools extension can inspect the component tree and pause or
step a game. It is useful as an optional agent-launched diagnostic, but it is a
visual tool and cannot replace semantic state, tests, or captured evidence.

## Product-design skill assessment

The custom
[`afoninsky/skills/skills/product-design`](https://github.com/afoninsky/skills/tree/main/skills/product-design)
suite is structurally compatible with Codex and its local validators are safe.
Its adaptive-layout, accessibility, asset-provenance, runtime-evidence, and
baseline-protection guidance is useful for Flutter menus, onboarding, settings,
HUD overlays, consent, purchases, and result screens.

Do not install or make it canonical unchanged yet:

- the linked router requires seven sibling `product-design-*` skills and stops
  when any is missing, so the one linked directory is not standalone;
- it has only one documented non-game, non-Flutter pilot and no game-specific
  evaluations, so it is promising rather than battle-proven;
- its widget-first Flutter rule does not distinguish ordinary product UI from
  legitimate Flame canvas gameplay;
- it lacks core-loop comprehension, game feel, difficulty/tutorial progression,
  coordinate transforms and multi-touch, lifecycle/frame pacing, deterministic
  clocks/seeds, audio/haptics, canvas accessibility, and rewarded-ad interruption
  boundaries.

Before adoption, add a thin game/Flame companion covering the canvas/widget
split, fixed-seed fixtures, input coordinates, lifecycle and frame timing,
`flame_test`, CLI/emulator evidence, ethical monetization boundaries, and at
least three game evaluations: the endless-block board/HUD, cross-size drag and
overlay hit testing, and pause/retry/rewarded-continue. Install the complete
suite at a pinned revision only after its full CI is green.

Even after adaptation, the skill may help agents generate, implement, and
evaluate UI/UX options; it cannot approve the canonical gameplay, UX, or visual
direction or replace the project workflow's owner checkpoints.
