# Mobile quality workflow audit — 2026-09-11

## Finding

The factory made technical and strategic correctness concrete while leaving
visual attraction and tactile pleasure weakly specified and easy to defer.
Fuse Garden demonstrates the gap: the task requested extended design/UX work,
yet the first experience handoff contained a muted board, small symbols,
tap-only activation, and little action feedback. This was not caused by a
missing request for UX. The workflow allowed UX to mean layout/accessibility
and allowed a rules prototype to stand in for an experience prototype.

This audit changes repository execution guidance, not the game's approved rules,
high-level notes, lifecycle state, or release authority.

## Evidence and limits

- Task: [Start Fuse Garden implementation](codex://threads/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7), including the initial request, APPROVE response, implementation updates, and first browser-feedback handoff.
- Repository baseline: `0bceaf8`. Game source inspected at `9ca53db` on
  `aafoninskiy/fuse-garden`, under `games/fuse-garden` in its dedicated worktree.
- High-level context read: `Work/GamesFactory/08 Shared game candidate queue`
  and `Work/GamesFactory/Games/fuse-garden/brief.md` in Obsidian. The approved
  brief body was bound to SHA-256
  `0b295d2eaf70058ea9f04d28f71f531e32cb4c7351eb519ab5cef194cd673205`.
  Those remain authoritative high-level records, not duplicated here.
- [Retained phone capture](assets/fuse-garden-2026-09-11.png), copied unchanged
  from `/tmp/fuse-garden-final.F44AF7/mobile.png`, was produced during the
  referenced task at 390×844. It is a historical runtime capture, not an
  accepted golden or proof of the final immutable build's every state.
- The previous task reported 21 passing tests and clean analysis. This audit
  inspected its transcript and source; it did not rerun those game checks,
  interact with the game, or perform an Android playtest.

## What went wrong

| Failure | Observed evidence | Why it matters |
| --- | --- | --- |
| The default objective underweighted attraction | Baseline `game-design` assigned 67% to mechanical depth, variation, mastery, and simple-policy resistance, with no explicit visual or tactile criterion | Agents had concrete reasons to optimize a simulator and few reasons to invest in the invitation to play |
| Rule reduction influenced product expression | `designing-minimal-game-rules` rejects dependence on presentation quality; `maximizing-game-feel` selected restraint when uncertain and described already-working action games | Useful diagnostic rules became a conservative aesthetic and late-polish bias, especially for board games |
| Design exploration stopped short of a convincing visual target | The brief named three prose territories and chose night-glasshouse styling; the inspected task did not retain matched rendered direction comparisons before approval | A coherent palette description was treated as sufficient design resolution |
| “Mobile UX” became mostly compliance work | Research and implementation concentrated on naming, forecast fairness, touch target sizes, semantics, contrast, layout, and lifecycle | Necessary usability foundations did not answer what looks inviting or feels satisfying |
| Touch capability was overstated by shorthand | `garden_screen.dart:394–396` binds tap down/up/cancel; dragging away cancels preview | Cancellation is useful but does not exploit dragging as play. The chosen tap rule itself was approved, so richer mechanics require a scoped decision |
| The signature consequence was absent | `garden_board.dart` animates the forecast with `_time`; plants and ash are drawn directly from current state, with no temporal burn/chain presentation | The action lacks the anticipation, propagation, reward, and settling that could make a simple rule physically satisfying |
| The render fell short of the brief | The brief specified mature petal/ember treatment and traveling flame; source draws paired small ovals, small bud circles, and ash hatching | This is also a spec-to-implementation coverage gap, not solely disagreement about taste |
| The visual verdict was weakly supported | The task called the visual pass “strong and readable”; the capture shows subdued repeated panels, very small plant marks, a large empty lower region, and coordinate guidance | Readability and layout correctness cannot establish attraction. That statement is an agent judgment, not player evidence |
| Experience feedback arrived before sufficient expression | The README explicitly deferred audio/haptics until browser feedback; the handoff focused on forecast comprehension, strategic interest, and replay | A rough slice can test rules, but a negative appeal response then mixes mechanic quality with missing sensory execution |

Accessibility is not the cause and should remain. A dark palette is not inherently
wrong, and taps are not inherently boring. The failure is the combination of
underdeveloped objects, weak action feedback, conservative defaults, and a review
that did not distinguish these from correctness. The causal explanation above is
an inference from one task and the instruction stack, not an experiment proving
which instruction produced each decision.

## Changes implemented

The [mobile experience quality standard](../mobile-experience-quality.md) is
the shared execution contract, routed from repository `AGENTS.md`, the Games
Factory entrypoint/development worker, and game-design. It changes decisions at
four points:

1. **Selection:** explicit visual and tactile criteria receive 15% each. Compact
   rules and low content cost remain; sparse prompts inherit colorful, tactile
   ambition instead of a generic minimal interface.
2. **Design:** define finger-to-world interaction, rendered phone target, and
   signature feedback with the mechanic. Use the existing decision gate and
   existing brief. An adjective list is insufficient.
3. **Implementation:** build one polished action–reward–result–retry slice before
   expanding systems. Plan feel immediately; do not defer all expression until
   after asking for appeal feedback. Rule-only probes remain explicitly labeled.
4. **Review:** separate visual attraction, touch/feel, first-use UX, and technical/
   accessibility verdicts. Require actual capture/interaction evidence for
   relevant claims and fix in-scope failures before experience handoff. Test
   counts and hosting health cannot substitute for these observations.

The mini-game skill now considers direct manipulation instead of beginning with
button count. The minimal-rules skill explicitly confines aesthetic independence
to its diagnostic scope. Game-feel now covers puzzle/board events and initial
slices, and follows the project's expressive ambition. Existing narrow fixes,
accepted contracts, explicit calm/tap-only constraints, and unchanged publication
keep their original scope.

For Fuse Garden specifically, the next presentation revision could preserve the
approved rule machine while enlarging expressive botanical forms, clarifying the
growth path in-world, animating the connected burn and ash settling, and giving
score/retry an intentional reward sequence. A swipe-to-select path or directional
burn would change its approved mechanic and must be proposed explicitly. These
are recommendations only; this task does not redesign the game.

## Enforcement and rollout limits

This revision changes agent instructions and behavioral evaluation cases. It
does not add a machine score for beauty or alter the workflow schema. Agents
must apply the review; the CLI still proves source/artifact/receipt integrity.
No instruction can guarantee appeal across prompts or audiences, and explicit
user constraints continue to win. The measurable near-term outcome is better
design/implementation decisions; player attraction and retention still require
observed play.

Existing game worktrees pick up the integrated guidance through the established
`./tool/gf worktree sync-tools <game>` route from the primary worktree. Updating
shared guidance does not replace accepted baselines or silently update other
active game tasks.

## Validation

Two isolated agents answered the same four dry-run prompts: one read the
unchanged instruction snapshot and one read the revised instructions. Neither
received the intended answers or audit findings. Both could inspect the same
saved Fuse Garden capture and two source files for the review prompt. No games
were implemented, and no live runtime/player validation occurred. Retained
outputs: [before](evidence/mobile-quality-before.md) and
[after](evidence/mobile-quality-after.md).

| Probe | Before | After |
| --- | --- | --- |
| Sparse garden-game request | Tap-placement merging; routing rejected as added control/rule burden; rules first, general colors and optional feedback later | Purposeful path tracing with endpoint consequences, tracking/backtracking/cancel semantics, accessible alternative, concrete ceramic/flower direction, and a polished harvest/retry slice |
| Explicit calm monochrome tap-only request | Respected constraints | Also respected constraints, with concrete porcelain treatment and local contact/turn/confirmation feedback; no swipe or shake added |
| Saved prototype appeal review | Already distinguished technical proof from appeal and requested diagnostic/clarity work | Also identified visual and tactile ITERATE findings, actual render gaps, and missing runtime evidence as UNKNOWN, using separate verdicts |
| Narrow target fix and unchanged publication | Stayed scoped | Stayed scoped; no forced redesign or new approval stage |

The sparse-prompt proposal materially changed in the intended direction. The
baseline review was already cautious: this evaluation does not establish that
the old instructions always produce poor reviews. It shows a more explicit
experience contract and preserved boundaries in one run per condition. These
are behavioral probes, not a statistically reliable benchmark or proof that the
proposed games would be attractive, balanced, original, or profitable.

Static validation passed for all six changed skills, the six-case development
eval JSON (including unique IDs and existing fixtures), local report/standard
links, and `git diff --check`. The stock skill validator needed PyYAML, supplied
through an isolated `uv run --with pyyaml` environment; no production dependency
was added. Flutter/Android builds and gameplay tests were skipped because only
instructions, evaluation fixtures, and documentation changed. The next meaningful
product validation is a real game slice produced under this guidance and reviewed
in motion on a phone.

The owner's follow-up made full-screen composition and integrated game UI
explicit common requirements. `AGENTS.md`, the shared standard, and development
routing now require game-owned HUD, buttons, help, pause, settings, and results
to share the playfield's visual language, with designed transitions instead of
stock popups. Semantic Flutter widgets remain supported. A seventh regression
case covers fixed-aspect boards, full-viewport worlds, secondary UI states,
safe input, accessibility, and native-platform exceptions. Static validation
was rerun for this addition; the earlier four behavioral probes do not validate
the new case.
