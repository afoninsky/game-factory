# Arcane Frontier: shared-step fixture walkthroughs

Date: 2026-09-05. Evidence: manual coordinate/action tracing and independent Rule Breaker/Strategy Breaker review. No game code, executable simulation, build, playtest, or balance benchmark was run. These technical fixtures support the owner-facing [design proposal locator](../../games/arcane-frontier/docs/design/design-proposal.md); they do not own a second rule set.

Contract input: `games-factory:arcane-frontier:design-proposal`, body SHA-256 `d607e7f7302e5be4f2ed21136bafad4c5b6ada1fd1c90b89f63deaf10fcb97aa`. If that contract changes, re-evaluate the affected traces. The [runtime feasibility report](arcane-frontier-runtime-feasibility.md) covers architecture separately.

## Reading the fixtures

Coordinates use x east and y south; negative coordinates in C are intentional. All unlisted cells are walls. Listed dry fuel overrides dry ground. Entrance and sample are nonblocking markers; samples are fragile, including when carried. Except the explicit D health override, use the proposal's starting values and shared-step rules. Each sample-return route includes one pickup Interact and one extraction Interact.

The three material layouts are laboratory examples, not output from a dungeon generator or evidence of generator reachability. They deliberately isolate choices. Fully visible terrain and published intentions make their causal assumptions inspectable.

## A — useful burn with a mundane alternative

- Entrance/player: (0,2). Sample: (2,2).
- Dry ground: (0,0), (1,0), (2,0), (0,1), (2,1), (0,2), (2,2), (0,3), (0,4), (1,4), (2,4), (2,3).
- Rooted fuel: (1,2). No adjacent fuel.
- Stationary defender: (1,0).
- Comparison repertoire: Heat Touch, Cold Touch, Force Touch.

| Step | Player action | Relevant result |
| --- | --- | --- |
| 1 | Heat east | Barrier becomes fire, remaining lifetime 2; focus 11; HP 6 |
| 2 | Wait | Fire remaining 1; no spreading fuel |
| 3 | Wait | Fire becomes safe spent fuel |
| 4 | Move east | Reach (1,2); defender is not adjacent |
| 5 | Move east | Reach sample cell (2,2), HP 6 |
| 6–9 | Pick up; west; west; extract | Success at entrance, focus 11, HP 6 |

Mundane route: south, south, east, east, north, north, pick up, then reverse those six moves and extract. Success in 14 steps, focus 12, HP 6. It preserves one focus at the cost of five more steps. There is no timer or hidden penalty making that route wrong.

The upper route through the defender is another alternative, not the only supposedly mundane route. Two adjacent Heat Touch casts take two committed strikes; killing does not erase the second strike. The original layout omitted the southern bypass and therefore could not establish voluntary magic preference. The revised layout corrects that omission.

## B — costly burn and timely intervention

- Entrance/player: (0,1). Sample: (2,1).
- Dry ground: (0,1), (0,2), (1,2), (2,2).
- Rooted fuel: (1,1). Walkable dry fuel: (2,1).
- No creatures. Comparison repertoire: Heat Touch, Cold Touch, Force Touch.

Ordinary route: south, east, east, north, pick up; reverse the four moves and extract. Success in 10 steps, focus 12, HP 6.

| Step | Heat followed by waiting | Heat followed by observation and intervention |
| --- | --- | --- |
| 1 | Heat east: barrier burns, remaining 2 | Same |
| 2 | Wait: barrier remaining 1; fire spreads to sample cell, newly remaining 3 | Cold Touch east: source becomes spent fuel before spreading |
| 3 | Wait: sample cell has its first active fire phase; sample destroyed, objective lost | Move east to safe spent fuel |
| 4–5 | Terminal; no further actions | Move east and pick up intact sample |
| 6–8 | — | West, west, extract: success, focus 10, HP 6 |

Heat Line east would ignite both fuel cells immediately and destroy the sample on step 1. Touch permits a rescue window; Line's larger footprint carries a different consequence. This is a local delivery distinction, not proof of balance among every form.

Known collateral should be visible before commitment. Cold does not resurrect a destroyed sample. The intervention is one viable plan, not an onboarding recipe that the player must repeat.

## C — a persistent safe crossing

- Entrance/player: (0,2). Sample: (4,2).
- Open perimeter: x=0..4 on y=0 and y=2, plus (0,1), (4,1).
- Additional dry bypass: (1,-1), (2,-1), (3,-1).
- Water overrides: (1,2), (2,2), (3,2). Other open cells are dry.
- Stationary defender: (2,0).
- Comparison repertoire: Cold Line, Heat Touch, Force Touch.

| Step | Player action | Relevant result |
| --- | --- | --- |
| 1 | Cold Line east | All three water cells become safe ice; focus 10 |
| 2–4 | Move east three times | Reach (3,2), HP 6 |
| 5–6 | East, pick up | Sample carried at (4,2) |
| 7–11 | West four times, extract | Success, HP 6, focus 10; ice persists |

Walking directly through the water reaches the sample with HP 3. Without changing the terrain, the third water tile on the return kills the player before extraction. Reaching the finding is therefore not enough to count this policy as successful.

The dry bypass is (0,1), (0,0), (1,0), (1,-1), (2,-1), (3,-1), (3,0), (4,0), (4,1), (4,2). Return along its reverse. Leaving each threatened cell on the next step evades the defender's fixed-cell strike. Completion takes 22 steps including both Interacts, HP 6, focus 12. Cold instead spends two focus to remove eleven steps of traversal.

A Heat-restricted upper route is also viable: reach (1,0), cast Heat Touch east twice, then follow the cleared perimeter. Return through that perimeter. Completion takes 20 steps, HP 4, focus 10. This policy's viability is not dominance: Cold is quicker and preserves more health at the same focus cost. If Heat Line is prepared, safe ranged attacks provide another plan that must be compared rather than omitted from future policy checks.

The added dry bypass corrects the original fixture's mandatory-magic completion. Waiting at the entrance neither makes water safe nor damages the player; it simply does not return the sample.

## D — Force versus retreat, with a changed destination

These are local combat probes, not extra sample-return levels. Measure the state after three steps or player death; removing the defender is a diagnostic outcome, not XP or a progression reward.

Water variant: dry cells (-1,0), (0,0), (1,0); water (2,0). Player starts (0,0) with HP 1 and focus 12. Defender starts (1,0), HP 3, with its strike at (0,0) published. Prepare Force Touch, Heat Line, Cold Line.

| Step | Force plan | Retreat and ranged Heat |
| --- | --- | --- |
| 1 | Force east moves defender to water, cancels its strike; defender HP 2, focus 11 | Move west to (-1,0); strike at vacated (0,0) misses; focus 12 |
| 2 | Wait: defender HP 1 from water; its intent is Wait at distance 2 | Heat Line east: defender HP 1; focus 10 |
| 3 | Wait: defender dies from water | Heat Line east: defender dies; focus 8 |

Both plans preserve player HP 1 and remove the threat in three steps. Force saves three focus. The water kill is an intended strong situational result of displacement plus terrain.

Wall variant: replace (2,0) with a wall; keep all other conditions. Force fails to displace, so it does not interrupt: the committed strike kills the player on step 1. Retreat followed by two Heat Lines still succeeds with HP 1 and focus 8. The wall stops the Line after the defender's cell, so the target remains reachable.

The paired cases show a local reason to read the destination. They do not force a unique solution in the water case or establish that players enjoy the rule. Independent strategy review checked both alternatives and the wall variant.

## Additional distinguishing probes

| Probe | Explicit setup and expected result |
| --- | --- |
| Same empty destination | Player at (0,0), walker at (2,0), empty dry (1,0). Both commit to (1,0): both stay, but one world step passes |
| Occupied-cell swap | Adjacent actors attempt each other's starting cells: those moves are initially illegal; a rejected player move does not advance the walker script |
| Heat and movement | Player (0,0), walker (1,0) commits east to empty (2,0). Heat Touch east misses after movement; Heat Line east includes both cells and still hits at (2,0) |
| Cold at water entry | Player (0,0), walker (2,0) commits west into water (1,0). Cold Touch east freezes that cell before hazard damage; walker remains unharmed |
| Mutual lethal damage | Player HP 1 at (0,0), defender HP 2 at (1,0), committed Strike west. Heat Touch east kills defender but player also dies |
| Force Line, separated targets | Dry cells (0,0)..(3,0), water (4,0); player at 0, defenders at 1 and 3. Force Line east moves them to 2 and 4; adjacent strike cancels, second defender takes water damage |
| Force Line, packed targets | Player at 0, defenders at 1 and 2; dry cell 3. Same Line cannot push first defender into initially occupied 2, but moves the second to 3. First defender retains its strike; there is no chain push |
| Carried sample exposure | Entrance (0,0), sample on dry (1,0), walkable fuel (2,0). Move east, pick up, Heat east, move east: active fire causes 1 damage and destroys the carried sample. Objective loss, HP 5, focus 11 |
| Lethal pickup or extraction | A published strike will deal the player's last HP during an otherwise valid Interact. Damage resolves first; the sample cannot be collected or returned posthumously |
| Fire boundary | A burns for three active phases. In B, direct ignition acts immediately, spread waits until the next step to become a source, and newly spread fire first damages on its following step |
| Save interruption | A resolved step includes its resource spending, sample location, observations and next intents. An interruption cannot restore a mixture or replay that action; actual storage behavior still needs implementation tests |

No executable assertions were run for this table. Each case is a future expected-result check derived from the proposal, with storage probes explicitly requiring runtime evidence.

## Review, reduction, and limits

The independent Rule Breaker identified unbounded diagnostic policies and ambiguous carried-sample exposure. The contract now specifies fire exposure for carried samples, and future diagnostics stop at a terminal result, 40 committed steps, or 80 attempted inputs. A horizon is reported as incomplete, not defeat; rejected zero-focus casts cannot make a policy runner hang.

The Strategy Breaker identified missing mundane routes, inadequate objective-level Force evidence, insufficient intention-reading pressure in ordinary high-health encounters, and the need to distinguish literal cast repetition from an element-restricted navigation policy. A/C now have dry alternatives; D makes a destination-sensitive Force comparison with a viable retreat. Broad intention-reading importance remains a playtest question.

Reduction retained one caster, fixed-cell strikes, cell-based spell footprints, single-cell displacement and bounded fuel. It deferred multiple-caster conflicts, moving props, projectile flight, movement queues, fog of war, and full-world systems. These are scope limits, not permanent exclusions from the game.

Manual traces compare survival, completion/loss, HP, focus and steps; no numeric tuning sweep or exhaustive strategy search was performed. Safe navigation can succeed and waiting out finite fire can be wise. Neither fact is a universal exploit by itself. The tests must assess tradeoffs and context, not force every valid player preference to lose.

Next evidence is a scoped P0 implementation and owner play if that contract is approved. P0 cannot establish generated replay supply, discovery-driven permanent progression, refuge refill economics, recognizable inhabitants, model value, or endless challenge; those claims remain assigned to later stages.
