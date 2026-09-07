# W1 implementation-readiness audit

2026-09-07. Read-only design audit against repository `a377acfea73e1247c22e61d443eaf265ce8f5032` and the W1 notes in the Arcane Frontier vault. No production changes, generator execution, model inference or player evidence. Recommendations below are proposed defaults for W2, not previously approved gameplay.

Scope fixed before review: clocks/resources/population; perception and information; faction reactions and assistance; quest predicates and irreversible outcomes; world identity; concrete geography and creature affordances. Art quality, combat balance and model/device performance are unexamined. These are specification gaps, not reproduced production defects. Existing W1 acknowledgements that implementation and player evidence are missing are excluded from novel findings.

Canonical source root: `/home/codex/vaults/obsidian/Work/GamesFactory/Games/arcane-frontier/`. Source references below are relative to that root. Repository implementation is historical context only: current inhabitants still use a fixed sight radius and old visibility helper; it cannot stand in for the proposed M1 geometry contract.

## P0 — decisions needed before a developer can build the slice

### W2-A01: There is no executable watershed

**Source:** `world/history-and-generation.md` §§ Generate causes, Three clocks; `world/quests-and-stories.md` § Whose Spring; `world/world-story.md` § Landscape.

“Finite drain”, “enough existing capacity”, “preserve a smaller nursery” and “observe the water path” do not define volumes, valve states, terrain cells, timing or eligible operators. An intake operated in one site can change an unloaded site, despite its local clock being frozen. A frozen pool also raises unanswered questions about drain capacity, occupancy and habitat viability. These are implementation choices with different outcomes, not cosmetic details.

**Recommended minimum:** admit authored finite hydraulic state machines, not a fluid simulation. Each layout manifest must list its nodes, integer capacity/current liquid/ice units, directed connections, valve settings, exact tile patches and precondition/result table. One water/ice unit remains the same conserved unit across Cool/Sear; no source creates units per turn. Valve operations transfer only existing liquid and fail without cost if their required channels are frozen. Apply the linked mechanism transaction immediately after the operating action, before the next actor, following M1. Cross-site direct changes must be explicitly listed in that transaction and preview; they advance no offsite actor, timer or environment phase. Persist all touched sites atomically. Changes from subsequently ticking actors remain frozen offsite. If this exception is unwanted, put the coupled hydraulic cells in one active site and remove cross-site valves.

A practical six-unit fixture can begin with two units each in a service basin, nursery and flooded archive. Authored alternatives must redistribute the same six units, with explicit minimum viable allocations and an optional use sacrificed by sharing. This numeric example needs a real cell manifest; it is not itself a usable layout.

**Distinguishing probe:** operate each valve at every supported setting, with one connected cell frozen and one occupied. Verify conservation, exact terrain patches, same-cycle exposure in the active site, zero offsite ticks, zero-Focus return and preview equality. Travel/reload must not replay the transfer.

### W2-A02: “Living world” has no resource or population closure

**Source:** `world/history-and-generation.md` §§ World age, Three clocks; `inhabitans/behavior-and-challenge.md` § Routine; `magic/magic-system.md` §§ Finite preparation, Magic belongs to inhabitants.

W1 excludes an economy and reproduction, but says needs, habitat viability and ordinary work matter. It does not say whether actors starve, age, consume supplies, repair damage or disappear after habitat loss. A developer could reasonably add resource generation to routine work, violating finite Focus, or make every inhabitant permanently inert after depletion.

**Recommended minimum:** calendar dates are biography only during play. No hunger HP loss, aging, birth, replacement spawn, crop/fuel regrowth or passive recovery in W2. Model habitat condition as `viable / impaired / lost`, changed only by a named finite event. It changes available routine goals and published relocation/retreat intentions, never directly deletes or kills an offsite actor. Ordinary tending may change an existing object’s placement or finite condition only through an admitted interaction; feeding/inspection posture does neither. Zero-Focus actors retain movement, warnings, discussion and their listed mundane actions. Only the player uses M1's explicit refuge recovery action; NPC resources do not refill with player rest. Permanent named deaths remain deaths. Preserve useful peaceful behavior after all Focus is spent.

Pin a concrete six-person manifest: Mera + a sentinel for Custodians, a warden + a second sentinel for Rootbound, Sile + a porter for Hearth. This satisfies two members per faction while reusing three creature bodies. Assign three actors to each field site; the refuge recovery facility works independently of its steward. More population requires an explicit new manifest, not an implicit spawn loop.

**Distinguishing probe:** 100 Waits and 10 refuge returns cannot create population, HP, Focus, fuel, records or rewards. A destroyed habitat produces a saved motive change and legal ordinary action, including when its residents have zero Focus.

### W2-A03: Perception does not yet prevent accidental omniscience

**Source:** `inhabitans/behavior-and-challenge.md` § Perception; `inhabitans/creature-framework.md` § Minimum content; `magic/magic-system.md` § Deliveries.

Roster ranges are specified, but distance metric, observable event timing, sound propagation, knowledge of maps/props and memory expiry are not. Sampling witnesses only after the cycle leaks a previously hidden event if a door has since opened. Pathfinding on the complete world reveals unknown passages. A maximum of eight memories is insufficiently defined for keeping durable quest facts.

**Recommended minimum:** use Chebyshev sight and M1 supercover occlusion with the actor's roster radius; walls/closed opaque gates block, actors do not. Authored static home-route knowledge is listed explicitly. Unknown or unobserved changed cells are unavailable to tactical planning; remembered obstacles remain uncertain until observed. Capture witnesses at each committed event using positions/occlusion at that substep, not at end-of-cycle. Identification requires sight of the acting source and affected subject; sound alone provides direction/area, not identity or a targetable actor coordinate.

Sound uses shortest cardinal distance through non-solid cells, capped at the smaller of event loudness and listener sound range. Save a heard sector and bounded search region, never a hidden source ID. Exact last-seen target position expires after two local opportunities without renewed sight; it can support movement to investigate, never a new actor-targeted cast without fresh sight. Keep eight recent episodic memories, evicting oldest unpinned event then stable event ID. Duties, accepted factual evidence and recorded relationship causes live separately and do not evaporate through this eviction.

**Distinguishing probe:** move an unseen target behind a wall and open another door later in the cycle. No witness obtains retroactive blame, precise targeting or a map update for the hidden movement. Reload retains the same remembered uncertainty and expiry.

### W2-A04: Social permission and escalation remain optional prose

**Source:** `inhabitans/factions-and-society.md` §§ Treaty, Relations to action, Friendly fire; `inhabitans/behavior-and-challenge.md` § Decision architecture.

“Can warn”, “meaningful cost” and “a few authored treaty transitions” leave both combat initiation and alliance exploits undecided. A faction can have a treaty in truth while an individual has not received that information. Repeated Aegis help may exhaust allies or replace a stronger useful ward. Neutral defenders can be drawn into unlimited wars unless assistance has a precise scope.

**Recommended minimum:** perception-derived facts determine permission before scoring actions. Default warning sequence: first observed unauthorized entry publishes a warning; if the intruder remains inside after its next paid opportunity, choose an attack for the following ordinary boundary. Leaving clears this encounter's warning. UI reading never consumes grace. First witnessed nonlethal harm creates exclusion and a warning; a second distinct harm incident, or killing a dependent, creates personal attacking disposition. Count root incident IDs, not every damage packet. Nobody infers deliberateness from the damage total. A witnessed push may supply causal blame; unseen pushes cannot.

An assistance action needs a named defense duty, perceived beneficiary need and an exact eligible target. Default aid is non-initiating protection/escape; attacking a third party requires direct witnessed harm against the protected subject. Do not replace an equal/better existing ward or cast solely to show friendliness. A treaty changes only through a catalogued accord/report decision containing participants, evidence, old/new state and delivery recipients. Absent such an event, initial treaties persist. Personal forgiveness or changing faction requires a separately authored event; normal helpful acts do not erase a killing.

**Distinguishing probe:** A allies with B; B attacks neutral C; A does not join the aggression. First harm, repeated harm, unseen push and witnessed push produce distinct saved responses without altering an already published attack.

### W2-A05: Goal predicates, evidence and transaction ordering are missing

**Source:** `world/quests-and-stories.md` §§ Central lines, Generate small quests, Local situations.

There are no concrete predicates for “known downstream destination”, “viable alternative”, “meaningful magical contrast”, “qualified role” or “share a practical guide”. Death or destruction can rewrite a quest in several incompatible ways. Checking an objective after the player's action but before actors respond can award success to a specimen destroyed later in that same cycle.

**Recommended minimum:** ship a finite quest catalogue whose predicates use allowlisted typed fields and stable IDs. No arbitrary expression strings. Check event evidence continuously but settle physical objective success after the environment phase. For each Whose Spring outcome, enumerate required valve state, alive/intact beneficiary objects, viable habitat allocations, player-held evidence IDs and the optional cost. Atlas requires three explicit evidence roles: a durable historical witness, two committed observations with the same law ID and contrasting precondition/outcome classes, and an affected-interest fact. List legal substitutions in data; do not let narrative text invent one.

Unlock/discovery is independent of acceptance. Completed prerequisites count from retained events even before a quest is discovered. A disrupted request changes only through its predeclared alternative edge, retaining original goal ID/history; every other unsatisfied terminal predicate is `lost` or remains unresolved. Reward with a stable objective/outcome key once. A later reversal changes present aftermath, not prior reward eligibility or history.

NPC-free paths are mandatory fixtures: Inspect a physical trace starts the line; existing durable records supply evidence; deposit/publish at the refuge instrument finishes the eligible outcome without a living speaker. A dead person's private request can remain lost while the central archive line completes. Do not substitute a magically informed new speaker.

**Distinguishing probe:** solve before acceptance, kill every optional speaker, destroy the paper, destroy the specimen during the actor phase and reload at the completion boundary. Each case yields its declared outcome and never duplicate payment.

### W2-A06: Dialogue, travel, commitment and defeat need exact costs

**Source:** `world/quests-and-stories.md` §§ Central lines, Closure; `inhabitans/factions-and-society.md` §§ Assistance, Continuity; `magic/magic-system.md` §§ Finite preparation, Resolver.

Free reading versus paid negotiation is not defined. “Show immediate effects before commitment” does not identify a command, stale preview check, cancellation behavior or point of irreversibility. A zero-Focus exit alone does not stop actors, props, water or a final choice blocking it. On defeat the expedition reference does not provide W2's concrete inventory/placement rules.

**Recommended minimum:** browsing known dialogue/evidence and previews is free. Submit evidence, accept/reject a proposal, request help, carry/place one object and operate a valve each cost one player opportunity when they mutate state; invalid commands cost none. Offered help enters the helper's next ordinary intent and consumes its own resource then. Conversation does not cancel a published attack. A commitment preview lists exact causal changes and source revision; accepting produces one ordinary command, with commit consequences immediately visible and final objective adjudication after the environment. Stale previews reject unchanged. No AI completion commits anything.

Travel requires standing on the exit, then one explicit paid departure action that resolves the source cycle before unloading; a dead player does not travel. Arrival creates no bonus destination cycle. Protect an authored dry return corridor/exit from movable blockers and valve/fuel patches; an escape proof must include actors and hazards, not just terrain flood-fill. Do not introduce emergency teleport as an unstated safety valve.

Specify a defeat boundary before integration: recommend retaining the current ordered behavior that stops remaining actor opportunities when the hero dies, then resolves the single environment phase and saves defeat. Recovery at refuge is a separate explicit action. Secured records and learned facts persist; unsecured carried findings are moved to a saved loss record and cannot duplicate on reload. If a carried unique objective must remain recoverable, its authored alternative must say where its surviving physical evidence is. The refuge facility survives every permitted field outcome.

**Distinguishing probe:** begin negotiation under a published attack; die during departure; accept a stale destructive preview; block every optional exit with Force. Confirm action costs, no free escape, one environment and a remaining mundane return route while alive.

## P1 — bounded missing defaults and contradictory examples

### W2-A07: Reproducibility needs an actual algorithm and save compatibility rule

**Source:** `world/history-and-generation.md` §§ Reproducible generation, Persistence; `inhabitans/local-ai-research.md` § Authority.

Choose one byte-exact generator now. A simple portable option is a SHA-256 counter stream over a length-prefixed UTF-8 generation identity, stable stream label and unsigned counter, with rejection sampling for bounded integers; publish golden vectors and stable lexical ID order. This avoids unspecified language PRNGs. Canonical pack hashing must cover normalized semantic data, including accepted model content, and exclude runtime prose/cache metadata. Save the exact accepted manifest and pack bytes, not merely their hash or a URL.

New generator/content versions affect new worlds only. Existing worlds load their saved facts/ruleset; unsupported rulesets open read-only/export with a clear incompatibility state, never silently regenerate. A migration must name old/new versions and map stable discovery/event IDs without repaying rewards. Fallback has one saved effective identity and chosen attempt. Rerolling after a failure cannot overwrite an existing world. AI-on/off equivalence is tested against the same accepted pack; separate model-generated packs need not yield the same world.

### W2-A08: Action selection needs deterministic priorities, not undefined utility weights

**Source:** `inhabitans/behavior-and-challenge.md` §§ Decision architecture, Magic for a purpose.

For the first six actors, use a lexicographic selector: immediate legal escape from harmful terrain; protection of an explicitly endangered dependent; an already valid saved plan; eligible warning/engagement; primary duty; curiosity; wait. State any actor-specific priority inversion in its manifest. Within a tier sort by objective progress, collateral prohibition, Focus cost, path length and stable action ID. Enumerate allowed candidates and exact path tie order. No hidden random replans; no unannounced replacement attack when a plan invalidates. Later AI may propose/rank only admitted candidates at the next intention boundary using the same perception view, with deterministic fallback and saved accepted intent. Model prose does not create tactical features.

Every routine has home, finite waypoint list, protected object and legal blocked/exhausted fallback. “Move a tray”, “right a label”, “pick up a parcel”, “close a gate” require explicit manipulation permissions, target mass/size, reach, occupancy and cost. A nonverbal body does not inherit humanoid hands. Ordinary manipulation cannot translate a Force-movable counterweight.

### W2-A09: Correct three roster/quest mismatches before selecting fixtures

1. The porter quest returns “stolen nesting stones” and says the porter is dismantling a shelter; the Bellback roster protects a herd/handler and explicitly has no ram/charge, while its ordinary load manipulation is unspecified. **Default:** replace that quest with a tagged parcel blocking the old service route; the handler's recall or opening its existing gate resolves the obstruction. Do not add nest-building/destructive physiology through quest prose.
2. World sketch C gives the sentinel an “unmodified glass body”, but the selected roster body is hollow ceramic with one history package. **Default:** retain ceramic and give C a purely social signature (rescued charge/changed duty, no damage modifier). Glass is a separate later body template if wanted.
3. World sketch A refers to an “exposed movable assembly when unanchored”, while the selected sentinel is ordinary and has no anchor. **Default:** delete this fixture's anchor language. If anchors are later admitted, name the finite anchored prop, linkage, release operation and inspected rank threshold. An ordinary sentinel never gains hidden anchoring from prose.

Expanded examples also need a locomotion admission table: the moth's hover already grants no flight; label the familiar's amphibious body as either ordinary water exposure or an explicit baseline immunity/traversal rule. Its name alone must not authorize free swimming. Do not import either expanded creature into the first slice until that rule is selected.

### W2-A10: Generation validity is not defined after player-caused irreversibility

**Source:** `world/history-and-generation.md` § Before arrival; `world/quests-and-stories.md` §§ Central lines, Closure; `world/review-and-next-slice.md` § Acceptance.

Initial two-outcome witnesses do not guarantee two successful endings after deliberate destruction. **Default:** initial generation must have two concrete central-line success traces, each including resource costs, intervening actors/environment and return. During play the invariant weakens to a truthful terminal/ongoing outcome plus living-player return; it must not silently repair optional damage to preserve success. At least one durable central evidence route and the refuge remain outside destructible optional content. A final commitment may remove an outcome only if its preview names the loss. Retiring archives all unresolved IDs/current facts and leaves the old world available; continue/new-world/delete are distinct commands.

Require one “everything optional went wrong” fixture: no friendly speaker, all optional Focus spent, fragile paper destroyed, one treaty broken and one habitat lost. It must produce an honest partial/lost chronicle and a mundane return. Passing this fixture establishes recoverability of that modeled state, not universal solvability or enjoyment.

## Handoff stopping point

The next implementation contract is ready when it chooses each default (or a precise replacement), supplies the real two-site tile/object/actor manifests and quest tables, and attaches traces distinguishing the P0 boundaries. No additional lore catalogue is needed to close these gaps. The W2 emulation should report modeled actions and omissions; prose audits, small policy trials and hydraulic tables cannot certify full production resolver parity or player enjoyment.
