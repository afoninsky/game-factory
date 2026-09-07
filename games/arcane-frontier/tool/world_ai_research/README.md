# W2 local AI research probe

Research-only standard-library Python plus pinned public llama.cpp/GGUF data.
No production game imports, dependencies, SDKs or gameplay integration.

Run from the linked game worktree. Execution is an isolated ephemeral Job in the
existing `games-factory` namespace; it uses the existing runner image and network
policy. It does not lease/mutate normal runner pods or mount their caches.

```bash
bash games/arcane-frontier/tool/world_ai_research/run-kubernetes.sh \
  "$PWD/games/arcane-frontier/docs/research/world-w2/ai-evidence/selection-new-run"

WORLD_AI_PROBE=tuples \
bash games/arcane-frontier/tool/world_ai_research/run-kubernetes.sh \
  "$PWD/games/arcane-frontier/docs/research/world-w2/ai-evidence/tuples-new-run"

WORLD_AI_PROBE=controls \
bash games/arcane-frontier/tool/world_ai_research/run-kubernetes.sh \
  "$PWD/games/arcane-frontier/docs/research/world-w2/ai-evidence/controls-new-run"
```

Use a new evidence directory for each execution. Each Job downloads roughly
656 MB of checksum-pinned public model/runtime data; none is copied to the NAS.
No model token or paid API is used. A Job is limited to 2 CPUs, 3 GiB RAM,
2.5 GiB ephemeral storage and 1,800 seconds, with read-only root, non-root UID,
no capabilities/service-account token, emptyDir-only storage and localhost HTTP.
The script cleans up its own Job on exit. It does not create a namespace or
change cluster permissions. Review `pins.json` before any future pin update.

`experiment.py` runs 32 shuffled candidate-choice scenarios and fixture sanity
checks. `tuples.py` generates eight four-field motive/memory tuples. `controls.py`
checks that the same integer schema can emit requested indices 0–3. Requests use
greedy decoding, seed 7331, non-thinking template, one slot and a 2,048-token
context. Selector/control output caps are 32 tokens; tuples use 96.

The model grammar constrains syntax. The research validator separately checks
only the finite modeled semantic rules. Never import it as the production world
validator: it assumes authored candidate object shape and has no real game
reachability solver. Template baseline and model guard share that validator;
guarded success is not proof of validator completeness.

See [the measured results](../../docs/research/world-w2/ai-experiment-results.md)
and [the implementation contract](../../docs/research/world-w2/ai-implementation-contract.md)
for measurements, limitations and the proposed production boundary.
Actual inference on the cluster does not establish Android,
browser, battery, thermal, replay integration, prose fidelity or human preference.
