# First playable implementation handoff

This is the entry point for implementing Arcane Frontier's first persistent
expedition. Read the linked current notes rather than reconstructing decisions
from task transcripts or old release reports. This handoff is a design input;
it does not claim the new world is implemented or played.

## Read in this order

1. Repository `AGENTS.md` and this game's [README](../../README.md).
2. [First playable experience](../design/first-playable.md): bounded content,
   initial knowledge, opening journey and external dependency decisions.
3. [Magic](../design/magic-system.md), [world](../design/world-implementation-contract.md)
   and [inhabitant behavior](../design/inhabitant-simulation-contract.md), with
   [B1](../design/sustainable-combat.md) as the resource, ordinary-action and
   progression authority incorporated into the current subject contracts, then
   [first-world bindings](../design/first-playable-bindings.md) for the exact
   initial actors, material values, object eligibility and transfer timing.
4. [World interaction](../design/world-interaction.md) and the existing
   [presentation contract](../design/visual-direction.md).
5. [Acceptance and playtest](../design/first-playable-validation.md), then
   [M1 source seam](../research/magic-system/implementation-handoff.md) and
   [W2 data/source seam](../research/world-w2/implementation-handoff.md).

Follow the [roster](../design/inhabitant-starter-roster.md) and
[setting](../design/world-story.md) for the named content. The first-playable
notes specialize curriculum, authored interactions and acceptance; the subject
contracts still own physical laws. A conflict is resolved explicitly before
the affected implementation, never by picking whichever file was read last.

## Resume from source

Use the retained `codex/arcane-frontier-first-playable` branch as this handoff's
documentation base. Create or reuse the game's bound linked worktree according
to `AGENTS.md`; inspect Git and `./tool/gf workflow status arcane-frontier --json`.
Run `./tool/gf knowledge verify arcane-frontier --json` before consuming notes.
Pointers bind current Obsidian bodies. If a dependency changed, classify its
specific impact and rebind it; do not silently run with an obsolete hash.

[Intake](first-playable-intake.md) records the separate active workflow and
source base. Do not replace the art task's active goal. Once that task permits
normal workflow intake, begin the requested implementation outcome with this
exact contract. The owner has already chosen new-world Preview → Cast in
[the clarification record](first-playable-decisions.json); do not ask again.

The existing private application is Conservatory 0.1.4+5. It opens a training
annex, with Play inactive. It has no M1/W2 campaign, world progression or local
model runtime. Starting from its source is reuse, not evidence the new systems
already work. Historical absolute worktree paths in old reports are provenance.

The combat task's accepted B1 outcome is in main: refinement `e8f1cbd`, organic
contract integration `48d653a`, and retained-evidence cleanup `f5f55c6`. Its old
balance worktree and branch were removed; do not try to resume them. Consume
these completed source/evidence revisions, or classify a later explicit revision.
This documentation branch records their contract join; runbook task 1
consolidates the source with main. That main revision also owns
`docs/implementation/combat-progression.md` and
`docs/research/sustainable-combat/refinement-findings.md` under this game.
They are durable repository inputs, not task-transcript dependencies.
The current subject contracts and A's four award-group bindings are complete
design inputs; sustained battle quality remains a required real-game test.
The art task still owns selected dungeon/biome treatment; its assembly preview
is not a substitute gameplay fixture. Join its final revision and requalify any
changed terrain/occupancy/occlusion before using it in the real expedition.

## Source ownership

| Existing seam | Implementation obligation |
| --- | --- |
| `lib/game/laboratory.dart`, `ordered_cycle.dart` | Preserve historical state, prices, serialized enum meanings and separate simultaneous/ordered dispatch. Introduce new-world state and a versioned reducer. |
| `lib/game/content_catalog.dart` | One admitted-capability registry supplies compilation, preparation and device UI. Distinguish supported, known, prepared, NPC-only and test-only capabilities. |
| `lib/game/inhabitants.dart`, `pathfinding.dart` | W2 needs actor-relative perception, saved intentions, its exact selector and shared M1 geometry; the existing hard-coded ranges are not W2. |
| `lib/session.dart`, `lib/platform/`, web/native save bridges | Add a separately identified world envelope/store and transactional coordinator. Extend save-before-acknowledgement and ambiguous-write recovery; do not convert training bytes. |
| `lib/input/field_controller.dart`, `semantic_input.dart` | Route new-world semantic actions through one validator; target taps stage previews. No input alias bypasses confirmation, costs, knowledge or save locks. |
| `lib/game/lab_game.dart`, `lib/ui/lab_screen.dart` | Render committed world state/events and knowledge-filtered previews. Animation callbacks never mutate facts, grant discoveries or settle quests. |
| `lib/app.dart`, `lib/ui/main_menu.dart` | Enable Play only when Begin/Continue, recovery and return-to-menu form the complete documented world flow; keep Test isolated. |

Use cohesive modules as they become necessary; these are responsibilities, not
a mandatory file/class count. No new framework, backend or production package
is selected by this handoff.

## Build vertically

1. Implement shared M1 compilation, geometry, typed effects and deterministic
   cycle semantics behind the new ruleset. Prove distinguishing rule cases and
   historical save/rules regressions. Do not transplant the reduced research
   model into production.
2. Materialize the exact first-playable fixture and content bindings through
   the W2 world domain. Prove record/knowledge identity, legal interactions,
   initial intentions and one complete durable cycle. Integrate the separately
   selected combat profile before tuning or judging encounters.
3. Connect the real Flutter/Flame scene, preview/commit input, readable events,
   journal and refuge. Exercise one complete record → choice → consequence →
   return → changed preparation journey in browser as soon as it is possible.
   After scoped rule/save/input checks, affected runtime review and canonical
   Android/device qualification of this same source, conduct the first owner
   learning check on the honestly labeled fixed history. Do
   not wait for all generator variants to learn whether this journey is useful.
4. Finish A's two story lines, optional loss/recovery, social bindings and
   applicable lifecycle/interaction acceptance before calling A complete; the
   earliest journey check is useful interim feedback, not an A acceptance waiver.
   Apply that feedback before the other authored histories/transforms,
   deterministic generation/admission and B's cold replay.
   Use the normal catalogue provider; optional local AI is deferred.
5. Complete B's remaining platform/accessibility/failure matrix and acceptance
   ledger, requalify its changed Android build, then expose the exact reviewed
   artifact for the broader bounded-slice review. Essential A controls/save/failure
   paths were already required before A's corresponding acceptance.

Missing runtime evidence is expected while building. Missing rule decisions
are not resolved by hiding a button, silently dropping a promised behavior or
calling the research test suite implementation proof.

## Data and evidence boundaries

Keep the original W2 [tile fixtures](../research/world-w2/slice-fixtures.json),
[history bindings](../research/world-w2/history-bindings.json) and
[seed vectors](../research/world-w2/seed-vectors.json) as the starting authored
inputs. Admit the first-playable content specializations explicitly and assign
their new content version; preserve original research input and receipt hashes.
The first-world bindings are the exact specialization input; materialize their
six actor policies/routines and explicit object tags, rather than guessing
defaults from sprites or missing JSON fields. A uses the existing static layout
and fixed history through the normal content provider; B expands admission.
No new prop, witness, reward, treaty or gate link may be inferred from scenery.

The acceptance note owns what to prove. Implementation evidence belongs under
`docs/evidence/first-playable/` or `.gf`: bind each scenario to source/rules/content
and exact artifact hashes, expected/observed state, commands and runtime capture.
Human observation records the question, artifact, actual response and resulting
decision in the canonical game knowledge. No empty ledger row counts as passed.

Use `./tool/gf` and Kubernetes for tests, analysis and builds. During iteration,
run distinguishing checks; before the private prototype handoff run its scoped
verification, same-source browser and canonical Android/device checks. Avoid
live-Flame `pumpAndSettle`. Do not run signing/Play release work for this personal
noncommercial first-playable task.

Documentation verification and final readiness disposition are retained in
`docs/evidence/first-playable-design/`; these cannot substitute for runtime or
human acceptance of the future build.

The [open-playtest runbook](open-test-runbook.md) orders the subsequent tasks,
exit evidence and model/reasoning recommendations through a shareable Android
APK and same-source browser game. It is a future execution plan, not a claim
that those tasks have run or a Google Play delivery instruction.
