# Combat and progression implementation seam

The active [B1 contract](../design/sustainable-combat.md) owns combat recovery,
Research Levels and characteristics. [M1](../design/magic-system.md) owns spell
compilation/effects; [W2](../design/world-implementation-contract.md) owns commands,
world consequences and persistence. Their current bodies incorporate the selected
rules. Historical research instruments and existing training saves keep their
original versions.

This handoff identifies integration responsibilities. It does not introduce a
second numerical rules table or claim the new gameplay is implemented.

| Owner | Required integration | Distinguishing evidence |
| --- | --- | --- |
| World reducer | Contact and Channel commands; initialize per-actor whole-cycle harm/displacement accounting before actor actions; settle executed recovery once after environment | Player/NPC pre- and post-opportunity harm, absorbed damage, successful/blocked displacement, cancellation, death and full-capacity cases |
| Effect ownership | Channel commitment ends exactly the executing actor's maintained instance; received protection remains | Owned/received/reciprocal ward cases, expiry, third threats and exact preview/result agreement |
| Inhabitant selector | Explicit profile Channel capability and B1 useful-action/risk/emergency rules within existing permission tiers | No hidden kit/queued input, published recovery persists, ordinary depleted actions, porter has no invented attack |
| Research domain | Pinned award/content schedule, semantic award groups, source-bound fixed receipts, knowledge/application history, level and point allocation | Known versus unseen terminal outcomes, delayed evidence, alternative endings, event collisions, relabeling, training/new-world exclusion and repeated replay |
| Session | Save full world/research/resource result before acknowledgement; allocate/reallocate through a durable refuge transaction | No repeated gain/award after uncertain writes, no upgrade/respec refill, historical-save separation |
| Input and UI | Actions outside prepared recipes, actual capped recovery preview/result, bounded safe recovery queue, causal XP feedback and reachable level display | Stop batching on harm/danger/pause, no resumed queue, paid RecordTrace versus free browsing, touch/semantic parity |
| Content admission | Offered depleted continuation, fixed familiar/later encounters, finite XP budget and useful characteristic choices | Actual sustained battles, viable no-damage kits, fair protected-objective deadlines, paired base/upgraded builds and peaceful/combat progression routes |

The plain-Dart research models in `tool/sustain_research/` are isolated
instruments, not production modules to transplant. Their 17 independent tests
and direct tests document exact counterexamples and accounting checks. The
[executed findings](../research/sustainable-combat/refinement-findings.md) retain
the rejected alternatives and limits: the broad sweep did not qualify sustained
fighting, demanding protection or leveled builds.

Implement and verify through the shared production reducer and ordinary save
pipeline. Reuse the existing Flutter/Flame source for Android/browser. Human
comprehension, satisfying rewards and voluntary continuation require observed
play; passing model tests cannot close those questions.
