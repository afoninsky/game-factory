# Turn model: six Arcane Frontier encounters

Independent design analysis, 6 September 2026. This compares inspected production rules with an explicitly proposed alternative. **No game code was changed and no scenarios or tests were run for this report.** Results below are deductions from the resolver; existing tests are corroborating source, not a claimed new test run.

## Recommendation

Prefer **B: the player acts, living enemies execute their already announced actions individually, then the environment advances once** for the requested mobile-first magic adventure. Keep one action per creature, meaningful windups and recovery, and Force interruption. The first comparison preserves all published intentions, including ordinary movement and melee; it does not give enemies fresh reactive decisions after seeing the player action. It makes a targeted spell's immediate result and a killed enemy's inability to retaliate understandable without a direction-heavy explanation layer. Experimentation can come from materials, geometry, resource economy and monster behavior.

This choice gives up some strong simultaneous puzzles and requires balance changes. It is not a free presentation improvement: the current 4-HP boar can be killed with two Heat Touch casts before its charge in B. A is the stronger choice if the intended core experience is specifically *predict the next shared instant and arrange simultaneous outcomes*. That experience can be excellent, but it needs reliable enemy intent presentation and teaching the order of effects. Merely removing its direction displays would not make the rules simpler.

Do not add a speed scheduler now. First compare A and B using the same small encounters and a comprehensible interface, then select the rule. Implementation history is not a reason to keep A.

## Exact models compared

**A — current implementation.** One valid player action spends one world step. Creature intentions are already chosen from the preceding state. Force displaces and cancels successfully moved creatures first. Hero/creature movement resolves against the start-state graph; conflicting claims stop both. Heat/Cold affect the fixed footprint after movement. Creature attacks then add their committed damage even if Heat will kill their source. Hazards add damage; old fire spreads and fire lifetimes advance. All accumulated damage and deaths apply near the end. Gates recompute after movement/spells and again after deaths; their opening does not make a previously closed route traversable during that step. AI chooses the next intentions at the end.

**B — counterfactual design rule for this report.** One round is exactly:

1. Resolve one valid player action completely: pay its cost, move or cast, apply direct damage/death and terrain/prop changes, and immediately recompute gates. A killed enemy has no later response. Spell footprints still obey geometry and range; selection does not grant homing or change direction/range rules by itself.
2. Each surviving enemy gets at most one response, in a stable persisted encounter order. It executes its **already published intention**, validating that announced movement destination, strike cell or attack lane against the updated board. It does not choose a replacement action or retarget after the player acts. A blocked or now-empty announced action consumes its response opportunity; an announced Wait stays Wait even if a route just opened. A normal response is either a move or a strike, not both. Windup occupies one response, release a later response, and recovery one further response. **All next intentions are chosen only at the next player-ready boundary**, after the environment pulse. Fresh reactive ordinary AI is a separate future comparison, not part of B here.
3. Successful Force makes that enemy skip this round's response. A boar/sentinel also has its normal recovery response on the next round. Blocked Force costs focus and does not cancel anything. Props remain magic-movable, with no free physical push.
4. Recompute gates and resolve **one** environment pulse for all remaining actors, not one pulse per enemy: water/fire cause 1 HP damage to occupants; samples burn; only fire present at round start spreads one cell; directly ignited fire ages from 3 to 2, and spread-created fire starts at 3 and is dangerous next round. Apply environment deaths and gate cleanup, then return control. No wait regeneration and no focus refunds for ineffectual but valid casts.

Environmental hazards stay an end-of-round pulse in this B proposal. A creature whose already announced movement takes it off newly created fire before the pulse avoids that pulse; a stationary creature cannot invent a fresh escape response. Force's skipped response therefore differs from simply casting Heat on the ground. Moving off a hazard before the pulse avoids its damage. This timing must be taught and tested consistently.

**C — optional future scheduler.** Actors have due times and action durations; process earliest due actor, with environmental events on their own fixed clock. Equal speed and equal durations provide little beyond B. Different speeds could support haste, slow casts, heavy attacks and interruptions, but require another player-visible timing model and careful environmental clocks. No C numerical outcome is claimed here because speed/duration/tie rules have not been selected.

Defaults in all examples: hero 6 HP, focus 12, ordinary creature 3 HP unless stated; Heat deals 2 direct damage, Touch costs 1 focus, Line costs 2 focus and reaches up to three cells; water/fire pulse causes 1 damage. Moves and Wait cost one action and no focus. Coordinates specify cells, not interface arrows. Unlisted cells are walls where a corridor is specified; no hidden enemies or samples participate.

## 1. Moving construct versus Heat

Setup: straight ground cells `(0,0)` through `(2,0)`. Hero at `(0,0)`, construct at `(1,0)`, 3 HP, next scripted move east into `(2,0)`. Player casts Heat Touch at `(1,0)`.

| A: current shared step | B: proposed individual responses |
| --- | --- |
| Construct moves to `(2,0)` first. Heat impacts now-empty `(1,0)`. Construct retains **3 HP**; hero 6 HP; focus **11**. | Heat first hits the present construct for 2. Surviving construct then moves to `(2,0)` with **1 HP**; hero 6 HP; focus **11**. |

A rewards predicting the destination rather than selecting the visible creature. B rewards selecting a reachable target and clearly shows cause then response. This is the most direct conflict between current timing and the requested less explicit targeting UI. Heat Line includes both cells and deals 2 in either model at the higher cost of 2 focus.

Source: `lib/game/laboratory.dart:889–982`; existing `test/game/laboratory_test.dart:267–285` explicitly expects the Touch miss.

## 2. Lethal Heat versus a committed strike

Setup: hero `(0,0)` at **1 HP**, adjacent defender `(1,0)` at **1 HP**, ground only. Defender's current intention strikes the hero's cell. Player casts Heat Touch east.

| A | B |
| --- | --- |
| Heat contributes 2 damage, but defender's committed strike contributes 1 before damage cleanup. Both die: hero **0 HP**, defender removed, **defeat**, focus **11**. | Heat immediately kills defender. Its response is skipped. Hero remains **1 HP**, focus **11**; training remains playable. |

A creates mutual destruction and makes Force/dodging uniquely defensive even against a nearly dead enemy. B matches the ordinary expectation that killing a threat prevents its later action. Replaying current A as a sequential-looking animation would misleadingly imply a corpse attacked.

Normal-health consequence: against a stationary 3-HP adjacent defender, two Heat Touch casts cost **2 focus and 2 hero HP in A**, versus **2 focus and 1 hero HP in B**. Against the initial windup of a **4-HP boar**, two Touch casts cost **2 focus and 2 HP in A**, versus **2 focus and 0 HP in B**. Its lethal charge still resolves in A; B removes it first. This is a concrete balance issue, not speculative polish risk.

Source: `lib/game/laboratory.dart:941–947,987–1028,1093–1103`; existing `test/game/laboratory_test.dart:306–322` proves mutual defeat; boar content is 4 HP in `lib/game/content_catalog.dart` and its charge deals 2.

## 3. Force into water, with interruption

Setup: hero `(0,0)`, 4-HP boar `(1,0)` beginning its windup, water at `(2,0)`, clear dry escape cell `(2,-1)`. Player uses Force Touch east, then Wait twice.

Both A and the defined B produce this timeline:

| Player action | Position/state after the round | HP/focus |
| --- | --- | --- |
| Force Touch | Boar displaced to `(2,0)`. Its response is canceled; water damages it; it enters recovery. | Boar **3**, hero **6**, focus **11**. |
| Wait | Boar spends its recovery response in water; second water pulse. | Boar **2**, hero **6**, focus **11**. |
| Wait | Boar executes the dry escape north, announced at the preceding player-ready boundary. | Boar **2**, hero **6**, focus **11**. |

A common overclaim would be “push any monster into water and wait until dead.” That is true for the stationary 3-HP defender in the current roster: Force plus two Wait actions kills it for **1 focus**, with the hero unharmed. The boar survives and escapes after recovery; the pursuer can escape sooner. Preserve these behavior differences.

Blocked variant: hero `(1,0)`, boar `(0,0)` already committed to an eastward charge, wall `(-1,0)`. Force Touch west cannot move the boar. In both models focus becomes **11** and charge reduces hero **6 → 4 HP**. B must retain the skipped-response rule for *successful displacement only*; otherwise Force becomes either a universal stun or a weak positional effect.

Source: `lib/game/laboratory.dart:850–880,1044–1053`; `lib/game/inhabitants.dart:76–105,172–182`; existing `test/game/training_test.dart:514–532,568–591` covers defender water death and blocked/successful interruption. Boar three-round water timeline is a deduction from these rules, not an executed test.

## 4. Weighted plate and gate timing

Setup: corridor `(0,0)` through `(5,0)`. Hero at 0, stone weight at 1, plate at 2 linked to a **closed** gate at 4. A looping construct at 5 attempts west toward the gate. Player casts Force Touch east to place the stone on the plate.

| A | B |
| --- | --- |
| Construct's start-state intention cannot pass the closed gate, so it waits at **5**. Stone reaches **2** and gate opens at the end. Focus **11**. | Stone reaches **2** and gate opens immediately, but the construct preserves its announced **Wait**, staying at **5**. Focus **11**. Its next westward move can be announced only at the next player-ready boundary. |

Reverse variation: replace the weight with a crate already on the plate, gate initially open, construct at 5 ready to move into 4; player uses Heat Line, whose footprint ends at cell 3. In A, the construct moves into the gate before the crate burns, and its occupancy keeps the unweighted gate open. In B, Heat burns the crate and closes the empty gate before the construct responds, so it stays at 5. Focus becomes **10** in either model. No gate may crush an occupant in either model.

Under this B, **opening gives the same first-round actor positions as A**: the announced Wait cannot become a fresh move. Closing still changes the result because B validates the announced move against the newly closed gate. A supports simultaneous doorway races; B supports immediate physical consequences while preserving the player's knowledge of committed actions. Allowing fresh enemy decisions would make the opening result differ too, but that is explicitly outside this first comparison.

Source: `lib/game/laboratory.dart:909–920,949–960,1039,1105–1107,1168–1175`; existing gate tests `test/game/training_test.dart:473–511`. The specific construct/gate comparison is a source deduction.

## 5. Two enemies contend for one corridor cell

Setup: constructs `a` at `(0,0)` and `b` at `(2,0)`, both 3 HP. Their scripted next steps both enter `(1,0)`. Hero waits safely elsewhere. For B, explicit stable order is `a`, then `b`.

| A | B |
| --- | --- |
| Both claims conflict. Both remain at **0 and 2**. Changing actor storage order cannot pick a winner. | `a` moves first into **1**. `b` sees it occupied and remains at **2**. Reversing the declared encounter order would reverse the winner. |

No HP/focus changes. A's symmetric jam can be used to engineer a trap, but repeated conflicting intentions may stall creatures. B makes queueing more natural but introduces an order-dependent outcome that did not exist before. Order must be a persisted simulation property, not Dart map iteration, render depth or device frame timing. A future mixed turn system that reserves all enemy destinations together would be a different fourth proposal, not this B.

If three enemies are present, the water/fire clock must still advance **once**, not three times. Individual turns do not justify multiplying environmental damage by crowd size.

Source: `lib/game/laboratory.dart:923–939`; existing `test/game/laboratory_test.dart:246–263` proves the equivalent hero/construct conflict and storage-order independence. The two-construct extension follows the same actor-independent resolver branch.

## 6. Freeze a crossing; melt beneath a moving target

The hero cannot walk and cast Cold in one action in current Arcane Frontier. A comparison that describes the hero doing both is inventing a capability.

First, a simple crossing: hero at ground cell 0, water at 1, safe ground at 2. **Cold Touch, move to 1, move to 2** takes three actions, leaves hero **6 HP**, focus **11**, and ice remains safe indefinitely in both models. **Move to 1, move to 2** takes two actions, leaves hero **5 HP**, focus **12**. Choosing safety over one action and one focus remains a meaningful experiment under either clock.

Now place a scripted 3-HP construct at 2, about to move west into 1, while hero stays at 0:

| Player action / initial tile 1 | A | B |
| --- | --- | --- |
| Cold Touch / water | Construct enters water, then Cold freezes it before hazard damage: **3 HP**, final cell1 is ice, focus **11**. | Cold freezes first, construct enters ice: **3 HP**, focus **11**. Same outcome through different timing. |
| Heat Touch / ice | Construct enters ice, then Heat hits it for **2** and melts the tile; water pulse adds **1**. Construct dies. Focus **11**. | Heat hits an empty tile and melts it. Scripted construct then enters water and takes **1** at the environment pulse, surviving at **2 HP**. Focus **11**. |

This is A's strongest distinctive example: anticipating movement turns a one-focus spell into a three-damage terrain combination. B loses that particular trick but keeps preparation, flood damage, Cold rescue, and Force-driven occupation. In this first comparison, all enemies preserve already announced moves; they do not freshly avoid a route changed by this player action. Ordinary adaptive enemies can choose to avoid hazards when next intentions are published at the next player-ready boundary. The scripted construct keeps the example and subsequent behavior exact.

Source: `lib/game/laboratory.dart:941–975,1044–1053`; existing `test/game/laboratory_test.dart:287–302` covers Cold protection of an entering construct. The Heat-on-ice comparison is a deduction.

## Balance and acceptance criteria before selecting B

These are proposed comparison checks, not passed results:

- Preserve **1 focus Touch / 2 focus Line, 12 maximum focus, 2 Heat damage, 1 hazard damage, no wait regeneration** for the initial comparison so the turn-order effect is visible. Remove physical pushing in both comparison arms; do not let one arm retain free object displacement.
- **First compare the original numbers**, including the **4-HP boar**. A **5-HP boar** is an **unapproved optional follow-up candidate**, not a recommended automatic increase or a condition of choosing B. Five requires a third Heat hit and removes the automatic two-cast kill before its first charge, but also increases the all-magic focus burden. Only consider it after the unchanged-number comparison shows an actual loss of interesting decisions; compare dodge/Force/terrain solutions first. More HP alone must not substitute for interesting behavior.
- Run the six examples as deterministic scenarios under the selected contract, including reload between rounds, stable enemy order, blocked Force, no posthumous attack in B, one environment pulse regardless of enemy count, and gate occupancy. Verify preservation of every published intention: opening a route cannot upgrade Wait to Move; dodging a committed melee cell cannot make it retarget; a newly blocked move consumes the response without choosing a replacement.
- In a three-enemy exercise, compare repeated Heat, retreat-and-Heat, Force into terrain and Cold route manipulation. Record success, HP spent, focus spent and actions. A Heat strategy being viable is good; it dominating health, focus and action count across varied layouts would erase the purpose of the magic/environment system.
- Preserve known alternatives: a stationary 3-HP defender dies in water for **1 focus**; direct Heat needs **2 focus**. Pursuers leave hazards, boars require timing, sentinels have fixed lanes/friendly fire, and wardens defend bounded territory. Terrain should change the plan, not just decorate a health race.
- Require a new player to explain why the last damage or interruption happened from the animation, visible state and at most one short event line. Do not need continuous direction narration. Charge lanes still require an understandable bodily tell or temporary danger area.
- Automatic travel pauses on first newly relevant danger at an action boundary in either model. Pan, zoom, inspecting, opening menus and choosing a spell never grant enemy responses. Rejected actions/duplicate input never spend a round. Serial resolution must not require slow serial animations for every harmless creature.

All-magic interaction makes focus a stronger shared budget: moving a prop now competes with combat and route construction. Neither a new turn model nor unlimited waiting should silently replenish it. Training's existing explicit safe reset/preparation remains the way to repeat an exercise; the later expedition economy is a separate design decision.

## Why C waits

A time scheduler can add distinct fast/slow enemies and spells, but it does not intrinsically make combat more interesting. With current equal-cost actions it adds hidden initiative and save state without adding a choice. Once speeds differ, “I cast, then the enemy acts” becomes “this action may grant it zero, one or two turns”; Force can become a stun lock if its timing is cheap, and water/fire becomes unfair if tied to actor count instead of global time. Consider it only when a specific desired spell, status or enemy requires unequal time costs and a concise timing display can explain the consequence before the player commits.
