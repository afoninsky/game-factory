# W2 reference-model findings

The first Kubernetes test batch passed all 172 game tests, including 15 new W2
reference-model/layout tests. Kubernetes static analysis passed with no issues
after one braces-only lint correction; [verification](world-verification.json)
retains both analysis runs and the exact post-test style edit. The finite model produced zero invariant
violations and zero deterministic-replay mismatches. This supports the stated
bounded contracts; it does not qualify a production world generator or prove
player enjoyment. [Protocol](world-protocol.md) fixes the instrument and scope.

## Measured results

[Raw seed results](world-results.json) retain all 320 fixtures: 256 development
seeds, 64 holdout seeds, eight binary history families, 40 examples per family.
These are eight semantic combinations, not 320 different mechanics or the three
authored W2 histories. All 24 same-seed history pairs changed an attainable
outcome, relation or trait package. Species stayed independent of faction.

| Check | Observed result |
|---|---:|
| Same-seed report replays | 320/320 identical |
| Distinct semantic signatures | 8 |
| Paired histories with semantic differences | 24/24 |
| Executed attainable outcome traces | 800 |
| Ordinary ending traces spending zero Focus | 800/800 |
| Successful zero-Focus dry exits after those outcomes | 800/800 |
| One reward and rejected repeat completion | 800/800 |
| Initial/final invariant violations | 0 |

Separate tests rejected transfer atomically when a current unit was frozen or
a destination contained a solid/prop; an actor occupying a destination did not
block it. Split required both existing hardware and the inspected capability.
Destroying a valve did not remove the abstract dry exit. NPC help and magic
could exhaust their finite test budgets; waiting did not restore resources.

The candidate batch deliberately injected 320 invalid candidates: 80 each with
an unknown field, stale revision, invented causal event, or absent speaker.
All 320 were rejected without changing state. The deterministic fallback was
attempted and accepted in all 320 initial valid worlds. This **100% synthetic
fallback rate is a test construction**, not a prediction of model quality.

[Malformed-input results](world-malformed-results.json) add 14 explicit cases,
all atomic. Other named tests cover exact proposal replay, same-ID changed-body
collision, delayed proposal after movement, live-state fallback, destroyed
speaker/valve, exited session, invalid/contradictory trait grants, prior quest
completion, renamed repeat and alternative-ending reward farming. Memory tests
bind observations to local witnesses, reject reports the player cannot source,
and preserve sender/parent/root-witness provenance. The proof is a reduced
perception model, not the production sight/sound implementation.

## Policy comparison and negative evidence

[Raw policy results](world-policy-results.json) retain four fixed scripts on the
same 64 holdout seeds, with at most 12 actions per script.

| Policy | Completions | Both demands met | Observed both basins | Total Focus spent | Rejected actions |
|---|---:|---:|---:|---:|---:|
| Wait only | 0/64 | 0/64 | 0/64 | 0 | 0 |
| Direct historical restoration | 64/64 | 0/64 | 0/64 | 0 | 0 |
| Evidence first | 64/64 | 32/64 | 64/64 | 0 | 0 |
| Repeated magic routing | 64/64 | 0/64 | 0/64 | 192 | 64 |

Evidence-first reached shared subsistence only in the 32 fixtures containing
sharing hardware. It could not invent a sharing gate in the other 32. Direct
restoration completed the same number of reference objectives in fewer actions.
Repeated magic added resource cost and a failed cast without an outcome gain.
Waiting preserved the starting beneficiary but did not declare a settlement.

This does not establish that collecting evidence is always better, that shared
subsistence is the player's preferred ending, or that mixed spells outperform
simple tactics. Both exclusive allocations support an extra project in the
production design; the model measures demand only and omits those benefits.
It also does not simulate combat. M1's negative mixed-spell evidence remains
unchanged.

The reference completion predicate is deliberately narrower than production:
registered opportunity + physical outcome + stable dedupe. It does **not**
enforce W2's allocation record, present-mode observation and affected-interest
fact requirements, nor recheck them after an environment phase. Consequently,
the direct-policy completion count is not evidence that production should allow
an uninformed settlement. Those are required implementation integration tests.

## Authored-layout evidence

[Fixture results](world-fixture-results.json) check the separate production input
[slice fixture](slice-fixtures.json): two 12×10 sites, six actors, three authored
histories, 27 globally unique defined IDs including attached cargo and the
refuge instrument. Both identity and horizontal mirror pass bounds, occupancy,
slot conservation, reference/order, dry-route adjacency and territory/walkway
separation checks. Mirroring twice exactly reproduces the input.

Cardinal flood fill treats initial actors, solids, initial water and all four
potential basin cells as obstacles. It reaches 72 dry cells in the glasshouse
and 71 in the service court for either orientation, with ordinary contact
access to every required ceramic record and the valve. These are initial static
layout witnesses. They do not prove escape against moving inhabitants,
pursuit, hazardous casts or every later rearrangement.

## Reusable seam and implementation limits

[Reference code](../../../tool/world_research/model.dart) provides deterministic
world generation, copy-on-accept actions, atomic proposal validation, finite
physical search and exit traces. [Experiment code](../../../tool/world_research/experiment.dart)
fixes the seed/policy protocol. [Golden traces](world-golden-traces.json) retain
full proposal/action/state examples for left restoration (seed 0), sharing
(seed 1), and right restoration (seed 6), proving restore is history-relative.

Generation here uses `seed % 8` plus independent integer species rotation. It is
not W2's portable stream/hash generator, content-pack validator or placement
attempt/fallback machinery. Replay checks canonical sorted JSON for the same
accepted inputs and commands; no production save deserializer, interrupted
write, inference runtime or concurrent thread was executed.

The three test actors and 3/2 Focus budgets are synthetic. Canonical species
names probe faction independence without importing their actual bodies. The
reference `concord` outcome maps to production `share`. Local `site` means a
waypoint inside one loaded glasshouse. Inspection, helper actions and completion
use simplified immediate timing. Runtime memories are bounded by the experiment
horizon, not production eviction. The full six-actor cycle, delayed learning,
finite projects, Atlas line, warning grace, sight/sound geometry, refuge recovery,
unloaded-site persistence, model proposal preparation boundary and all UI remain
implementation acceptance work in the owner contract.
