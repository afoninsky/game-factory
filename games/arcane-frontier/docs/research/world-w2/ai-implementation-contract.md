# W2 optional local planning — technical research contract

Research dated 2026-09-07. This is an implementation seam and experiment report,
not gameplay integration, a model-distribution decision or a change to M1.
The canonical [world rules](../../design/world-implementation-contract.md) and
[inhabitant behavior](../../design/inhabitant-simulation-contract.md) take
precedence over the wider research vocabulary below. The deterministic provider
is the initial default; the tested local model is unqualified.

## Proposed authority split

Allow a local model to propose meaningful content: generation-time biographies,
local event variants and quest structures; later, high-level inhabitant motives
and optional situated dialogue. Keep the complete game, tactical controller,
event resolver, observations, rewards and legal world generation available with
the deterministic provider alone. Model absence, cancellation or deletion must
not break an expedition or a saved accepted plan.

The model selects or assembles **registered domain operations**. It cannot add
magic laws, executable scripts, arbitrary field mutations, hidden resources,
unregistered actor powers, resurrection, mandatory unreachable objectives or
reward identities. A typed proposal can be consequential without giving the
model authority to decide whether its proposal is legal.

| Proposal type | Permitted variation | Deterministic admission obligations |
| --- | --- | --- |
| Biography facts | Role, relationship and witnessed-event tuples using approved vocabularies; at world creation, a bounded prehistory DAG | IDs from the canonical participant pool, compatible life dates/body/faction, event ordering, causal roles, no invented participant/allegation/hidden fact and no contradiction with committed history; cross-references resolved before commitment |
| Local events | Registered event template, eligible actors/site, bounded input-resource allocation and outcome branch | Habitat and M1 compatibility, finite source resources, population cap, causal prerequisites, no invented route/actor, bounded reaction graph |
| Quest variants | Motive, registered problem/stage patterns and links to local facts | Prerequisite graph is acyclic and satisfiable, modeled two approaches and zero-Focus exit, stable discovery reward deduplication, explicit failure/abandon resolution; no canonical observation awarded by prose |
| Motive plans | Goal, target role/site, witnessed evidence, bounded horizon, termination condition | Alive actor, known evidence, finite Focus and possessions, compatible faction obligations, reachable target, no changes to already published combat intents |
| Situated dialogue | Claim IDs, uncertainty stance, short optional expression/style | Claim scope limited to known facts; authoritative actionable facts rendered from validated atoms; unrestricted prose cannot be certified fully truthful by JSON validation |

The future adapter should expose `propose(snapshot, vocabulary, budget)` and
return data. The deterministic owner exposes `validate(proposal, snapshot)` and
`commit(validatedBundle, expectedBasisHash)`. A model does not call the game
resolver or choose arbitrary filesystem/network tools. Use a bounded registered
operation catalog, not a general scripting language.

Each bundle carries schema/rules revision, world and planning-epoch IDs,
snapshot basis hash, proposal ID, model artifact and runtime fingerprints,
prompt/vocabulary hashes, bounded operations, evidence IDs and expiry boundary.
Validate shape, references, semantic predicates, budgets and modeled reachability;
then recheck the basis hash and atomically write the accepted bundle plus its
content hash. Partial output never mutates state. Preserve the original rejected
proposal and reason in bounded diagnostic evidence; a replay uses the accepted
bundle, not the model, runtime seed or wall-clock completion time.

## Activation without command-timing dependence

**W2 boundary:** freeze generation-time proposals into the pack before world
creation. A runtime bundle may be adopted only by an explicit safe-refuge
preparation command naming a ready bundle and its preview revision. Runtime
adoption is disabled in the initial implementation until model/device acceptance
tests pass. Merely finishing combat, opening Inspect, waiting, resuming the app
or making the next move is not an AI activation boundary. Other peaceful-hub
boundaries are future candidates, outside the current W2 slice.

At most one async request may prepare a staged candidate at that explicit refuge
boundary, from the eligible actor's evidence view; completion never applies it.
The normal depart/continue/preparation action keeps the committed bundle or
deterministic default. A command explicitly adopting the ready bundle records
its hash as a planning input before play continues. Cancelling or leaving keeps
the existing input; a consumed request is never resubmitted on reload. A timeout
cannot silently choose a different plan. This describes the optional W2 command
contract, not an implemented extra confirmation screen.

One bundle contains up to three existing goals per eligible inhabitant and one
eligible quest binding, with supporting event IDs. Adoption appends inert
planning input: it cannot move actors, spend resources, settle a quest, mutate an
unloaded site or overwrite saved intentions. On return, the site's first ordinary
cycle preserves its saved intentions; new noncombat planning input becomes
eligible only afterwards. The bundle persists until its goal completes/becomes
invalid or a later explicit preparation boundary. Ambient routines and model
bundles cannot request a valve allocation reversal. Those finite manipulations
remain ordinary agreed actions under the W2 world and inhabitant contracts.

Consequently, equal seed, rules revision, initial accepted pack, recorded pack
commits and gameplay commands give equal canonical state regardless of model
latency, hardware, interruption or availability. Different committed pack hashes
are explicit different content inputs. Claiming equality from seed and raw
gameplay commands alone while also allowing semantic AI changes would be false.

High-level motive plans can influence a later encounter's purpose, peaceful
activity or selection among existing compatible goals. Their tactical execution is
the W2 deterministic selector over the actor's permitted knowledge view. It receives neither
queued player input nor a future action stream. Once intent is published, the
M1 player → stable surviving-enemy order → environment cycle remains immutable.
Every eventual action rechecks legality and pays shared M1 costs. New observations
may deterministically terminate an invalid plan; they do not start per-turn LLM
retargeting. A bounded deterministic alternative is available immediately.

## Bounded memory and setting consistency

Canonical history is an append-only fact/event record with stable IDs. Individual
memory is a knowledge view: event ID, observed/heard provenance, time/epoch,
confidence and the actor's relation to the event. An actor who did not observe an
event cannot acquire it because the narrator or another NPC knows it. Reported
rumors remain marked as reports; inferred beliefs do not become canonical facts.

For an experimental prompt projection, select at most eight recent observations,
four durable relationship facts and four goal-relevant older records per actor
in deterministic order. This limits prompt extraction, not canonical storage:
W2 retains eight episodic memories, up to 64 durable facts and 32 relationship/
report causes per actor. Omitted prompt records remain in that storage. A lossy prose
summary is a retrieval aid, never evidence that overwrites the source facts.
Relationships, obligations and relevant unresolved events outrank incidental
repeated observations. Deduplicate by event ID; no reward or lore growth from
repeated summaries. Carry provenance IDs through every compacted record.

For W2's six-person initial manifest, the model selects compatible repair/duty
packages and existing goal/quest bindings; it cannot invent a new participant,
statistic, faction membership, treaty, reward or retroactive event. Larger
biography/event/quest compositions in the table remain future content-capacity
candidates until separately qualified against the same typed domain operations.

Use separate prompt envelopes for generation, motive selection and dialogue.
The runtime pilot used a 2,048-token context; it does not establish that larger
world biographies fit or remain coherent. A later device test should establish
the smallest working envelope, not equate weight bytes with peak RAM. No online
weight training, unbounded reflection loop or always-running resident model is
required for this proposal.

## Unachieved model and device acceptance limits

Qualify each exact model/runtime artifact before enabling its optional profile:

- All guarded adversarial invariant cases pass; no invented canonical fact.
- At least 90% useful legal raw choices on 100 held-out structured cases and
  at least 60% preference in 40 blinded paired story/motive cases against the
  deterministic provider. Guarded fallback success alone cannot qualify a model.
- No blocked turn or lost input, published intention or save; cancellation within
  250 ms and p95 complete optional output within 5 seconds.
- Peak-memory admission reserves the measured base game plus 30% headroom under
  the tested device budget. Disable the profile on devices that fail admission.

Record exact devices/artifacts, download and installed bytes, cold load,
first-token and complete-output p50/p95, fallback rate, peak process/GPU memory,
frame responsiveness and battery/thermal change over a repeated 20-minute session.
Include the configured Pixel, a lower-memory Android device, desktop and Android
browsers, and a browser without usable WebGPU. Exercise clean-cache/offline,
eviction, suspension and save/reload. Emulator results do not establish phone
thermal behavior. The 44-call CPU pilot meets none of these qualification claims.

## Optional packaging and failure contract

Investigate a native llama.cpp/GGUF adapter for Android and a WebLLM worker with
an MLC export for browser use. These are evaluation routes, not installed
production dependencies or a selected shipping runtime. Android and browser may
share upstream weights but require different binaries. Record upstream revision,
tokenizer/chat template, conversion commit, quantization, runtime build, source/
license notices and artifact checksums. A different export/runtime needs its own
compatibility test; do not promise universal model support or equal generated
text across devices. Accepted saved inputs provide replay independence.

A qualified profile starts off. Before download, show verified package bytes,
storage needs, source/license and the online setup/offline inference distinction.
Use pinned data assets; provide progress, cancel, retry and delete. Check the
checksum before atomic activation; keep partial downloads separate and preserve
the previous active version until replacement succeeds. Never automatically
redownload on a metered connection. No cloud account or service is required.

Browser offline setup must cache app/runtime as well as weights. Quota, eviction
and denied persistent storage remain normal fallback paths. Missing WebGPU,
failed allocation, corrupt cache, cancellation, background suspension and thermal
or battery pressure select deterministic output immediately. Cancel when the
request's context closes, release idle model memory and suspend optional work
under pressure. Neither a spinner nor a failed cache may block a promised game
action. Deleting a model retains accepted world/plan bytes and ordinary play.

These are retained implementation acceptance defaults, not achieved benchmarks.
Recheck upstream runtime support and model terms when selecting an artifact.

## Evidence that motivates the contract

The CONAN quest-generation work constructs plans from explicit world facts and
character motivations. It supports representing a quest as a grounded action
structure instead of treating descriptive text as executable truth. Its result
does not prove this game's quest quality. [CONAN primary paper](https://arxiv.org/abs/1808.06217).

Generative Agents used memory retrieval, reflection and planning to produce
believable behavior in a 25-agent social sandbox, with ablation evidence for
those components. It motivates persistent personal context, but does not establish
mobile resource budgets or M1-compliant tactical play; our bounded factual memory
is a design adaptation. [Generative Agents primary paper](https://arxiv.org/abs/2304.03442).

LLM-Modulo separates model suggestions from external model-based critics and
soundness checks. This is the relevant architectural precedent; its position
claims should not be read as a measured universal statement about every present
model. Guarantees remain limited to the external model and checks actually
implemented. [LLM-Modulo primary paper](https://arxiv.org/html/2402.01817v2).

llama.cpp can derive a grammar from a subset of JSON Schema and constrain
syntactic output. Its documentation warns that some schema features are
unsupported and that the schema does not automatically teach the expected
structure to the model. A valid object cannot prove valid lore or a reachable
quest. [Pinned grammar documentation](https://raw.githubusercontent.com/ggml-org/llama.cpp/992cb503cdacf691ef06c332d05243bc7807257b/grammars/README.md).

The publisher's Qwen3-0.6B card documents the explicit non-thinking chat-template
switch. The official GGUF repository provides an Apache-2.0 Q8_0 artifact, which
we chose for publisher provenance and simple runtime support. This experiment
does not compare Q4, Qwen3.5-0.8B, tuned models or larger models.
[Model card](https://huggingface.co/Qwen/Qwen3-0.6B),
[official GGUF repository](https://huggingface.co/Qwen/Qwen3-0.6B-GGUF).

## Implementation handoff and stopping point

Implement the deterministic proposal algebra, knowledge projection, semantic
validator, saved pack activation and fallback first. Qualify stale completion,
cancel/reload, history conflict, duplicate reward, population/resource budgets,
unreachable quest, unknown actor/evidence and published-intent rejection with
actual game resolvers before integrating a local runtime.

Keep richer AI as a later optional profile until it beats the deterministic
provider in blinded meaningful-variation/usefulness assessment while respecting
those invariants. The current narrow pilot is insufficient for adopting this
exact model; see [the measured result](ai-experiment-results.md). No production
dependency, Android binding, browser adapter, model download UI, new cloud
service or gameplay change is authorized by this research artifact.
