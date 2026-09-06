# Independent Rule Breaker — magic design M1

Date: 2026-09-06. Scope: definitions, ordering, geometry, accounting and extension seams only. This is a failure report, not a revised design or a balance certification.

Reviewed `/tmp/arcane-magic-system.md`, SHA-256 `42c69cc640ed415451b59c3c50db70b3f6825280ffac23c10e712669d914f1ba`; compared the ordered resolver at repository commit `bd582247f24e569e60525e6578e31c112c380189`. The traces below are manual counterexamples to specification completeness. M1 is not implemented, so no claim is made that these are reproduced production bugs. Knowledge/score remains unchanged throughout unless explicitly mentioned; the draft provides no ordinary combat score.

## RB1 — P1: Environment packets do not have a complete simultaneous-resolution rule

Source headings: **Shared effect lifecycle and ordering**, **Deliveries and type changes**, **Material laws and combinations**.

The draft specifies maximum heat from Burning and terrain fire, followed by other damage families, but Sear Field supplies a third heat source. It does not say whether that contribution joins the heat maximum, adds to that maximum, or gets a separate damage event. This changes resistance, Wet consumption and Aegis depletion. Simultaneous Cool Field transformation/cleansing versus an already due Burning/fire contribution is also unordered. “Gather all contributions” does not define whether a contribution is gathered before or after a material/condition-removal packet in the same phase.

Three-cycle trace, using supported eventual fields and no weakness/resistance:

| Cycle | State and action | Changed variables and divergent result | Danger, freedom and score |
| --- | --- | --- | --- |
| 1 | An actor has 8 HP on a burning tile. Burning 1 and a Sear Field pulse 1 are both due at the next environment phase. It waits. | At the next phase, `max(Burning 1, terrain 1) + Field 1` produces 2 damage, while one maximum across simultaneous heat produces 1. HP becomes 6 or 7. | Same action, location and resources; danger already differs by 1 HP. No knowledge reward. |
| 2 | A Cool Field pulse is also due on that tile; the actor waits again. | A transition-first reading clears fire/Burning before contribution gathering; a gather-first reading retains their scheduled damage. The actor can take 0, 1 or 2 heat depending on the two independent ordering choices. | Whether remaining in the cooled cell is safe cannot be predicted from the current ledger. No position or score change. |
| 3 | The actor departs or spends a heal/shield according to its remaining HP. | Identical saved source state and commands now require different resource decisions or produce different survival results. | The ambiguity affects both safety and attainable future actions, not presentation alone. |

The existing resolver explicitly processes occupant terrain damage before fire spread; adding environment spell packets requires a similarly complete order. This finding does not choose an order or assert that either damage convention is intrinsically unbalanced.

## RB2 — P1: Movement friction and entry-trigger payloads lack a contract for an action already in progress

Source headings: **Effects: compact domains with reusable operations**, **Deliveries and type changes**, **Shared effect lifecycle and ordering**.

Rime requires two consecutive move commitments, but the existing game also has a multi-cell `charge`. The draft does not define whether charge counts as a movement commitment, how a partially completed charge interacts with a newly entered Rime Sigil, or which remaining movement/strike segments survive a nonlethal trap payload. Impulse consumes the current opportunity, but an opportunity may already be executing. “Trap damage does not replay the entering action” excludes one failure without defining the continuation.

Three-cycle trace:

| Cycle | State and action | Changed variables and divergent result | Danger, freedom and score |
| --- | --- | --- | --- |
| 1 | Hero at `(1,1)` places a Rime Sigil at `(1,0)`. A charger at `(0,0)` finishes windup and publishes an eastward path through `(1,0)`, `(2,0)`, `(3,0)`. | Sigil arms after the cycle; Focus is paid once. | A visible trap occupies the route without blocking it. No reward or damage. |
| 2 | Hero waits; charger enters the sigil cell during charge. | Sigil is consumed and Rime is applied. The text permits disagreement over stopping at `(1,0)`, finishing at `(3,0)` and delaying only a later move, or treating the current charge as the first of two commitments. | Position and the threat from any terminal strike differ. An Impulse Sigil instead exposes whether the old path may continue after forced movement. |
| 3 | Hero chooses a route based on the published outcome; charger has a new opportunity. | A retained partial charge, an ordinary recovery, and a delayed ordinary move are materially different next states. | The safe cells and ability to escape differ despite one entry and one paid trap. No score is involved. |

Implementation comparison: `ordered_cycle.dart` checks a charge's path cells and then writes the final destination in one assignment; it does not currently emit intermediate entry events. The future rules cannot obtain trap correctness merely by adding an endpoint hook. This is a migration hazard, not a claim that the legacy resolver presently supports traps incorrectly.

## RB3 — P2: A target's nonstacking Aegis pool and caster-owned instances can disagree

Source headings: **Resources and power accounting**, **Shared effect lifecycle and ordering**, **Effects: compact domains with reusable operations**.

Each caster has one maintained instance, while protection pools do not stack and a replacement starts a new paid pool. The draft does not define which instance survives when a different caster protects the same target, whether the previous caster's slot is released, or how later Sever/caster loss addresses the replaced instance. The packet metadata lists source and lineage, but does not resolve this ownership rule.

Four-cycle trace (two friendly or neutral casters and one actor target):

| Cycle | State and action | Changed variables and divergent result | Danger, freedom and score |
| --- | --- | --- | --- |
| 1 | Caster A places Aegis I on actor X. | A pays 2 Focus, owns one maintained instance; X has protection 3. | X has finite protection; no score. |
| 1, later response | Caster B places Aegis III on X. | B pays its cost; X now has pool 5 under the replacement clause. Whether A's instance remains alive and whether A's slot is occupied are unstated. | Visible pool can be identical while ownership state differs. |
| 2 | A dismisses its old instance or is defeated. | If removal is target-pool based, X can lose B's paid protection. If instance based, B's protection survives, but the draft still does not say whether A had an instance to dismiss. | Future damage and A's maintenance availability differ. No reward. |
| 3 | X takes damage or another caster targets the listed instance with Sever. | Damage absorption and the set of selectable valid Sever targets depend on the missing replacement rule. | Identical apparent shielding permits different legal actions and survival. |

The same ownership question extends to future item-hosted effects with separately declared resource payers and slot owners. The report does not prescribe whether replacement terminates, suppresses or refuses the older instance.

## RB4 — P2: Selected-center geometry is not uniquely computable

Source heading: **Deliveries and type changes**.

Burst allows a visible center “within three cells”; Field says a fixed center within three cells and the same diamond, without explicitly inheriting the visibility clause. No distance metric is named for either. This is material in the current codebase: `Cell.distance` is Manhattan distance, while `gridRange` is Chebyshev distance; both are existing conventions. “Same five-cell diamond” defines local footprint, not necessarily the caster-to-center path.

Three-cycle trace:

| Cycle | State and action | Changed variables and divergent result | Danger, freedom and score |
| --- | --- | --- | --- |
| 1 | Hero at `(0,0)` aims Sear Burst at visible `(2,2)` in open ground. | Chebyshev range is 2 and accepts for 6 Focus; Manhattan range is 4 and rejects for no cost. | Different resources and damage result from the same command. No discovery assumed. |
| 2 | Hero instead aims a Sear Field behind a wall at a center only two cells away. | Literal Field wording admits the center; inheriting Burst visibility rejects it. Local neighbor contact cannot decide whether the center was legal. | A wall may or may not protect actors and specimens; available attack space differs. |
| 3 | Hero acts according to the saved field marker or retained Focus. | A field pulse exists in one interpretation and never exists in the other. | Different future danger persists for the remaining lifecycle. |

This is a validity/preview divergence, independent of whether short diagonal range is desirable.

## RB5 — P2: Worst-case exposure claims exceed the declared target-cardinality contract

Source headings: **Resources and power accounting**, **Deliveries and type changes**, **Extension contract and deliberate exclusions**.

The compiler promises worst-case exposure including objects, but the formula multiplies payload by eligible cells. The draft never states a maximum number of eligible damage/condition recipients per cell, nor whether an actor and carried living specimen receive separate payloads. It explicitly supports carried specimens, objects and later summons/item hosts, and says every eligible entity in the footprint is affected. Counting cells alone proves an exposure ceiling only if content admission also bounds recipients in each cell. This is an extension-contract gap; it does not establish a current multi-actor overlap bug.

Three-cycle trace using the draft's carried living specimen capability:

| Cycle | State and action | Changed variables and divergent result | Danger, freedom and score |
| --- | --- | --- | --- |
| 1 | An actor carries a living specimen in one cell. The player inspects Sear Touch I. | Formula reports 1 Focus from one cell × 2 damage. The text does not decide whether the specimen is a second eligible living actor/body, an independently damaged object, or protected by carriage. | Predicted collateral and total exposure are unknown. No score. |
| 2 | Sear Touch hits that cell. | One-recipient interpretation applies 2 total direct damage. Separate eligible actor/specimen interpretation applies 4 for the same Focus. | Specimen survival and research-objective availability can diverge. |
| 3 | Future content adds another carried eligible entity or an item-hosted effect in the same cell. | Geometry and price remain identical while total affected entities may increase; no declared admission rule rejects this. | Claimed compiler worst-case bounds no longer follow from the available schema. |

The open question is recipient eligibility/cardinality and its relationship to the budget. Environment material consequences may intentionally exceed paid direct damage, but that is a separate question from how many entities receive the same direct payload.

## Pass boundaries

No design repair was made. No strategic dominance conclusion or numerical retuning is supplied. The strongest existing safeguards—finite Focus, one maintained instance, consumed-before-payload traps, nonstacking same-family DoT, saved tick scheduling, no per-cast research rewards and start-board displacement—exclude several obvious infinite loops on paper. That does not resolve the five contract ambiguities above or certify the later implementation.

## Editor revision disposition

Rechecked only RB1–RB5 against revised M1, SHA-256 `4c8f65fd7412f03f2544344b609469dedf834904dce0d3f2e8de4d4f99daaece`, on 2026-09-06. The historical findings above remain as evidence of the initial pass.

| Finding | Disposition | Basis |
| --- | --- | --- |
| RB1 | Resolved in specification | Phase-start scheduling, ordered material/cleansing packets, surviving DoT/terrain calculation, a maximum across all thermal contributions including Fields, and damage-before-spread now choose one outcome for the reported trace. |
| RB2 | Resolved in specification | Every traversed cell emits and completes its entry event; nonlethal damage permits continuation, while death/new Rime/secondary displacement terminates remaining movement and strike segments. Delayed charge commits to the same declared path twice. |
| RB3 | Resolved in specification | Aegis replacement terminates the prior target instance, releases its owner's slot, and guards subsequent removal by instance ID. |
| RB4 | Resolved in specification | Burst and Field explicitly use Chebyshev range and visible centers; shared supercover visibility includes corner flanks and rejects solid centers. |
| RB5 | Resolved in specification | A cell has one direct HP recipient; contained objects do not duplicate an actor hit; support explicitly selects the specimen instead. Future multiple-recipient carriers require a priced recipient cap. |

No remaining major defect was found within these five reported traces. This closes the bounded specification review only. Ordered-resolver implementation, fixtures, replay and preview parity remain unverified because M1 gameplay has not been implemented; in particular, existing charge resolution still requires the described entry-event migration.
