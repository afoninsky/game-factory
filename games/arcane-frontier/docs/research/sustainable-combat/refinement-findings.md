# Channel, XP and level refinement — executed findings

2026-09-07. The owner accepted the direction and requested independent tests to
refine rewarding, sustainable gameplay. The resulting B1 target lives in the
[canonical note](../../design/sustainable-combat.md); this file owns technical
evidence and its limits. The shipped game was not changed.

## Decisions supported by this investigation

| Consideration | Disposition | Evidence and limit |
| --- | --- | --- |
| Channel 4 clean / 0 after HP damage | Reject as the selected recovery rule | In an independently authored trapped corridor, exhaustive traversal of 1,093 state visits (including repeated states) found no progress before death from Focus 0. This is a causal counterexample, not a frequency estimate. |
| Channel 4 clean / 2 after HP damage | Select for B1 implementation qualification | A scripted route completes that same corridor in eight cycles, ending on 2 HP/1 Focus. A separate cost-3 Line opening distinguishes safe recovery from emergency recovery. |
| Steady Channel 3, independent of HP damage | Retain as a rejected alternative for this target | It completes the corridor faster, but the safe/chip opening both fund the same next-action Line. Choosing the safe-opening bonus of 4/2 is design judgment, not proof that steady 3 is generally worse. |
| Forced displacement/death cancels recovery; own maintenance ends | Retain | Independent chronology, ownership, absorbed damage, third-actor harm, pre-opportunity displacement and environment cases pass. Reciprocal team strategy is still unqualified. |
| XP for merely seeing a law | Do not add | All three schedules already give immediate Seen feedback. Extra Seen XP changes the first number, not the longest gap or the guaranteed number of advancements in its tested schedule. |
| +1 understood law / +3 resolved problem, levels 0/3/7/12 | Select; expose levels 1–3 only | Seven guaranteed budgeted XP supports two advancements; conditional content can raise the total to eight. Equal authored tapes advance at turns 18/31 rather than only 31 under 0/6/15/27. These are not human-time measurements. |
| +1 HP or +2 capacity, each purchased at most twice | Select for paired encounter qualification | Exact accounting shows distinct survival and casting breakpoints. The 8 HP/16 Focus maxima are alternative caps; the two-point pilot cannot buy both. Encounter prevalence and equal preference are unknown. |
| General battle-balance acceptance from the main sweep | Reject | Informed wins involve no casts or damage. Two families are solved just as well by straightforward movement; six chains bypass combat and recharge only in safe utility corridors. |

## What actually ran

The [predeclared protocol](refinement-protocol.md) fixed candidates, seeds,
policies, budgets, measurements and screens before output. Source corrections
before execution restored the specified HP6 and HP-before-distance ranking and
added a movement baseline. After execution, the only source correction added
16 required brace pairs; final output is identical to the first run.

Kubernetes ran the selected game's suite: **215 tests passed**, including **17
independently authored tests**. Final static analysis found no issues. Five
reports were extracted from actual test output, then summarized without running
the model on the host. [Verification](refinement-verification.json) binds runner
results, source hashes and retained logs. No new production dependency, Android
build, browser build or human play occurred.

Combat output contains 5,184 primary rows: three recovery modes × three families
× four starting Focus values × nine policies × eight development and eight
holdout seeds. Another 216 rows pair objective HP3/HP8, and six chains retain
player HP/Focus across six scenes. The 24-cycle per-scene limit reports unfinished
outcomes separately from death/objective loss. These repeated small-model trials
are not thousands of independent encounters from a playable world.

## Combat interpretation

Each holdout cell below contains 32 cases per recovery mode (eight seeds × four
starting Focus values). HP starts at 6. These counts describe one bounded policy
and one small generator per family; there is no statistical population claim.

| Family | Informed two-step | One-step greedy | Movement toward objective | What it supports |
| --- | ---: | ---: | ---: | --- |
| Melee | 32/32, mean HP6 | 32/32, mean HP6 | 32/32, mean HP6 | A reachable bypass; no demonstrated demand for deeper planning |
| Cover | 32/32, mean HP6 | 25/32 for binary/partial; 27/32 steady | 12/32, mean HP2.25 across all cases | Planning navigation through visible threats helps |
| Protected objective | 32/32, mean HP5 | 32/32, mean HP5 | 32/32, mean HP5 | This HP8 scene does not prove challenging protection decisions |

All informed holdout successes use **zero casts and zero damage**. Cover has six
Channel attempts per mode; all are unharmed, and the Focus finishes unused.
Consequently the informed results cannot compare binary versus partial damaged
recovery or establish spell-driven battle quality. An objective-first controller
correctly takes an easy route when the benchmark permits it.

The numerical screens pass: informed success exceeds 75% in every family,
starting at Focus 0 creates no success-rate decline, and the declared recovery/
stall policies do not match informed success with equal or less harm in two
families. Movement toward an objective is progress, not stalling; do not claim
that it failed the literal stall screen. The added movement diagnostic instead
rejects a stronger claim that the melee/protected scenes require deeper planning.

All 108 HP3 controls lose their objective at cycle 4, across every tested mode,
Focus and policy. This flags deadline/content sensitivity; it does not prove
every legal strategy fails, because these controls are not exhaustive search.
Lowering objective durability is not an evidence-backed way to manufacture a
fair later encounter. HP8's easy bypass likewise does not validate a demanding
encounter simply because a support actor is present.

All six chains finish on HP4/Focus12, in 55 cycles from Focus0 or 52 from
Focus12. They use no encounter casts, damage or Channel. Each chain casts five
Cool spells and recovers in explicitly safe corridors. This establishes
**bypass plus paid utility continuity without a Focus-only refuge trip**. It
does not establish six sustained fights or recovery under pressure between them.

The independent tests are more discriminating about the resource rule. In the
corridor, binary cannot fund a spell against physical resistance; partial and
steady complete the objective. In the opening test, partial safe recovery allows
the threat to be killed on cycle 2 with HP6, while the pressured route needs
cycle 3 and ends HP3. Steady kills on cycle 2 with HP6/HP5. Those opening outcomes
remain objective-unfinished: a threat kill must not be mislabeled a scene victory.
An Impulse2/Channel4 repeat also demonstrates +2 net Focus per pair without HP or
objective progress. Breathing room is allowed; it is not a completed battle.

Raw reports: [combat](refinement-results/combat-results.json),
[corridor](refinement-results/independent-corridor.json),
[opening](refinement-results/independent-opening.json),
[pre-NPC hit](refinement-results/independent-prehit.json), and the
[independent interpretation](refinement-independent-review.json).

## Progression interpretation

The real W2 content budget, not a desired level count, constrains the pilot.
Two world problems and one guaranteed contrast supply 7 XP under unchanged
awards; the optional second contrast supplies one more. Earlier thresholds use
that content more effectively without kill XP, per-cast XP or additional award
states. Level 4 at 12 XP remains hidden until future guaranteed content supports
it. Repeated familiar actions still need useful world outcomes and clear feedback.

All schedules give first feedback at authored turn 2. Current/earlier schedules
give first XP at 5, staged XP at 2; the maximum XP gap on guaranteed tapes remains
13 turns. Earlier thresholds produce two level-ups at 18/31; current and staged
give one on the guaranteed tape. Combat/peaceful tapes are deliberately identical
semantic work with different solution labels. Equality establishes reward-policy
neutrality, not the existence or pacing of those routes in a game.

Tests cover unseen completion, later verified evidence, a valid historical
terminal outcome retained after reversal, never-completed attempts, knowledge
catch-up, training exclusion, pinned world/schedule, event collision, relabeled
receipt provenance, repeated reward attempts and allocation without refills.
Independent review caught mutable schedule substitution and relabeled receipts;
both were repaired before the first execution and regression tests pass.

Capacity14 funds seven cost2 actions without a recharge; capacity12/13 does not.
HP7 survives three damage2 exposures; HP6 does not. Additional capacity offers no
action advantage in the short cost3+cost3 probe. These are exact arithmetic
distinctions. The main combat sweep uses HP6/capacity12, so it cannot qualify
leveled builds. Draw/Gentle examples are **manual law traces**, not executed
world fixtures or promises of campaign availability.

See [progression output](refinement-results/progression-results.json) and
[progression researcher interpretation](refinement-progression-review.md).

## Required next proof in the playable reducer

- Exercise actual encounters where continued battle, world work or protection
  requires meaningful magic use; compare legal ordinary, retreat, simple casting
  and informed routes. Preserve safe bypass as a valid solution where authored.
- Distinguish familiar/later challenges with the same creature stats. Validate
  the deadline from the entry state and a viable depleted route before accepting
  a fragile objective. Do not silently refit these rejected research scenes.
- Run the full Channel transaction in the real M1/W2 event pipeline, including
  simultaneous gains, saves/replay, perceived-risk NPC choices, reciprocal ally
  wards and third threats. The research model does not implement the full selector.
- Pair real HP6/7/8 and capacity12/14/16 scenes. Demonstrate when each upgrade
  changes a useful action and when it does not; test no-damage kits and utility
  commitments under the same resource rules.
- Prove both combat-oriented and peaceful routes can earn the exposed XP budget,
  and render actual knowledge, partial recovery and level feedback on phone/web.
- Observe first-time players facing depletion, recovering safely, gaining their
  first level and revisiting a familiar later foe. Record prediction accuracy,
  confusion, recovery repetition, perceived payoff and voluntary continuation.
  Do not infer those experiences from authored tapes or this model's win rate.

The bounded investigation is complete. Playable implementation and human
validation are separate, still-required evidence before calling the game balanced
or its leveling satisfying.

## Reproduction

Run from the bound Arcane Frontier worktree. Tests and analysis execute on
Kubernetes through `gf`; extraction and aggregation only read output locally.

```bash
mkdir -p .gf/evidence/arcane-frontier/sustain-refinement
./tool/gf test arcane-frontier > .gf/evidence/arcane-frontier/sustain-refinement/test-final.log 2>&1
./tool/gf analyze arcane-frontier > .gf/evidence/arcane-frontier/sustain-refinement/analyze-final.log 2>&1
python3 games/arcane-frontier/docs/research/sustainable-combat/extract_refinement.py .gf/evidence/arcane-frontier/sustain-refinement/test-final.log --output games/arcane-frontier/docs/research/sustainable-combat/refinement-results
python3 games/arcane-frontier/docs/research/sustainable-combat/summarize_refinement.py
```

Changing test output or sources requires a new verification receipt; extraction
alone does not establish test success. The old negative results remain retained.
