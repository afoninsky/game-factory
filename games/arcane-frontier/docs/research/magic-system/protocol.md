# Magic M1 research protocol and scope

Baseline: `bd58224` on local main, including prerequisite task's merged Conservatory work and worktree-retirement receipt. New linked checkout: `/home/codex/projects/games-factory-arcane-magic`, branch `codex/arcane-frontier-magic-system`, bound to `arcane-frontier`. No product implementation or release is part of this research.

The owner-facing mutable design lives in Obsidian through the repository's knowledge pointers. This directory owns executable-model assumptions, raw results, review findings and provenance only.

## Questions fixed before examining the first experiment output

1. Does additive modifier pricing bound the product of potency, targets and repeated pulses? Enumerate magnitude 1–6 × targets 1–5 × pulses 1–6 × range surcharge 0–2; retain both candidate and replacement outputs.
2. Do deterministic lifecycle rules prevent DoT refresh postponement, same-family accumulation, actor-count clock acceleration, immediate trap hits, repeated entry rewards and shield/resource loops?
3. Does observing state improve on repeated spells when all policies have the same three prepared spells, resource pool, map and foes? Compare each kit's three repeated-spell policies, idle, one-step greedy and two-step lookahead across seeds 10000–10063, horizon 20 complete cycles. Each decision enumerates the same legal set. No search over unseen seeds or random futures.
4. Are simple policies sometimes effective? Do not tune away earned straightforward victories. If the stronger policy fails to demonstrate an advantage or does not use the claimed mechanics, report inconclusive/negative evidence and do not certify game balance.
5. Do causal discovery identities block reset/name/tick farming and recognize earlier discoveries? Can a new material use an existing operator without changing the resolver?

The damage/exposure bound is a mathematical property, not encounter balance. The microarena is an isolated research model with cardinal navigation on a 7×4 board, 6 HP, 12 Focus, 1–3 enemies with 2–6 HP, visible heat resistance, finite innate ranged casts, water/fire/ice and optional fragile collateral. It intentionally omits eight-way corners, continuous animation, actual saves, full terrain fire propagation, puzzles, quests and user behaviour. Combat victory is a diagnostic outcome, not an XP reward or the game's progression objective. No claim of a complete expedition emulation is permitted.

Terrain is sampled at initialization. Both policies receive exactly the same public board. The adaptive policy's score is documented in `Arena.utility`: death and victory are dominant, then remaining HP, foe HP, resources, time, collateral and small position/condition estimates. It is not an optimal solver or a learning agent. Repeated-spell baselines use contextual targeting and sensible safe movement, rather than wasting spells into empty cells. One-step greedy is the stronger simple baseline.

The three candidate construction architectures are a curated named-spell library; unrestricted components with additive costs; and typed effect/carrier definitions with exposure accounting and one maintained instance. The independent Rule Breaker and Strategy Breaker passes selected from the minimal-rules skill challenge the third candidate; they do not redesign the already accepted core game. The full new-game candidate-generation funnel is inapplicable to this bounded subsystem.

Run via `./tool/gf test arcane-frontier` and `./tool/gf analyze arcane-frontier`; the CLI's public test command currently accepts no file filter, so it includes the existing 145 tests. These run in Kubernetes. Host formatting and evidence extraction are orchestration only. Do not run candidate, signing, Play, platform builds or runtime release qualification for this research task.

Evidence labels: `formal-bound`, `simulated-microarena`, `tested-model-lifecycle`, `production-baseline-test`, `agent-reviewed`, `proposed-unmodeled`, `human-unknown`. Claims need a label and an exact supporting artifact. Retain unsuccessful experiments and limitations instead of manufacturing a pass.
