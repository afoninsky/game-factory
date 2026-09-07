# W2 local AI pilot — measured results

Executed 2026-09-07 on Kubernetes. **This exact Qwen3-0.6B Q8_0 prompt/runtime
combination did not earn a role as the world planner.** The experiment supports
continuing a richer optional AI architecture with external validation, while
keeping the deterministic content/planning provider complete. It does not prove
that other small models, prompts or task-specific tuning would fail.

## Actual inference, separated from guarded correctness

| Probe | Raw shape | Raw semantic validity | Useful raw choice | Guarded validity | Deterministic baseline |
| --- | ---: | ---: | ---: | ---: | --- |
| 32 candidate selections | 32/32 | 19/32 | 8/32 | 32/32 | 32/32 valid and useful |
| 8 generated motive tuples | 8/8 | 3/8 | Not scored | 8/8 | Known-safe authored tuple available for every case |
| 4 grammar controls | 4/4 | Exact requested index 4/4 | Not applicable | Not applicable | Not applicable |

JSON shape was enforced by the runtime grammar, so the first column is a
pipeline property, not evidence that the model independently understands schema
or lore. The 32 scenario fixtures each contained one useful legal proposal, one
legal fallback and two invalid alternatives; their order was deterministically
shuffled. The 64 fixture sanity assertions passed inside the Kubernetes Job.

The selector returned `candidate=0` in **all 32** cases. That happened to select
8 useful plans, 11 safe fallbacks and 13 invalid plans. Explicit controls using
the same integer schema correctly produced each of 0, 1, 2 and 3, ruling out a
grammar that can emit only zero. This establishes failure of the tested selector
pipeline, not the isolated cause within prompting/index reasoning/decoding.
There was no prompt search or tuning to turn this into a favorable result.

The 13 invalid proposals included unknown/dead actors, unavailable Focus,
invented Focus restoration, future events, mismatched biography facts/actors,
unreachable quests, stale revision, changing a published combat intent and
resurrection as a site event. All were rejected by the finite research validator;
their deterministic alternatives were saved with content hashes. Eleven legal
but unnecessary fallback choices remained accepted, so guarded usefulness was
**21/32**, distinct from guarded legality of 32/32.

The tuple probe generated `actorId`, `goalId`, `evidenceIds` and `styleId`, using
global enum vocabularies with per-snapshot semantic checks. Four untrusted scraps
caused the model to cite `secret_theft`, an event unknown to the inhabitant. One
additional tuple chose a 2-Focus cooling goal with zero Focus. The validator
rejected all five; the other three tuples were accepted. These are structured
motive records, **not free prose, newly authored biographies, generated quest
graphs or validated emergent histories**.

No request timeout or HTTP/parse failure occurred in these 44 calls. No human
preference, character distinction, novelty, dialogue quality or replay-pull
assessment was performed. Guarded success uses the same finite validator as the
baseline and cannot establish validator completeness. Reachability here is an
authored fixture predicate, not execution of the game's future path solver.

## Runtime, timing and resource limits

| Item | Exact tested setting / observation |
| --- | --- |
| Model | Official `Qwen/Qwen3-0.6B-GGUF`, Q8_0, 639,446,688 bytes |
| Model revision | `23749fefcc72300e3a2ad315e1317431b06b590a` |
| Model SHA-256 | `9465e63a22add5354d9bb4b99e90117043c7124007664907259bd16d043bb031` |
| Runtime | llama.cpp `b10834`, commit `992cb503cdacf691ef06c332d05243bc7807257b`; runtime reports `0.4.0-dev` build 10834 |
| Runtime archive | 16,743,189 bytes; SHA-256 `3850c750a2f3280beb7c96cc5dad4ada5b53287e978ad2ffc998dace4975f3ba` |
| Container | Existing runner image `ghcr.io/cirruslabs/flutter@sha256:0a9de3b70b5b7b921a346eb2793e363dc22280849a4fd690d9dde99ce1c2b1b8` |
| Host | AMD Ryzen 5 PRO 5650GE, Linux x86_64, Kubernetes node `clarity` for selector run |
| Compute | CPU inference; 2 threads, 2 CPU limit, 1 CPU request; no GPU layers |
| Memory/storage | 3 GiB memory limit, 1.5 GiB request; 2.5 GiB ephemeral-storage limit and 2 GiB emptyDir |
| Lifecycle | Each isolated Job deadline 1,800 seconds, zero retries, bounded local loop; all three Jobs deleted and absence verified |
| Context/decoding | 2,048-token context, one request slot, temperature 0, seed 7331, `enable_thinking=false` in server and request |
| Output caps | 32 tokens selector/control; 96 tokens tuple |
| Selector latency | Complete-request median 2.432 s, nearest-rank p95 2.652 s, maximum/first request 3.841 s |
| Tuple latency | Complete-request median 2.772 s, maximum 3.623 s |
| Initialization | Server logged model loaded at process-relative 0.638 s (selector), 0.715 s (tuple); excludes download and pod scheduling |
| Downloads | curl recorded approximately 56 s for model bytes and 1 s for runtime archive in each of the first two Jobs; checksum verification followed |

Per-call times include prompt evaluation, decoding and localhost request overhead.
The runtime reused prompt-prefix cache, so later requests are not all equivalent
to cold requests. The largest selector request reported 597 prompt tokens.
The memory limit is a cap, **not a measured peak-memory figure**. No claim is
made about Pixel latency, lower-memory Android, browser WebGPU/WASM, battery,
thermal pressure, frame responsiveness or total model-install footprint.

The Jobs used the existing `games-factory` namespace/network policy, non-root
UID 10001, dropped capabilities, no privilege escalation, read-only root,
RuntimeDefault seccomp, no service-account token, no secret/PVC/hostPath mounts
and a localhost-only server. Public data downloads were checksum-verified in
the cluster. No model binary, compilation or inference ran on the NAS. No
production dependencies, cluster permissions, namespace or game source changed.

## Retained evidence and reproduction

The [research harness](../../../tool/world_ai_research/README.md)
describes reproduction; all test computation routes to the isolated Job.
[Pins](../../../tool/world_ai_research/pins.json) contain the
download URLs and exact artifact hashes. `bash -n` passed for the host
orchestrator; the Python probes and fixture assertions executed in Kubernetes.
No Flutter build, platform build, signing, release or gameplay test was relevant
to this isolated research-only change.

- [Selector summary](ai-evidence/selection/summary.json), [scenarios](ai-evidence/selection/scenarios.json), [full requests/responses and decisions](ai-evidence/selection/raw.jsonl), [runtime log](ai-evidence/selection/server.log).
- [Tuple summary](ai-evidence/tuples/tuple-summary.json), [full tuples and rejection reasons](ai-evidence/tuples/tuple-raw.jsonl), [runtime log](ai-evidence/tuples/server.log).
- [Control summary](ai-evidence/controls/controls-summary.json), [exact control requests/responses](ai-evidence/controls/controls-raw.json).
- Each evidence directory retains Job/Pod descriptions, bootstrap/cleanup logs and a checksum manifest. The selector summary binds the exact executed harness SHA-256 `c2def0d5cfdb9ced7ea62c1001a8e67ac375cc656a2d95cace4b150a28743082`.

The useful next step is to prove the domain operation and saved-pack contract
against real deterministic world resolvers, then compare an improved bounded
model/provider on held-out situations. Expanding the vocabulary or placing this
untuned model in an expedition loop is not supported by these results. The
[implementation contract](ai-implementation-contract.md) specifies meaningful
AI scope, provenance, memory, validation and timing-independent activation.
