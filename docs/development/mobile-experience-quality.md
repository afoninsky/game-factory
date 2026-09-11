# Mobile experience quality

Games Factory defaults to shiny, colorful, attractive games whose objects feel
good to touch. This is an execution standard for agents, including sparse prompts
and queue-driven creation. It is not a claim that a style guarantees retention.
Explicit user constraints and existing accepted contracts remain authoritative.

Apply the full standard to new games, core changes, and broad experience
redesigns. For narrow fixes, review only affected qualities and preserve the
accepted experience. Unchanged approved catalogue/Play transport does not reopen
design. An early diagnostic preview can be deliberately rough when its question
and limitations are explicit; label it a rule/input probe, not an appeal-ready
prototype. No new human decision or lifecycle state is introduced here.

## Choose the experience with the rules

Before the existing mechanic/prototype decision, resolve these items in the
game's brief through `games-factory-knowledge`:

- **Visual hook:** what makes the actual playfield inviting in a phone-sized
  image? Choose concrete world, silhouettes, materials, palette hierarchy,
  composition, and a distinctive reward moment. "Neon", "polished", or named
  colors alone are insufficient. Colorful does not require a bright background;
  dark scenes can carry vivid, substantial foreground objects.
- **Whole-screen UI:** compose the entire mobile viewport as one game scene,
  including HUD, buttons, hints, pause, help, settings, and results. Define their
  placement, materials, typography, iconography, states, motion, and feedback
  with the playfield. Show how these surfaces enter and leave without breaking
  visual continuity. A beautiful board inside a generic app shell is incomplete.
- **Touch fantasy:** what does the player's finger do to the world? Compare
  plausible tap, drag, swipe, flick, or hold/release interactions when the input
  is open. Choose the one that makes the core action expressive and learnable.
  Specify the manipulated object, visible affordance, tracking/preview,
  commit/cancel, and consequence. A drag must manipulate, aim, select, or route
  something; dragging away to cancel a button is only cancellation. Do not add
  a gesture that has no useful decision or feedback role. A deliberate tap-only
  game remains valid when timing/targeting and response justify that choice.
- **Feedback sequence:** describe anticipation/input response → visible world
  consequence → reward and settling for the signature action. Name the motion,
  color/material change, sound, and applicable haptic cue. Explain how the
  player still reads danger during the busiest moment. Keep effects separate
  from authoritative rules and input timing.
- **First-use journey:** what the player sees, tries, understands, wins/loses,
  and retries in the first session. Teach through a safe action and its visible
  consequence, with concise contextual help. Do not make coordinate text,
  counters, legends, or a rule paragraph do the playfield's explanatory work.
- **Production budget:** a small reusable asset family, animation/effect budget,
  target-device performance, and reduced-motion/audio-off alternatives. Cut
  extra modes, systems, or content before cutting the signature experience.

Resolve visual direction through `product-design` and its direction worker.
Inspect a rendered phone composition with representative game state and a
secondary state such as pause/help or results before calling the direction
ready. The secondary state must demonstrate the same visual language, not an
unrelated popup. Compare materially different rendered directions
when an open choice warrants it, then select the strongest within the user's
scope. Do not require repeated alternatives for a fixed direction. Static
studies may use vector drawing or image generation; they are design references,
never proof of the implemented game. Use `imagegen` when raster assets materially
help; procedural/vector art is equally valid when the output meets the bar.
Keep provenance for external assets and use existing tools before dependencies.

Keep the high-level visual target and interaction decisions with the existing
game brief. Store renders, captures, technical evidence, and source in the repo
or `.gf` and link them. Present the target with the existing mechanic decision,
not as a separate approval gate. Agent-selected art is a working direction;
do not manufacture owner acceptance or replace an accepted baseline.

## Build a polished slice early

Build one real action–reward–result–retry loop at the target fidelity in the
production Flutter/Flame source. A small object set with expressive treatment is
enough. Keep deterministic rules testable; use Flame presentation components or
small rendering helpers for temporal feedback and Flutter for semantic overlays.

- Fill the mobile viewport with the game canvas/world and compose controls
  within that scene. Scale important objects for the phone, use negative space
  intentionally, and avoid generic cards, tiny icons, or decorative chrome
  dominating the action. A fixed-aspect board can sit within a full-screen world;
  extend the scene or adapt composition instead of stretching cells, cropping
  decisions, or leaving blank app bands. Keep default active play within the
  viewport; large-text/help adaptations must remain usable.
- Touch should visibly acknowledge contact, track manipulation where applicable,
  communicate legal targets, and resolve or cancel predictably. Inspect finger
  occlusion, thumb reach, accidental motion, edge/system-gesture conflicts,
  second pointers, and interruption during a gesture when relevant. Offer
  semantic/keyboard alternatives without reducing the primary touch experience.
- Implement the signature consequence immediately: e.g. a readable cascade,
  elastic placement, ripening bloom, or weighted launch and landing. Give larger
  achievements proportionate feedback. Do not postpone all animation and sound
  until after asking whether the loop is appealing. Audio starts after a user
  gesture where browsers require it; unsupported audio/haptics stay explicit
  limits. Android haptics require device evidence, not a browser claim.
- Make results communicate the outcome and one useful achievement, with an
  immediate, prominent retry. Extra metrics can be secondary. Handle loss and
  invalid actions as clearly as rewards. Motion must settle, effects must be
  bounded, and color must not be the only state cue.

Use `input-systems` for nontrivial input behavior and `maximizing-game-feel` for
the event vocabulary. These are design/implementation lenses for the initial
slice, not a final coat added after every other system is complete.

## Keep every game-owned surface inside the experience

Make UI design a first-class part of the game, including the states outside
active play. Buttons need designed idle, pressed, focused, and disabled states
where applicable, plus clear hit regions and immediate feedback. They can be
recognizable controls; visual integration must not make their purpose obscure.

Prefer contextual teaching on the playfield. Present pause, help, and settings
through a composed game layer or a full-screen scene transition using the same
art direction. Keep the current scene visible or preserve its context in the
transition. Results should grow naturally out of the outcome, with score/reward
and retry sharing the game's typography, materials, motion, and sound vocabulary.
Do not fall back to a stock alert, generic bottom sheet, separate app card, or
browser-style popup simply because the framework makes it convenient.

Flutter widgets and semantic overlays remain appropriate: visual integration
does not require drawing every control on a canvas or sacrificing accessibility.
Place the scene/background across the viewport while keeping interactive content
inside safe insets and comfortable thumb reach. Recompose for different aspect
ratios and text sizes; scrolling may serve detailed help/settings, not the normal
active playfield. Do not hide required content just to preserve a screenshot.

Pause gameplay where a layer interrupts decision-making, prevent input from
leaking through to the board, cancel active gestures safely, and restore focus
and play context on dismissal/back. These behaviors are part of the designed
transition. Actual OS permission, authentication, purchase, and other required
platform surfaces retain their native identity; resume the game coherently
afterward. That exception is not a reason to use stock dialogs for game-owned UI.

## Review before asking for experience feedback

Use the existing independent prototype/candidate review, with the following
separate verdicts. Open actual runtime captures before the author's rationale;
source inspection then checks missing or ambiguous behavior. For new experience
feedback retain a phone-sized first-play frame, an action/reward sequence (short
recording or ordered captures plus actual interaction observations), and
result/retry, plus implemented help/pause/settings surfaces and their transitions.
Inspect compact and tall phone compositions for canvas coverage, safe controls,
and consistent visual treatment. Bind evidence to source/build, viewport,
state/seed, and actions.
A static screenshot cannot establish touch tracking, sound, haptics, or timing.

| Verdict | Required observation | Return for iteration when |
| --- | --- | --- |
| Visual attraction | Distinctive world/objects, deliberate vivid color/material hierarchy, inviting composition at actual phone size; compare with the working target | Muted generic panels, placeholder symbols, tiny hero objects, or a palette-only interpretation leave the target unrealized |
| Integrated game UI | Full-viewport scene with coherent HUD/control states and help/pause/settings/result transitions, preserving safe targets and readable gameplay | The game is embedded in an app shell, screen bands are unused by the composition, controls look unrelated, or stock popups break the visual world |
| Touch and feel | The chosen gesture does what its affordance promises; contact, consequence, reward, cancel, and retry visibly respond | A promised drag is only tap cancellation, feedback is a state swap, or the finger hides the decision without compensation |
| First-use UX | A safe first action teaches the loop; cause, danger, outcome, and retry are legible; active play fits the target | Instructions/coordinates carry the game, onboarding loses before teaching, or reward/result hierarchy is unclear |
| Technical and accessibility | Targeted rules/input/lifecycle checks, usable targets, semantic alternatives, non-color cues, reduced motion, and bounded effects | Correctness, accessibility, or performance regressions appear |

Record PASS, ITERATE, or UNKNOWN for each applicable verdict in the existing
claim-to-evidence map, with a concrete observation and evidence locator.
Visual attraction is an agent judgment against the project brief; it is not
representative-player validation. Missing evidence is UNKNOWN, not PASS. A
technical PASS cannot average away a failed experience verdict. A diagnostic
build can remain useful without claiming experience readiness.

Repair in-scope ITERATE findings and recheck affected states before presenting
the experience prototype. Stop the agent loop once applicable criteria pass;
avoid endless aesthetic churn. If meeting the target requires changing the
approved core or another protected boundary, present that exact delta at the
existing decision gate. Unavailable runtime evidence limits only its claim and
must be disclosed; continue independent work that remains possible.

Ask actual players about first impression, how the action feels, what caused
the outcome, and desire to retry at the existing feedback opportunity. Keep
agent judgment, owner observation, target-player evidence, and retention data
separate. Do not fabricate any of them from test counts or approval to continue.

The CLI still verifies artifact identities and typed workflow evidence; it does
not measure beauty or enforce the subjective verdicts above. Agents own this
review standard. Hosting health alone must never be reported as experience PASS.

## Supporting platform guidance

Android's [touch gesture guidance](https://developer.android.com/develop/ui/views/touch-and-input/gestures)
supports richer touch interactions while retaining alternatives for users and
contexts where gestures are unavailable. Apple's [gesture guidance](https://developer.apple.com/design/human-interface-guidelines/gestures/)
distinguishes direct interaction with game objects from controls and recommends
custom gestures for suitable specialized actions. These support interaction
choices; neither proves market appeal or prescribes a gesture quota.
