# Arcane Frontier mobile interface: source audit

Baseline: `a82e34a`, delivered `0.1.3+4`. This is a read-only technical inspection,
not proof of changed runtime behavior. Source was inspected on 2026-09-06.
The owner-facing alternatives and proposed interaction contract belong to the
canonical `mobile-interface-concepts` Obsidian note, located by the repository
design pointer once the comparison is complete.

| Surface | Current source evidence | Implication for a later change |
| --- | --- | --- |
| Physical pushing | `lib/game/laboratory.dart:725` validates cardinal adjacent prop interactions; `:879` applies them. `lib/input/field_controller.dart:149` routes the hand interaction to props. | Remove that resolver action path and its touch/keyboard/semantic affordances. Keep Force displacement, object solidity, gates, blocked landing and corner laws. Removing only the hand button would leave a second rules path. |
| Force | `lib/game/laboratory.dart:850` handles actor displacement/interruption and `:868` handles movable features. | Preserve paid blocked Force and existing simultaneous committed attack behavior. Internal direction data remains necessary even when directional UI is removed. |
| Direction indicators | `lib/game/lab_game.dart:474` paints the route; `:513` paints an action-direction arrow and Force landing marks. `lib/game/laboratory.dart:847` emits a cast direction label. | Remove player route/vector/facing decoration and redundant compass-word event text; keep target identity, invalid-target feedback and readable enemy attack consequences. Sprite motion remains the evidence of movement. |
| Destination walking | `lib/input/field_controller.dart:195` chooses safe BFS first, hazardous route second; `:236` commits one tile at a time and rechecks the next edge. | Reuse the current movement graph and safe-route confirmation. No separate navigation simulation is required. |
| Walking cadence | `lib/input/field_controller.dart:270` passes a 240ms animation and `:296` adds a 120ms pause. `lib/game/lab_game.dart:222` eases the camera each tile and `:283` hardcodes a matching .24s render duration. | A later timing change must bind renderer and controller to one presentation duration and avoid easing to a full stop between every tile. Apply the proposed 160ms only to walking; other action timings remain unchanged. Save latency remains real backpressure, so uninterrupted cadence is not guaranteed. |
| Danger interruption | `lib/input/field_controller.dart:220` fingerprints each creature's position, HP and intent within six cells; `:260` treats non-Wait intents in that radius as danger, without occlusion. | The current rule can interrupt for unseen creatures behind a wall. A later player-awareness calculation must be separate from camera visibility and consistent with sprites, telegraphs, inspection and semantic tile labels. |
| Existing perception | `lib/game/inhabitants.dart:5` implements five-cell, obstacle/corner-occluded sight for inhabitants. | Reuse/extract this predicate for a proposed player-perception seam; do not conflate the current six-cell walking heuristic with line of sight. An awareness rule must specify its range explicitly. |
| Save and lifecycle | `lib/session.dart:129` resolves then persists. `:153` writes before exposing the next state, reconciles ambiguous writes, and waits for animation. The field controller invalidates travel on interruption. | Preserve one saved shared step at a time, no queued route after interruption/relaunch, no speculative multi-step movement. A speed improvement must not bypass persistence. |
| Camera gestures | `lib/ui/lab_screen.dart:2236` cancels walking on pointer-down; the gesture detector handles tap, long press and pan. `lib/game/lab_game.dart:186` implements bounded pan. | Pinch is missing. A combined pan/scale recognizer needs to consume the entire multi-touch sequence, including the final finger release. It must operate independently of paid action submission. |
| Camera ownership | `lib/game/lab_game.dart:211` chooses hero/inspection/action focus; `:297` clears pan on every state revision. | Manual camera inspection currently loses its offset after any committed action. A later change needs an explicit follow/manual mode and one recenter action, with inverse hit testing using the same transform. |
| Character display | `lib/ui/lab_screen.dart:1880` shows only numeric health/focus. `lib/game/laboratory.dart:208` Actor has no timed-condition collection. `:1047` applies damage from occupied water/fire; sample state records a carried specimen. | Add a portrait and readable current/max values using known capacities. Show real contextual conditions initially. Do not present Wet, Poisoned or countdown buffs as implemented rules. |
| HUD structure | `lib/ui/lab_screen.dart:1870` has three separate top controls and `:2015` builds a persistent tutorial/status strip, three spell cards and four tool buttons. `lib/ui/atlas_theme.dart:17` uses Material component shells with the accepted fonts/colors. | Visual revision spans hierarchy, contextual tools, component materials and menu surfaces. A palette-only change would retain the current fragmentation. |
| Observation identity | `lib/game/laboratory.dart:831` creates a set from saved observation strings and `observe` adds its text directly. | Shorter HUD prose must preserve historical discovery identity. Prefer a presentation mapping for existing observations; do not casually rewrite saved strings or create repeated discoveries through a wording change. |

## Later distinguishing checks

These are acceptance candidates, not tests run during this research task:

- A physical prop interaction cannot advance state; Force still moves the same
  prop, opens its weighted gate and retains blocked/corner behavior. Historical
  saves still restore and existing arrangements remain valid.
- Ten legal moves commit exactly ten shared steps. A newly perceived hostile,
  damage, an obstructed/newly unsafe edge, manual touch or background interrupts
  before any further automatic step. A completed in-flight save is retained.
- A monster behind a blocking wall does not stop travel solely because its
  internal position changes. Moving the camera away never hides danger from
  the interruption rule. Adjacent threats must be perceived and have legal
  reach through the actual corners. While already threatened, a destination
  tap permits at most one deliberate legal step.
- Pan, pinch, long-press inspection, portrait and menus submit no paid action.
  An already in-flight durable action can complete; no further action starts.
  After pinch or drag, all pointer releases are consumed; no cast, walk or
  device action occurs accidentally. Applying a device configuration or reset
  retains its explicit current resource/revision effects.
- Transforming the camera preserves exact tile selection, including diagonal
  alignment and blocked corners; map zoom does not resize the HUD. Text remains
  scalable and touch targets at least 48 logical pixels. Recenter restores the
  hero to an unobstructed action region without changing the simulation.
- Touch, keyboard and semantic actions cannot expose a hidden physical Push.
  Direction decoration is absent while attack states and invalid actions
  remain understandable without color alone. Touch/Line retain their existing
  eight-ray range and blockers; no nearest-ray snapping, implicit auto-approach,
  enlarged spell radius or replacement target.
- Current contextual conditions and later registered timed effects are
  distinguishable. No empty effect badges or unimplemented character stats.
- All modal surfaces cancel travel and preserve selected/unsaved preparation
  choices according to explicit Apply/Cancel semantics. The world waits while
  reading, preparing or inspecting; reset/device setup retains existing rules.

No production code, game dependency, build, release or APK was changed by this
inspection. Full game tests are unnecessary for a documentation/static-concept
change; later implementation must run the affected rule/input/widget checks
and actual Pixel gesture, movement, lifecycle and readability scenarios.
