# W2 bounded world emulation protocol

This directory records an isolated, pure-Dart reference model, executable checks,
raw results and implementation constraints. It does not implement production
world gameplay. High-level owner decisions remain in the vault. Version:
`world-w2-2026-09-07-v1`.

## Fixed questions and stopping rule

1. Can causal histories produce semantic changes in topology, faction relations,
   trait packages, reactions and attainable quest resolutions?
2. Does every eligible resolution remain attainable by ordinary zero-Focus
   valve interaction, with a dry zero-Focus exit from every graph waypoint?
3. Can malformed, delayed, replayed or renamed proposals mutate resources,
   partially apply traits, invent provenance, or duplicate a resolution reward?
4. Do perceptions originate with actual witnesses, with reports retaining their
   source and original witness rather than becoming direct observations?
5. What state differences follow from four fixed policies under identical
   seeds? No player preference, fun, combat balance or replay-pull inference.

Run the first distinguishing Kubernetes test/analyze batch, repair failures,
and stop after verified reference-model coverage. No build, signing, Play,
release-state mutation, dependency addition or production gameplay change.

## Predeclared seed and policy design

Development seeds `0..255`; holdout seeds `4096..4159`. There are eight explicit
families: split hardware preserved/destroyed × treaty present/absent × oath
kept/broken. These are combinatorial probes, not the three authored production histories.
This is 32 development and eight holdout examples per family.
Seed also rotates species independently of factions. These 320 fixtures are
**eight semantic families**, not 320 unique worlds. Holdout checks are generator
coverage, not an independent sample of human behavior or a tuned model test.
Every seed repeats with identical output. At seeds 0, 8, 24, 64, 128, 248, 4096,
4152, hold seed/species constant and change one history dimension to produce
24 paired witnesses. Compare attainable resolutions, relations and traits;
label changes do not count.

On each seed, enumerate finite physical outcomes, execute a shortest ordinary
witness trace, complete once, attempt duplicate completion, and exit with zero
Focus. Inject one deterministic malformed candidate per seed: extra resource
field, stale revision, invented history event, or absent speaker. Report
rejections, atomicity, fallback attempts, acceptance and reason counts separately.
The synthetic candidate failure rate does not estimate any future model's rate.

Four fixed policies on 64 holdout seeds, at most 12 actions each:

- `waitOnly`: twelve waits; no implicit completion or resource restoration.
- `directValve`: walk to valve, restore the historical beneficiary, explicitly resolve.
- `evidenceFirst`: inspect both basins, inspect split inscription when present,
  choose concord if eligible or restore otherwise, explicitly resolve.
- `repeatMagicRoute`: alternate left/right magic until Focus is exhausted,
  attempt a rejected fourth cast, resolve the current restore outcome.

Record objective state, explicit completion/reward, Focus, accepted/rejected
moves, observed basins, provenance violations, and exact action traces. The
magic policy is a wasteful resource-use control, **not a combat/offense proxy**.

## Exact finite vocabulary

Factions: `custodians`, `rootbound`, `hearth`. Species: `human`, `ceramic-sentinel`,
`ash-bark-warden`; species never determines a faction relation. Relations are
`hostile`, `neutral`, `allied`, symmetric and explicit. Broken oath overrides
prior treaty between Rootbound and Hearth; Custodians stay neutral to both.
The three synthetic test actors are not the production six-person manifest.
Actors: `iri` (Rootbound, nursery), `bran` (Hearth, hearth), `sile` (Custodians,
valve). Trait IDs: `waterwise`, `patient`, `volatile`, `oathbound`, `mercenary`;
each has an exclusive axis, a finite effect definition and source-history ID.
Species rotates independently of family under a fixed seed.

History IDs `h0..h8`: spring found → channel built → split hardware fate;
channel built → treaty → oath outcome; hardware fate → water training;
oath outcome → Iri's temperament; treaty → Bran's loyalty; hardware fate and
oath outcome → dry nursery problem. Every parent must precede its child.

All graph waypoints (`entrance`, `valve`, `nursery`, `hearth`) belong to the same
loaded glasshouse. `site` in the reference classes means a local waypoint;
it is not a simulation site/load boundary. Dry links are entrance↔valve,
valve↔nursery and valve↔hearth. These edges abstract physical access; they do
not prove the full map's tile navigation or eight-way corner rules.

Two conserved water units occupy exactly two slots:

| Mode | Nursery slots | Hearth slots | Resolution |
|---|---:|---:|---|
| `leftOnly` | 2 | 0 | restore or preserve by history |
| `split` | 1 | 1 | `concord` |
| `rightOnly` | 0 | 2 | restore or preserve by history |

The oath-broken probe starts left; other probes start right. Historical mode
is the opposite exclusive mode. `restore` means historical mode and `preserve`
means starting mode. Reference `concord` maps to production `share`.

Each basin needs one unit for subsistence. This model records allocation only;
it does not simulate finite project output or grant seedbank/drying rewards.
Split requires preserved hardware and the inspected inscription. Ordinary
`route` consumes one accepted action and zero Focus. `magicRoute` costs one
Focus for a single branch, two for split. Transfers fail before mutation if any
current wet slot is frozen or any desired slot contains a solid/prop; actor
occupancy alone does not block transfer. No general fluid simulation exists.

Phases: `exploring` → `resolved` → `exited`, or `exploring` → `exited`.
Resolution is permanent for this causal problem even if water is later rerouted.
Live `resolved` sessions retain physical controls; `exited` rejects actions.
Actions: `move:<waypoint>`, `exit`, `inspect:valve`, `route:<mode>`,
`magicRoute:<mode>`, `observe:<basin>`, `report:<actor>:<fact>`,
`askHelp:sile:<single-branch-mode>`, `complete:<outcome>`, `wait`.
`destroy:<actor-or-valve>` is a lifecycle fault injection, not a proposed UI
control. No spontaneous waiting regeneration exists. Player Focus is 0..3;
each NPC Focus is 0..2; helper routing consumes the helper's Focus.

## Proposal seam and attribution

`World.generate(seed, family?)`, `World.apply(WorldAction)`,
`World.validateAndCommit(Object?)`, `World.proposeOrFallback(Object?)`,
`reachableOutcomes(World)` and `dryExitTrace(World)` are reusable Dart entrypoints.
Copy-on-accept transitions return a reason. Rejection returns the identical
world; no grant is committed until all fields and all grants pass validation.

Strict proposal fields: `id`, `baseRevision`, `problemId`, `speakerId`,
`objectId`, `sourceEventIds`, `intent`, `traitGrants`, `label`. Unknown fields
are rejected. The proposal may register a quest intent and history-supported
finite trait package. It cannot grant Focus, create topology, change relations,
resolve a quest or award a reward. Its referenced speaker/object must be alive.
The source includes the actual `h8` causal problem and every grant's event.
A proposal's speaker reference does not grant that speaker perception of the
source history or authorize dialogue that asserts it; memory remains separate.

Exact replay checks proposal ID and canonical contents before stale revision.
It returns the previous committed result without any mutation. Same ID with
changed contents is a collision. A different ID at an old revision is stale.
Completion and reward dedupe use `supply-dispute:<seed>:resolved`, independent
of request display text or resolution name. Any satisfied eligible alternative
can resolve the same dispute once. A new request after completion is rejected.

Fallback is deterministic and passes the same validator against current state;
it cannot rescue a destroyed target or completed/exited dispute. Runtime facts
carry exact local witnesses. `seen` binds the actual witness; `reported` binds
the reporting actor, parent memory and original witness. Old observations stay
historical facts and are not automatically reclassified as current knowledge.

## Execution and extraction

Use `./tool/gf test arcane-frontier` and `./tool/gf analyze arcane-frontier`;
the public test command has no file filter. Both execute in Kubernetes. Host
`dart format` and JSON extraction are orchestration only. Extract retained raw
JSON from `WORLD_REPORT`, `WORLD_POLICY_REPORT`, `WORLD_MALFORMED_REPORT` and
`WORLD_GOLDEN_REPORT` and `WORLD_FIXTURE_REPORT` markers using `world-extract.py`.

Unmodeled: production serialization/reload, actual concurrent threads,
model inference or latency, tile geometry, combat, service-court simulation,
unloaded-site scheduling, memory eviction, rendering, accessibility and humans.
The model commits inspection and helper/settlement immediately; it does not
emulate production deferred learning, published intentions or the six-actor
ordered cycle. Its 3/2 Focus limits are deliberately small test budgets.

Async tests model delayed proposals by advancing the authoritative revision.
No result here proves retention, replay enjoyment or a shippable W2 world.
