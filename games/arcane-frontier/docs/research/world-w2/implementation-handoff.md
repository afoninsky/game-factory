# W2 implementation handoff

Technical interface/fixture contract, 2026-09-07. Product rules are owned by the canonical [world contract](../../design/world-implementation-contract.md) and [inhabitant contract](../../design/inhabitant-simulation-contract.md). This document supplies source seams, serialization defaults, inputs and acceptance traces; it does not duplicate their mutable design bodies. W2 is a new ruleset to implement, not an amendment to existing saved studies.

## Source seams and build order

Starting implementation context: Conservatory 0.1.4+5, product base `bd58224`, research branch base `a377acf`. The current `Actor` and `LabState` in `lib/game/laboratory.dart` encode a single laboratory; `session.dart` dispatches historical simultaneous studies versus ordered training and persists before animation. Do not append a whole campaign to the old `Behavior` enum or reinterpret an old JSON version.

| Step | Cohesive owner / interface | Distinguishing completion evidence |
| --- | --- | --- |
| 1. M1 dependency | Shared recipe compiler, preview, geometry, effect instances and cycle reducer; see [M1 seam](../magic-system/implementation-handoff.md) | Shared costs/targets, eight-way supercover, one environment phase, entry triggers, old ruleset/save regression |
| 2. World domain | New plain-Dart `WorldState`, `SiteState`, `WorldCommand`, `WorldEvent`; `reduceWorld(snapshot, command) -> WorldResult` | Site freezing, exact resource/object ownership, idempotent command IDs, save/reload equality |
| 3. Content admission | `admitPack(rawPack, rulesCatalog) -> AcceptedPack | Errors`; `generate(identity, acceptedPack) -> WorldManifest | Failure` | Both fixture transforms, causal DAG, actor/trait compatibility, authored success traces, bounded attempts/fallback |
| 4. Decisions and information | `projectKnowledge(state, actorId) -> ActorView`; `selectIntent(view, catalog, activeBundle) -> PublishedIntent` | Event-time witnesses, source attribution, neutral aid, warning grace, no hidden-player information, finite exhausted behavior |
| 5. Story state | `evaluateObjectives(postEnvironmentState, newEvents) -> StoryDelta` | Earlier evidence counts, late specimen destruction, one milestone per causal problem, truthful loss, no dead substitute witness |
| 6. Session and presentation | New world-session coordinator using `SaveStore`/`ManagedSaveStore`; existing `LabSession` behavior remains separately dispatched | Atomic multi-site snapshot, uncertain write recovery, published intents restored exactly, status/trait/quest readouts in Flutter/Flame |
| 7. Optional provider | `StoryProposalProvider.propose(view, vocabulary, limits)` plus deterministic provider and validator | [AI contract](ai-implementation-contract.md); same accepted inputs replay without a model; runtime profile initially disabled |

Current `inhabitants.dart` hardcodes sight 5 and uses an older line helper; it is not M1 geometry. Its player-only targeting must become actor-relative target eligibility for the new ruleset. Keep deterministic path/geometry rules shared by preview and decisions. `content_catalog.dart` remains the UI's source of admitted spell capabilities. Rendering and input callbacks cannot award observations, apply effects or edit relationships.

## Serialization and domain types

For first playable A, apply the [current bounded handoff](../../implementation/first-playable.md)
and [world interaction](../../design/world-interaction.md) specialization to this
baseline. Extend the `WorldCommand` allowlist below with B1 `contact`, `channel`
and refuge `allocateDevelopment`, plus the admitted free `prepareKit` and
`dismissMaintained` mutations. Allocation, kit preparation, dismissal and the
existing `retire` (Record chronicle) are zero-cycle durable transactions;
`channel` batching is separately validated and
saved ordinary cycles. Target/evidence variants use the interaction contract's
registered bindings. B1 recovery/selector/award precedence and the unified
post-environment order come from the current subject contracts. Preserve old
research fixtures/receipts and historical save meanings; extend the versioned
production model, not those original input bytes.

Use stable lowercase ASCII domain IDs; generated individual IDs include world-local origin ordinal, never display name or memory address. Coordinates are integer `[x,y]`. Prohibit arbitrary callbacks, expression strings, floating point utility weights and timestamps in deterministic state. Timestamps may occur only in diagnostic metadata.

The envelope contains `schemaVersion`, `rulesetVersion`, `generatorVersion`, `contentVersion`, `worldSeedHex`, `contentPackHash`, exact `acceptedPack`, `manifest`, `worldRevision`, `lastCommandId`, `activeSiteId`, `sites`, `actorOrder`, `player`, `history`, `story`, `planningInputs`, `consumedRequestIds`, `events` and `nextEventOrdinal`. A digest alone is insufficient to reload generated content. Hash and retain accepted pack bytes in the save/export; no network fetch is needed to resume.

`SiteState` owns local cycle, terrain/material units, objects, present actor IDs, existing effect instances, published intentions and its last event ordinal. Actor state owns template/body/signature IDs, history sources, HP/Focus, recipes, maintained-instance reference, home/territory/waypoints, faction and delivered treaty revision, personal dispositions, duties, knowledge, warning/root-incident counters and active goal IDs. A site reference is not a second copy of an actor. An object has exactly one location discriminant: cell, carrier, secured, destroyed or lost.

`WorldCommand` is an allowlisted tagged union: move, wait, compiled cast, operate, recordTrace, submitEvidence, requestHelp, deliverReport, pickup, place, declareSettlement, depositAtlas, depart, recoverAtRefuge, adoptPreparedBundle and retire. Include `commandId`, `expectedRevision` and typed arguments. The input layer generates monotonically increasing command IDs; an exact retry of the last accepted command returns its saved receipt, a reused last ID with different payload rejects. Older command IDs reject as already applied without spending; compaction need retain only the last full command receipt plus the monotonic high-water mark. A stale revision rejects before cost. Invalid commands do not consume a command/event ID in world state.

`WorldEvent` records stable ID/ordinal, command/root-incident IDs, site/local cycle/substep, event kind, actual source/subject IDs, previous/new typed facts, event-time witness IDs and any causal parent IDs. A report event references its earlier report/direct-witness chain. Observation/reward keys use M1's stable semantic identities, not the event, actor or implementation revision. Retain compact durable outcomes and cause references; do not store animation frames or unbounded raw dialogue in the event ledger. At save compaction, preserve the initial manifest, referenced causal events, fact/relationship origins, objective/reward keys and accepted planning-input bytes; never infer missing truth from a prose summary.

A `GoalBundle` is inert input until its specified activation boundary. Fields: schema, request/proposal IDs, basis revision/hash, actor ID, up to three registered goal IDs with parameter bindings, evidence IDs, termination predicate IDs, content/runtime/prompt fingerprints and accepted canonical bytes/hash. The live actor can activate only a valid view-compatible bundle; it cannot gain a fact merely because that fact appears in the global pack. This is distinct from a published action, which must survive reload unchanged.

## Portable generation byte contract

Production proposal `af-world-sha256-counter-v1`: canonical semantic JSON permits null, booleans, integer numbers, arrays and objects with ASCII keys. Reject duplicate keys and non-integral numbers; sort object keys by ASCII code point, preserve array order, normalize string values to Unicode NFC, emit compact UTF-8 with no optional escaping or insignificant spaces and one specified final newline for stored files. Identity values include a 16-character lowercase unsigned seed hex string and the full version/pack hash strings. Semantic hashes exclude prose, timestamps, model-cache metadata and the hash field itself. Accepted factual dialogue slots remain semantic data.

Random block `i` is SHA-256 of UTF-8 `af-world-sha256-counter-v1\n` followed by canonical JSON bytes of `[identity, streamLabel, siteIdOrEmpty, i]` **without** the stored-file final newline. Interpret digest bytes as eight consecutive unsigned big-endian 32-bit words. For bound `n` in 1..2^31, reject a word `x >= floor(2^32/n)*n`, otherwise return `x % n`; increment block index when its eight words are consumed. Never use modulo without rejection or Dart's unspecified default RNG. Separate labels are geography/history/factions/individuals/layout/quests/decoration; include stable site ID for local content. `seed-vectors.json` contains exact independent reference inputs and digest/word vectors for a production port. The current small world instrument uses integer family selection and does not test this proposed production PRNG.

Use a maintained SHA-256 implementation behind a small digest adapter; the workspace lock already resolves `crypto 3.0.7` transitively, but this task adds no production dependency. If implementation declares that package directly, handle it as the repository's dependency change, not an implicit dependency on another package's imports. Canonicalization is a versioned application format; do not call it universal JSON canonicalization or assume an arbitrary library matches these bytes.

Generation chooses one of the three authored history families, then admitted causal-event bindings and one of the two layout transforms. A newly generated seed may share geometry/content with another seed; this bounded first slice does not promise mathematically unique adventures. Additional templates are admitted through the same validation seam, without inventing new laws. Retain original requested seed, effective fallback fixture identity, attempted candidates and accepted manifest. A content/version update affects new worlds only. Unsupported saved rulesets open an incompatibility/export state and retain the original bytes; migration is an explicit mapping with old reward identities preserved.

## Exact authored inputs and acceptance traces

[history-bindings.json](history-bindings.json) supplies eleven causal events per authored family, actor/signature origins, record claims and initial personal knowledge. These are first implementation data, structurally reviewed rather than executed as the reference generator.

[slice-fixtures.json](slice-fixtures.json) owns both 12×10 maps, coordinates, service walkways, territories, waypoints, six actors, props, water slots, three history families and horizontal mirror transform. Transform every coordinate-bearing field together, including intentions and footprints. Actors do not spawn on walls/solid props. Every durable record and the valve has a dry ordinary contact route in each transform. That layout check blocks all basin cells and current actors; it does not prove safety against future combat.

For production admission, execute the following traces with the **real** M1/W2 reducer, not the abstract world instrument. They are concrete intended traces for the fixtures, not claimed measured gameplay. From the glasshouse entry `(1,1)`, move E,E,E to `(4,1)`, RecordTrace allocation-record `(4,2)`, E,S to `(5,2)`, RecordTrace valve `(5,3)`. RecordTrace accepts same/adjacent visible records or mechanisms using M1 contact/occlusion. Reach `(4,4)` via `(5,3)` and RecordTrace nursery-marker `(3,5)`, then return to `(5,2)`. The trace intentionally exercises Mera's warning and fixed published intention in the excluding family; it must survive without a mandatory cast. If the real actor-phase trace does not, adjust that family's access arrangement before accepting generation.

| Trace variant | Command continuation / assertion |
| --- | --- |
| Preserve, every family | At `(5,2)`, declareSettlement(startingMode) with recorded evidence; resolve actors/environment, return along dry route and depart. Mode/project outcome and unique milestone persist. |
| Restore, every family | At `(5,2)`, operate(historicalMode), then declareSettlement(historicalMode), resolve and return. No NPC ambient valve goal reverses it; no required Focus. |
| Share, eligible families | RecordTrace calibration `(6,2)`, return to valve contact, operate(split), declareSettlement(split). Broken-sharing rejects this mode without spending or manufacturing hardware. |
| Ice/occupant matrix | For each mode, freeze each current unit then attempt a different mode: reject unchanged. Melt it, place an actor on a destination water slot, operate: patches conserve two units and ordinary active-site exposure occurs once. |
| Independent Atlas route | In court, approach court-history/contrast-note from the row-1 walkway; record both. Combine affected-interest evidence already learned, return to refuge and depositAtlas. No living speaker, combat or new spell required. |
| Visible faction conflict | Broken-sharing court: Rootbound sentinel `(8,5)`, Hearth porter `(9,6)` and Sile `(8,3)` have compatible sight/territory. Publish their initial intentions, then paid Wait. Trace an ordinary permitted attack/protection response and finite Focus; no player aggression or offsite knowledge. |
| Everything optional lost | Dead optional speakers, zero field Focus, fragile-paper destroyed, one broken treaty and one impaired use: preserve actual loss records, record surviving ceramics, return and produce partial/Atlas chronicle. Do not clone paper or restore a dead helper. |

Also exercise stale destructive previews; death during depart; a specimen lost after the player's action; first harm versus repeated root incidents; same faction helping an aggressor against a neutral; an unseen shove; door opening after an event; exhausted helper; interrupted/uncertain save acknowledgement; retrying a reward command; unloading during an effect lifetime; an AI result arriving after cancel; replay with model deleted. These are necessary integration tests, not an instruction to rerun every unrelated factory/release suite.

## Evidence map and practical limits

- [World protocol](world-protocol.md), five extracted JSON reports and [world findings](world-findings.md) describe the actually executed reference model, seed corpus, policy comparisons and tile-manifest checks. The reference model deliberately reduces turns, actors, evidence predicates and geometry; do not transplant it as production state or describe its results as full quest/escape proofs.
- [AI results](ai-experiment-results.md) retain 44 actual model calls, raw outputs and negative findings. The exact untuned model is not qualified; an optional adapter can be implemented with the deterministic provider first.
- [W1 audit](design-audit.md) records the ten gaps that motivated the contracts; the final review distinguishes specified closure from implementation acceptance still to run.
- Existing M1 tests were re-executed with the W2 instrument batch. Their combat policy results remain reduced-arena evidence. The new world has not passed an Android/browser playthrough, model memory/battery benchmark or human enjoyment test.

The next authorized implementation task can start at step 1 without another world-building questionnaire. Selection of this new gameplay contract and later player evaluation are separate from research completion; these artifacts create neither release authority nor fabricated owner feedback.
