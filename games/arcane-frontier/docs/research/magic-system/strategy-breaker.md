# Independent Strategy Breaker — magic M1

2026-09-06. Read-only adversarial review of `/tmp/arcane-magic-system.md` (SHA-256 `42c69cc640ed415451b59c3c50db70b3f6825280ffac23c10e712669d914f1ba`), the Rule Breaker report, protocol, research model and first test output. No design, model, test or product repairs were made by this pass. Findings describe the **initial 1,152-trial experiment**, before the editor began adding a movement-only baseline; subsequent repairs and new runs need separate dispositions. Manual traces are deductions from the inspected rules/code, not additional executed trials.

## SB1 — P1: The initial results do not demonstrate a reward for combining spells

Evidence: `simulated-microarena`, first `MAGIC_REPORT` in `/tmp/arcane-magic-tests.log`; `Arena.utility`, `select`, `experiment`.

| Prepared kit | Repeat Sear victories / 64 | Greedy1 / 64 | Adaptive2 / 64 | Adaptive2 spell use across 64 trials |
| --- | ---: | ---: | ---: | --- |
| Sear / Impulse / Aegis | 55 | 51 | 51 | Sear 213; Aegis 128; Impulse 4 |
| Sear / Smoulder / Cool | 55 | 49 | 52 | Sear 173; Smoulder 0; Cool 0 |
| Sear / Sigil / Burst | 55 | 21 | 47 | Sear 91; Sigil 32; Burst 57 |

The more adaptive policy wins fewer encounters than repeated Sear in every kit. All 52 victories for the second adaptive kit use Sear alone. Its higher retained resources or HP may be useful, but cannot establish a benefit from spell combinations it never performs. Four Impulses across the first kit do not establish meaningful control diversity either. The large improvement from 21 to 47 victories in the third kit establishes sensitivity to search depth and this heuristic, not superiority to the strongest simple baseline.

The repeat-Sear policy already reads current state and simulates one-step consequences for targeting and movement. It is not a blind spam policy. Conversely, the same heuristic and search depth can change decisions independently of a larger spell vocabulary. An adaptive Sear-only comparator is absent from the initial experiment, so vocabulary benefit is not isolated.

The specialist repeated-spell policies are particularly weak representations of competence: repeating Smoulder refreshes instead of applying once and retreating; repeating Sigil replaces the existing pending trap. Manual trace: hero `(0,1)`, foe `(3,1)`; cycle 1 place Sigil `(1,1)`, foe moves to `(2,1)`, sigil arms for cycle 2; cycle 2 replace that sigil at `(1,1)`, delaying its arming to cycle 3; foe enters during cycle 2 and receives no payload. Continuing to place elsewhere removes it again. Their weak results cannot reject DoT/trap tactics themselves.

**Consequence:** retain the negative/inconclusive result. Do not claim that the tested recipe catalogue meets the draft's mixed-solution acceptance criterion or that these combat victories prove rewarding research. This report supplies no numeric tuning.

## SB2 — P1: Monster casting in the instrument violates the proposed shared resource contract

Evidence: `agent-reviewed`, `Arena.step` intention selection and beam execution. The model commits `beam` whenever a caster has a clear ray, without checking remaining casts. Execution only does damage when its separately stored count is below three. Once spent, a caster continues committing an inert beam instead of using the draft's stated movement/retreat/mundane fallback.

Legal four-cycle manual trace on empty terrain: hero `(0,1)`, 6 HP/12 Focus; one caster `(3,1)`, at least 2 HP, zero spent beams.

| Cycle | Player action | Result | Danger / freedom / research |
| --- | --- | --- | --- |
| 1 | Aegis | Focus 10; beam consumes 2 of pool 3; hero remains at 6 HP; spent 1. | Stationary defense works; no discovery or damage dealt. |
| 2 | Wait | Beam uses remaining protection 1 and removes 1 HP; spent 2. | Hero has 5 HP, free action next cycle. |
| 3 | Wait | Third beam removes 2 HP; spent 3. | Hero has 3 HP. |
| 4 onward | Wait | Beam is selected but emits nothing; HP and resources remain constant through the horizon. | Caster becomes permanently harmless while sightline and distance stay unchanged. No progression reward. |

A second discrepancy is the placement of payment: `s.hero == promise.at` and a surviving clear ray are prerequisites for incrementing the spent count. A valid committed beam that misses because the hero moves costs no enemy resource. Player spell costs are paid before payload resolution. Consequently, neither enemy depletion nor shared miss accounting has been tested faithfully.

This does not invalidate the exposure-cost arithmetic or unrelated lifecycle tests. It does invalidate interpreting the initial caster scenarios as proof of the proposed finite-Focus monster behavior.

## SB3 — P2: Safe movement is a strong missing baseline; idle defeat is insufficient

Evidence: `agent-reviewed` manual trace and observed oscillation in initial seed 10060. All initial idle trials die, but that proves only that standing still loses against approach-and-attack foes. The draft intentionally permits earned easy escapes; the question is whether the instrument distinguishes that outcome from spell-mediated success.

Manual fixed-policy trace, no terrain hazards: hero `(0,0)`, foe `(1,1)`, arbitrary positive HP. Alternate hero positions `(0,1)` and `(0,0)` without reading HP, Focus, enemy intention or damage values:

| Cycle | Hero action | Foe's precommitted response | Result |
| --- | --- | --- | --- |
| 1 | Move to `(0,1)` | Move toward old hero cell via `(0,1)`; its destination is now occupied. | Foe stays `(1,1)`; no damage, cost or research. |
| 2 | Move to `(0,0)` | Strike old hero cell `(0,1)`. | Strike misses; no damage, cost or research. |
| 3 | Move to `(0,1)` | Same blocked move as cycle 1. | Entire spatial/resource state repeats. |
| 4 | Move to `(0,0)` | Same missed strike as cycle 2. | Safe loop continues until the instrument's artificial horizon. |

This is a reachable local safe loop, not proof of universal survival against every generated board. The actual initial seed 10060 traces also contain long two-cell oscillation: the second kit's adaptive policy reaches the horizon at 6 HP after only one Sear, while repeat Sear finishes in 6 cycles at 4 HP/8 Focus. Movement, time, HP and victory are competing objectives; a scalar utility and win count cannot resolve their value for a research expedition.

Missing initial attacks include movement-only, fixed safe oscillation, maximize HP, maximize retained Focus, highest immediate damage, and a same-depth one-spell policy. Initial repeat policies use utility-based target choice, so they do not substitute for first-legal-target or fixed-context targeting checks. The editor's later addition of `move-only` is outside this first-report finding.

## SB4 — P2: Refuge attrition and research deduplication remain unmodeled, with unresolved strategic boundaries

Evidence: `proposed-unmodeled`. The instrument contains no refuge, persistent sites, knowledge ledger, milestones or research outcomes. Its seven initial research tests cover pricing, combat lifecycle and policy execution. No test proves protocol question 5 or the acceptance claim about free health/Focus/research loops.

The draft deliberately restores player HP and Focus at refuge while preserving enemy resources and consumed site state. Conditional manual trace for a reachable safe retreat near a persistent, stationary melee guardian: cycle 1 Sear lowers a 12-HP guardian to 10 and hero HP from 6 to 5; cycle 2 retreat invalidates its committed strike; refuge return restores the hero to 6 HP/12 Focus; revisit the unchanged 10-HP guardian and repeat. Six visits defeat it with a single recipe and no discovery between visits. This is **not duplicate reward farming**: the guardian or objective can pay once. It is monotonic encounter attrition and potentially repetitive travel. Whether it is acceptable low-risk research play or a boring preferred method requires an expedition objective and an explicit disposition; the microarena has neither. The trace assumes a reachable safe retreat, so it does not prove all sites can be solved this way.

The discovery key includes `ruleRevision`, while mastery asks for distinct applicable discoveries. A law observed under revision 1 and again after a balance-only revision 2 obtains a different raw key. Without a specified migration/reward identity rule, the text does not establish whether those observations can count twice toward the same mastery requirement. Stable objective IDs and a separate once-only milestone ledger could constrain this, but their actual behavior is unspecified and absent from the instrument.

Claims supported on paper are narrower: changing only entity names cannot change the stated discovery key; repeated ticks and empty-floor spam are explicitly ineligible. Claims about implemented reset, migration, defeat, reward and refill behavior are not yet supported.

## SB5 — P2: The resolver tests exercise legal policies, not invalid-command invariants

Evidence: `agent-reviewed`, `Arena.actions`, `Arena.step`, test `waiting and protection cannot create focus or free damage`.

`actions` filters unaffordable actions, but `step` accepts any `Action`, subtracts its cost, and directly applies its coordinates. The ward test deliberately stops after six casts at zero Focus. A seventh Aegis against its 100-HP adjacent foe would set Focus to −2 and grant another full pool; a further one reaches −4. An arbitrary move can similarly write an off-board position. These are manual API counterexamples, not exploits available to the current policy selector, and do not imply the logged legal trials went negative.

Thus “all trial Focus values are nonnegative” verifies the selector's behavior. It does not prove the draft's command-validation contract, stale-command rejection, atomic payment or preview/resolver parity. Keep those future implementation requirements separate from the bounded lifecycle evidence.

## Pass disposition

Within the modeled legal action set, no infinite positive Focus/health conversion, stackable ward pool, repeated consumed-trap payload or indefinitely additive same-family burn was found. Finite Focus bounds repeated control and protection. Those are useful safeguards, not a proof of satisfying progression or combat diversity. The strongest surviving warning is that repeated Heat already performs very well, while the proposed system's distinctive value—experimentation, protected objectives, discoveries and revisiting a persistent world—is largely outside the current instrument. A research sandbox should be evaluated on those outcomes before accepting or rejecting its catalogue from combat efficiency alone.


## Editor follow-up against final evidence

The following is the editor's disposition, not an independent re-review. The original findings remain unchanged above.

| Finding | Final disposition |
| --- | --- |
| SB1 | Negative/inconclusive combination result retained. Added same-depth Sear-only and maintain-once baselines; selected a smaller initial catalogue and world-purpose acceptance cases. No general combat superiority claim. |
| SB2 | Instrument repaired: actual finite Focus, paid valid missed beams, movement/strike fallback when exhausted. Dedicated regression test and final 1,728-trial run pass. |
| SB3 | Added movement-only baseline: all 64 seeds end at full HP; six win through hazards. Evasion is permitted and rewards no elapsed-turn progress; sufficient enemy challenge is not established. |
| SB4 | Stable semantic reward keys exclude entity identity and rule revision; tested duplicate/practice/objective handling in an isolated ledger. Refuge attrition is explicitly permitted and remains a pacing risk requiring expedition play. Actual campaign persistence/migration are not modeled. |
| SB5 | Model rejects illegal geometry and unaffordable casts before changing caller state; dedicated regression fixture passes. Prepared-kit authorization, stale commands and full production transaction parity remain implementation acceptance cases. |

The bounded Rule Breaker follow-up reviewed an earlier revision of the repaired proposal. Subsequent editor additions specified casting alterations, refuge-attrition disposition, bounded catalogue counts and the explicit legacy price comparison; these additions are proposed, unmodeled, and were not independently re-reviewed. `knowledge-receipt.json` identifies the final canonical bodies; `verification.json` binds the tested model and raw results. Do not treat a review of the earlier body as approval of every later paragraph.
