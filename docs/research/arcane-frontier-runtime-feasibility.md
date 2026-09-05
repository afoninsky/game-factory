# Arcane Frontier: runtime feasibility evidence

Research date: 2026-09-05. Technical research only; implementation and model selection are not authorized by this report. Product direction and prototype acceptance remain in the game’s high-level notes. Findings below distinguish inspected facts from proposed engineering choices.

Accepted design input selects illustrated non-pixel 2D and simultaneous action steps. The owner-facing decision is located by [presentation and timing](../../games/arcane-frontier/docs/design/presentation-and-timing.md). The technical implications are intents derived from a common pre-step state, explicit deterministic conflict resolution, concurrent presentation, and atomic step commits. Simulation waits between committed actions; cosmetic animation can continue independently. The detailed one-caster P0 contract is now proposed in the design note, with manual [fixture walkthroughs](arcane-frontier-step-fixtures.md). These are specification evidence, not runtime proof. These are architectural implications, not completed implementations or measured costs.

## Feasibility finding

**A bounded magical sandbox using simultaneous action steps fits the existing stack. Its simulation, persistence, and content interactions would be substantial new game code.** Local generative AI is technically plausible on Android but has no demonstrated value or performance in this game. Current browser support makes a small, identical model across both targets particularly uncertain.

The repository pins Flutter 3.47.2, Dart 3.13.2, Flame 1.38.2, and Android minimum SDK 24. Its documented workflow already covers remote analysis/tests/builds, Android qualification, and browser previews from the same source. The scaffold contains an empty `FlameGame` and readiness text, rather than dungeon gameplay. [Toolchain](../development/toolchain.md), [starter](../../templates/game/lib/main.dart.tmpl), [starter dependencies](../../templates/game/pubspec.yaml.tmpl).

Useful local precedents exist: Route Forge separates plain-Dart rules from presentation, generates puzzles with a private seeded RNG and bounded fallback, and serializes complete puzzle/session snapshots with version checks. Tests cover repeat generation and restored state. These are patterns to inspect, not a reusable dungeon engine or proven long-term world database. [Rules/generator](../../games/route-puzzle/lib/game/route_forge.dart), [session encoding](../../games/route-puzzle/lib/game/route_forge_session.dart), [tests](../../games/route-puzzle/test/game/route_forge_test.dart).

Engineering inference: agents can implement bounded modules efficiently when given deterministic inputs, invariants, and observable examples. The largest uncertainty is the interaction matrix—spells × terrain × creatures × persistence—not drawing a tile map. Build a small complete slice before multiplying components. No calendar estimate or general claim about agent productivity is supported by the inspected evidence.

## Deterministic generation and persistent state

Recommended technical contract: `(seed, generator version, content version)` identifies the initial dungeon; a save identifies its subsequent state. A seed alone cannot recover burned objects, moved inhabitants, discoveries, or resolved encounters.

Use an explicitly specified, versioned random algorithm and canonical iteration order. Dart documents that `Random(seed)` streams can change between library releases. Native and JavaScript number representations also differ; avoid unverified wide-integer arithmetic in RNGs and seed hashing. Cross-target golden vectors must cover both random streams and serialized generated layouts. [Dart Random](https://api.dart.dev/dart-math/Random/Random.html), [Dart number representation](https://dart.dev/resources/language/number-representation).

A compact approach worth testing:

- Derive independent random streams for layout, inhabitants, loot, and cosmetic details from the root seed and stable identifiers. Adding a decorative draw should not move every later treasure.
- Generate a data grid first. Check connectivity, entry safety, objective access, resource availability, and termination bounds before rendering. Record fallback use and the requested seed.
- Resolve one committed shared step through explicit phases: gather player and creature intents from the same pre-step state, resolve interactions under the specified conflict table, evolve the environment, clean up, and persist. Stable iteration supports replay but must not silently grant actor priority; conflict outcomes belong in the rules. Cap chain reactions and event counts.
- Save schema/rules/generator/content versions, dungeon identities, resolved world state, discovery state, world-step counter, RNG state where needed, and named-creature memory. Persist accepted model outcomes if models are later added.
- Initially store complete materialized small dungeons. Seed-plus-delta compression can wait until measured save size justifies the added migration complexity. Preserve old saves or reject them clearly; never silently regenerate an explored dungeon under new rules.

Durable saving needs its own adapter. Route Forge currently feeds encoded state into Flutter restoration. Flutter describes recovery after operating-system termination, warns of platform size restrictions, and recommends storing identifiers for data held elsewhere. This does not establish the proposed sandbox’s long-term durability. [Existing restoration](../../games/route-puzzle/lib/ui/route_forge_screen.dart), [Flutter restoration](https://api.flutter.dev/flutter/services/RestorationManager-class.html).

Proposed requirements: transactional world-step commits, previous-known-good recovery, and explicit handling of full storage and interrupted writes. Animation presents a resolved result and cannot partially commit or reapply it after interruption. Android files and browser IndexedDB/OPFS are candidate backends behind the same domain interface. Browser storage has quota and eviction behavior, so a persistent-world preview should expose save export/import and test reload/restart recovery. This is a proposed durability solution, not an installed dependency. [Browser storage guidance](https://web.dev/articles/storage-for-the-web).

## An inhabited world without unbounded simulation

Engineering proposal: represent selected inhabitants with stable identity, a few traits, a current motive, possessions, home/location, and compact remembered events. A small utility policy can choose an allowed intent—collect, forage, retreat, defend, investigate—using visible conditions. Pathfinding and intent resolution remain separate. This allows personality to affect observable actions and keeps the state inspectable.

A named scavenger could remember a burned shelter, prefer shiny objects, and relocate to a valid refuge. The saved event establishes what happened; a note or animation presents it. Procedural names and text alone would not establish character continuity.

Generate local history as connected facts referencing existing places, objects, and individuals. Everyday events should require real preconditions and produce recorded outcomes. Notes can use those facts through templates initially. Avoid a second, text-only account of reality that contradicts simulation state.

For unloaded sites, evaluate a bounded set of regional events when revisiting or advancing an expedition boundary. Do not initially simulate every absent creature each turn or derive punishment from real-world time away. Budget active agents, path searches, history length, and event processing explicitly. These are proposed implementation bounds, not commitments to particular creature types or world scale.

## What “local AI” can mean

| Mechanism | What changes | Technical implication |
| --- | --- | --- |
| Adaptive procedural policy | Saved counters, preferences, or utility weights | Plain Dart; bounded, replayable, directly testable |
| Pretrained model inference | A prediction from current facts and memory | Model weights stay fixed; context-dependent behavior is not online training |
| Online learning | Parameters or learned policy update from play | Requires an objective, update limits, persistence, and separate regression evaluation |
| Generated game rules | The legal action/effect system changes | Changes the simulation contract and balance space; unnecessary for evaluating personality |

These distinctions matter: apparent adaptation can come from memory and state without training a neural model. A model selecting among legal motives cannot invent executable actions. Any policy—procedural or learned—needs limits that preserve the established magical rules and prevent hidden knowledge of the player.

Two model roles deserve separate evaluation:

**Policy choice:** supply a compact observation and legal action IDs; receive a proposed ID. Validate legality in Dart and use the procedural policy on timeout or invalid output. Models may add context sensitivity, but for a small action vocabulary the procedural baseline is likely easier to inspect. This comparative judgment is an inference, not measured superiority.

**Narrative expression:** supply a short authoritative event record; request a short note or remark. This is less entangled with combat latency, but checking JSON shape cannot establish factual fidelity. Restrict facts, validate entity references, review contradictions, and retain template fallback. Do not let generated prose become an indispensable clue to a new undocumented mechanic.

## Android and browser evidence

LiteRT-LM provides a Kotlin Android API with CPU/GPU/NPU options. Its documentation says initialization can take up to about ten seconds and recommends background execution. It supports manual handling of proposed tool calls, useful for validating intents before mutation. Hardware backend availability must be tested; an NPU option in an API does not establish support on this target. [Android API](https://developers.google.com/edge/litert-lm/android).

The configured automated target is Pixel 7a; the configured owner-review device is HONOR V5. Neither was exercised in this research. [Device configuration](../../config/test-devices.yaml).

FunctionGemma is a 270-million-parameter function-calling model intended for further task-specific fine-tuning, not direct dialogue. Its card identifies Gemma terms. It is a possible small Android policy experiment, with a training-data requirement rather than a demonstrated ready-made monster controller. [Google model card](https://huggingface.co/google/functiongemma-270m-it). Fine-tuning such a model during development is separate from training it continually on the player’s phone.

The current LiteRT-LM Web API is an early text-only WebGPU preview listing special Gemma 4 E2B/E4B artifacts. It does not list FunctionGemma as supported. General `.litertlm` compatibility is still described as future work. Therefore Android model availability cannot be assumed to transfer to the browser. [Web API](https://developers.google.com/edge/litert-lm/js).

The Google-linked E2B deployment card lists a 2,583 MB native artifact and a 2,008 MB web artifact; its license field is Apache-2.0. Its cached benchmark reports S26 Ultra CPU memory of 1,733 MB and 1.8-second time to first token, excluding load time. The web result uses an M4 Max MacBook and approximately 1,800 MB GPU memory. These are evidence of significant resource cost, **not Pixel 7a/browser performance predictions**. Do not equate disk size, CPU memory, GPU memory, and total app memory. [Deployment card and benchmark conditions](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm).

Model download, cache eviction, startup, cancellation, device heat, and concurrent rendering are therefore part of feasibility. Offline inference still requires model provisioning first. No model was downloaded and no exact artifact/license selection was made.

A shared Dart interface can hide Kotlin integration on Android and JavaScript interop on web; Flutter and Dart document these bridges. They do not provide behavioral parity between different models. Keep simulation in the existing shared game source and let either target run the procedural baseline when inference is unavailable. [Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels), [Dart JS interop](https://dart.dev/interop/js-interop).

## Narrow future spike and stop conditions

After an approved gameplay slice establishes a baseline, compare one bounded inhabitant scenario under a procedural policy and one pinned model. Evaluate a short factual-note task separately. Use identical observations and histories; record model hash, runtime version, backend, prompts, accepted outputs, and fallback reasons. Do not add general dialogue, online training, or rule generation to this spike.

Proposed acceptance gates, not measured results:

- Zero illegal world mutations, missing established discoveries, or changed magic rules across scripted cases; every inference failure produces a valid fallback.
- Identical generated-state hashes across Android/web for a fixed seed corpus; save/resume preserves established facts and accepted decisions even when inference is disabled.
- Measure cold/warm initialization, time to first token, complete validated-output latency, peak memory, model/cache bytes, frame stalls, battery use, and thermal degradation during a representative expedition. Set budgets before running; reject inference in any path whose budget it exceeds.
- Exercise unavailable WebGPU, missing model, interrupted download, low storage, app suspension, and browser reload. The playable loop must remain available.
- In repeated comparison sessions, the owner can identify an observable improvement in personality or useful variation without increased factual inconsistency or loss of readable cause and effect. If preference is unclear, retain the simpler baseline.

Verification for this report: inspected the pinned configuration, starter, existing generator/snapshot code and tests; checked linked primary documentation. No builds, tests, dependency changes, ADB actions, model inference, or device benchmarks were run. Feasibility remains architectural until the bounded slice and any optional spike produce runtime evidence.

## Research-only workspace handoff

The research is retained in linked worktree `/home/codex/projects/games-factory-arcane-frontier`, branch `codex/arcane-frontier-design`, based on repository commit `050a592`. The working slug is an internal locator, not an approved public title or package. The game directory contains knowledge pointers only; the root Dart workspace is unchanged.

Canonical `./tool/gf worktree bind arcane-frontier` was attempted immediately after creating the worktree and returned `error: unknown game: arcane-frontier`. The binder requires an actual game `pubspec.yaml`; no placeholder manifest or manual binding marker was created to bypass that requirement. Knowledge verification and workflow journaling support this documentation stage. [Binder](../../tool/gf), [knowledge verifier](../../tool/gf-knowledge).

Before future authorized scaffolding, preserve the documentation-only game directory in a temporary staging location, run the canonical scaffold after selecting the proposed identity, restore the existing knowledge pointers over its pending pointers, and verify their stable IDs/hashes. The scaffold currently rejects any existing target directory. Restore the staged directory if scaffolding fails. Then run canonical worktree binding immediately. This is a future bounded integration step, not a reason to create an application during research. [Scaffold preconditions and rollback](../../tool/gf-game).
