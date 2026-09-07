# Magic M1 evidence

Current owner-facing [magic rules](../../design/magic-system.md) and [development status](../../design/continuation.md) locate the sole editable bodies in Obsidian. This directory retains the dated M1 experiment evidence; its protocol and review reports are historical inputs, not competing current rules.

- [Protocol](protocol.md): baseline, questions, policy/seed limits and execution boundary.
- [Pricing results](pricing-results.json): exhaustive 540-case additive-versus-exposure counterexample.
- [Final policy results](policy-results.json): 1,728 trials, full traces, per-policy metrics, seeds 10000–10063.
- [Initial instrument results](policy-results-initial-instrument.json): retained 1,152-trial experiment before caster/payment repairs and stronger baselines.
- [Paired witness](paired-witnesses.json): mixed strategy succeeds where repeated Sear fails on the same seed; not a universal superiority claim.
- [Archive search](archive-results.json): tiny exhaustive noncombat route proof.
- [Rule Breaker](rule-breaker.md), [Strategy Breaker](strategy-breaker.md): independent failure reports; Rule Breaker includes follow-up specification disposition.
- [Implementation handoff](implementation-handoff.md): affected production seams and acceptance cases.
- `verification.json`: checked source/result identities and commands. Logs are retained here for the final checks; original runner logs also remain in `.gf/runs/`.

## Reproduce

From the bound game worktree:

```sh
./tool/gf test arcane-frontier
./tool/gf analyze arcane-frontier
```

These route to Kubernetes. The public `test` command has no file selector. The recorded M1 batch included 145 existing game tests plus 12 research tests; later additions change the current suite count. The research model is plain Dart under `games/arcane-frontier/tool/magic_research/`; the isolated tests are under `test/research/`. Output marker lines `PRICING_REPORT`, `MAGIC_REPORT` and `ARCHIVE_REPORT` contain complete JSON. `extract_results.py` extracts them from a retained log without running a model on the NAS.

The model does not implement the full proposal. In particular, it lacks eight-direction corners, full field/DoT families, cross-caster wards, charge-entry events, generated quests, production saves and player behaviour. Cardinal arena results never establish parity with the live Flutter/Flame game. Separate focused tests exercise causal discovery keys and a data-only material extension. The existing product test pass establishes that the research-only additions did not fail those baseline tests; it does not qualify new magic in the product.

## Interpretation

The formal exposure ceiling applies only to paid direct/scheduled damage under its stated recipient bound. Mixed play did not beat repeated Sear generally. The strongest combination-kit policy preserves more health while taking longer/spending more Focus; some fixtures favour it, others favour the specialist. Movement-only can survive the simple pursuers; safe survival awards no research and is not itself a failure in this sandbox. Human comprehension, fun, long-term interest and session pacing remain unknown.

Do not copy this research model into production or replace old game saves with its state. Implementation starts from the existing game resolver and the selected future contract.
