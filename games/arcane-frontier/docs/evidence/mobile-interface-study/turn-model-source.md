# Turn ownership: source comparison and Arcane proposal

Research date: 2026-09-06. Source-only analysis; no mechanics changed. The owner
requested comparison, not adoption. The accepted simultaneous rule in the game
brief and training contract remains active pending the owner's choice.

**Recommendation to test:** an ordered fixed cycle — **player action → each
surviving enemy once → environment once → player chooses again**. It gives the
requested sense of individual turns while keeping Arcane's magic/environment
timing countable. Preserve committed enemy attacks and their warning window.
Do not introduce different actor speeds until speed manipulation is itself a
desired mechanic. This is a design inference, not evidence of greater fun.

## What Shattered Pixel Dungeon actually implements

Upstream version is **3.3.8 / 896**, commit
[`7b8b845a76fe76c6b7c031ae9e570852411f56db`](https://github.com/00-Evan/shattered-pixel-dungeon/commit/7b8b845a76fe76c6b7c031ae9e570852411f56db),
matching the Pixel's declared installed version. It is not a simple repeating
player/enemies round.

Each actor has its own logical action time. The scheduler selects the earliest
time; ties use descending category priority. At equal time the default order is
hero, environmental blobs, monsters, buffs. Same-time actors of identical
priority have no explicit stable-ID tiebreak in this selection loop; it iterates
a `HashSet`. An action adds its time cost, and actor time and ID are persisted.
The hero can stop scheduling when waiting for input. Wall-clock reading time
does not become dungeon time. [Actor time/cost/persistence](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/Actor.java#L39-L126),
[selection and pause](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/Actor.java#L244-L318),
[hero ready boundary](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L862-L881).

Movement normally costs `1 / speed()`. Hero movement speed can be modified by
equipment and abilities. Melee uses a separate attack delay, while a wand zap's
base cost is one time unit. General Slow/Chill/Speed effects scale action time
separately from movement-only speed factors. Consequently an actor may act zero,
one, or several times between another actor's actions; a long attack and a quick
move need not admit the same number of enemy actions.
[Hero movement cost](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L1830-L1867),
[hero attack delay](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L776-L804),
[general action-time scaling](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/Char.java#L1121-L1135),
[wand cost](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/items/wands/Wand.java#L80),
[wand time payment](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/items/wands/Wand.java#L539-L542).

An ordinary hunting monster evaluates its enemy when its own action runs. If
attackable, it attacks; otherwise it approaches and pays movement time. Arcane's
previously promised target cell is a different rule and should not be silently
replaced by this reactive behavior. [Monster decision](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/mobs/Mob.java#L1233-L1266),
[attack cost](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/mobs/Mob.java#L655-L680).

Environment also owns scheduled time: a blob spends one logical tick each time
it evolves. SPD does not tick the entire environment once for every monster
individually. [Blob cycle](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/blobs/Blob.java#L111-L126).

## Three rule models, plus a presentation-only option

| Model | Meaning | Potential value for Arcane | Cost and risk |
| --- | --- | --- | --- |
| Current shared step | Player submits one action against published intentions; the resolver applies explicit simultaneous phases. | Prediction, leading moving targets, engineered collisions, terrain traps and dangerous last blows have distinct uses. | The resolution order is harder to infer when all movement and effects animate together. A direct tap can miss a moving target. |
| **Ordered fixed cycle** | Player completes one action; surviving creatures each execute one committed action in a stable order; environment advances once. | Direct manipulation is easier to read. A successful spell visibly changes what later actors can do. Enemy tells and finite fire still have simple counts. | Initiative matters. Heat gains immediate-kill safety; movement conflicts change. Several existing puzzle expectations and spell comparisons need revalidation. |
| Per-actor time scheduler | The next actor is the one with the earliest due time; action costs/speed determine future order. | Valuable if haste, slow, heavy casts, nimble creatures, recovery and duration manipulation become central player choices. | Requires a readable time/initiative model, environment clocks, fractional or integer time policy, new saves, more balance cases and protection from cheap-action loops. The current six spells offer little benefit from this extra machinery. |
| Shared rules, staged animation | Keep the current resolver but show movement, magic and consequences with clearer short beats. | Can improve causal readability while retaining all accepted mechanics and puzzle solutions. | Does not implement individual turns. Must show a moving enemy leaving the spell area before impact and preserve simultaneous lethal retaliation rather than falsely suggesting player-first rules. |

Smooth travel is independent of this choice. SPD's sprite motion is a 100 ms
linear tween, separate from its actor-time costs; Arcane can use the proposed
160 ms movement presentation with any of these models. Avoid comparing an
unpolished simultaneous presentation against a polished sequential one and
attributing all preference to turn rules. [Sprite duration/setup](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/sprites/CharSprite.java#L217-L235),
[default duration](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/sprites/CharSprite.java#L72-L73).

## Exact current Arcane consequences

Baseline is `a82e34a`. References below are local source line anchors within
`games/arcane-frontier/`.

| Mechanic | Current implementation | Consequence of the recommended ordered cycle |
| --- | --- | --- |
| Heat | `lib/game/laboratory.dart:941` impacts after movement. A moving creature can leave its fixed cells; `:1093` applies accumulated damage only after attacks/hazards. | Heat hits current occupants during the player's turn. A creature killed then cannot retaliate. Leading a walking target is no longer necessary for an immediate spell; Heat becomes relatively stronger. |
| Cold | `laboratory.dart:965` freezes water/extinguishes fire after movement but before hazard damage and spread. It does not freeze actors. | Terrain changes during the player action, then actors use the changed world. Cold still has no damage or actor-skip effect. Giving it a slow/freeze status would be a separate new spell mechanic. |
| Force | `laboratory.dart:850` displaces before ordinary moves. Successful movement interrupts the affected creature; blocked Force is paid and does not interrupt. | Preserve displacement plus cancellation of that creature's pending action. Mark its one enemy opportunity as consumed/recovery; do not let it immediately select another attack. Its distinction from Heat becomes nonlethal control, range/position and trap placement, so compare those policies explicitly. |
| Enemy attacks | `laboratory.dart:987` resolves committed lanes/contact/strike targets even if lethal Heat damage is pending. `:1139` advances behavior and chooses next intentions. | Resolve each surviving enemy's promised action once. No retargeting a strike/ray after the player dodges. Preserve a full player decision between newly announced windup and attack. Removed enemies lose later actions. |
| Movement conflicts | `laboratory.dart:889` plans candidate destinations; `:923` cancels both conflicting moves/charge paths. Start blockers also matter. | Earlier actors occupy cells before later ones. The first valid move wins; a blocked committed move consumes that actor's turn without a surprise replacement action. An empty cell vacated earlier can become available later. This deliberately changes current collision puzzles. |
| Gates/plates | `laboratory.dart:1039` updates before hazards and `:1107` after hazard deaths; the next step uses changed blockers. | Evaluate plates/gates after each discrete position/object change, without crushing occupants. Later actions validate against current blockers. This is a proposed change to blocker timing and needs gate/charge corner tests. |
| Fire/water | `laboratory.dart:1044` damages occupants once, then `:1061` spreads/ages fire once per player action; newborn spread hurts on the following step. | Keep **one environmental pass per completed cycle**, regardless of enemy count. Resolve occupant damage, finite lifetime and spread in the same defined order. A newly spread flame remains harmless until the next environment pass. Fire created directly by Heat is active for the current cycle's environment pass. |
| Persistence | `lib/session.dart:153` writes the fully resolved next state before exposing it; step and revision increment once at `laboratory.dart:1150`. | Compute the full cycle deterministically, persist once at the next player-decision boundary, then animate its causal events. Reading/pan/pinch remain free. Cancelling travel cancels only later cycles; it cannot erase enemies' already committed responses. |

## Bounded defaults if the owner selects ordered cycles

- Keep one action for move, spell, pickup and Wait; current focus costs remain
  Touch 1 and Line 2. No variable action speeds, bonus turns or new statuses.
- All actors take one opportunity in a stable persisted/seeded order; use an
  explicit actor-ID tiebreak rather than collection iteration. Newly added
  actors do not act immediately in the middle of the current cycle.
- At the first comparison, preserve **all already published intentions**.
  Each enemy validates and executes its committed action against the current
  board when reached. Plan the next intentions at the following player-ready
  boundary. Moving ordinary pursuit decisions to the enemy's own turn can be
  compared later; doing both at once would obscure why outcomes changed.
- Player-first lethal damage removes the target immediately. Force that moves
  an actor consumes its pending opportunity; a blocked Force does not. A
  committed attack remains fixed in target/line, but a dead actor never acts.
- After the surviving enemy phase, advance environment once. A lethal hero
  hit ends the encounter; do not execute further hostile actions after defeat.
  The implementation contract must choose explicitly whether the already due
  environment pass finishes on defeat; use **finish that pass once** as the
  default so fire lifetime does not depend on which enemy delivered the hit.
- Keep turn presentation brief. Offscreen/no-effect waits do not need separate
  visual pauses; visible enemy actions may have short causal beats. Avoid a
  global initiative timeline until differing action speeds justify it.
- Treat this as a **rules-version change**. Do not silently load old study
  arrangements under different resolution laws. Preserve existing accepted
  study behavior or define an explicit conversion/reset boundary, with old
  discoveries and save bytes retained. Revalidate all taught claims and trap
  solutions before shipping the new law.

## Concrete comparison fixtures

These are hand-traced design predictions, not executable results or playtests.

1. **Last blow:** hero 1 HP, adjacent enemy 2 HP with a committed strike;
   cast Heat. Current rules permit both to die. Ordered player-first Heat kills
   the enemy before its turn, leaving the hero alive. This demonstrates a real
   balance change even with identical spell costs and animation.
2. **Moving target:** a creature occupies a Heat tile but has a legal move out.
   Current rules allow it to leave before impact; ordered Heat hits first. Test
   whether directness improves learning enough to justify losing anticipation.
3. **Interrupt or damage:** healthy sentinel has a committed ray. Compare Heat,
   successful Force, blocked Force and stepping out. Force must preserve a
   useful control role against a target that Heat cannot kill; repeat casting
   must remain limited by the existing finite focus pool.
4. **Trap and crowd:** one versus three creatures around fuel/water and a
   weighted gate. Fire ages/spreads exactly once per player cycle in both
   populations; sequential occupancy and gate changes produce readable causes.
5. **Threat loop:** repeated retreat, repeated Force, always-Heat, and planned
   terrain combinations on the same initial scenes. Compare paid actions,
   focus, received damage and whether different states favour different spells.
   No policy result establishes enjoyment; ask the owner to predict outcomes
   and then describe perceived fairness and interest.

Success for the comparison is not “sequential feels faster.” It is that the
owner can explain the causal outcome, wants to try more combinations, and still
finds multiple spells useful. Current simultaneous play remains a credible
choice if predicting coupled actions is the part the owner most enjoys.
