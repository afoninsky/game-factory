# Candidate competitor audit — 2026-09-11

Inspected: **2026-09-11**. Scope: falsify the originality and easy-build claims
behind Tilt Freight, Six Good Shots, and Echo Tag, then recheck the leading queue
alternatives using developer-authored store descriptions and creator pages.
The 21 previously queued entries received a desk comparison against the three
new suggestions; only potentially competitive survivors and specific collision
claims received fresh external searches. This is source evidence and a bounded screening
recommendation; the active shortlist and product decisions belong to
`Work/GamesFactory/08 Shared game candidate queue` in Obsidian.

No games were installed or played. Described mechanics are verified as published
claims, not independently exercised behavior. Store numbers below are the values
returned by the linked pages on the inspection date, sometimes from a cached
page; they are not same-second telemetry. No source establishes retention,
revenue, acquisition cost, or commercial viability of any proposed game. An
unfound exact match is not proof of an uncontested market.

## Findings

| Proposal | Screening recommendation | Reason |
| --- | --- | --- |
| Tilt Freight | **Merge with Highwire Courier; retain one candidate for validation.** | Both use continuous counterweight control. The salvage decision is the additional rule worth testing; plain balancing is already represented internally and externally. |
| Six Good Shots | **Conditionally retain as the simpler photography candidate; archive Exposure Lock as an alternative.** | Limited photographs and reactive wildlife each have precedents. A shot spending scarce film while predictably changing the next composition is a plausible combined distinction, still unproved. |
| Echo Tag | **Drop the stated version and preserve it in the archive.** | LoopDodge already describes collecting coins each loop while prior movements become obstacles. This is a direct mechanical collision, stronger than the initially cited Does not Commute comparison. |

These are judgments from the evidence below, not measured game-design scores.

## Tilt Freight: balance plus irreversible salvage

| Primary source | Verified source claim and observation | Similarity assessment |
| --- | --- | --- |
| [Counterweight: Physics Puzzle — Google Play](https://play.google.com/store/apps/details?id=com.flash.counterweight) | Apply heavy/light charges to objects, then run the physics to guide an orb into a socket; 25 authored puzzles. Listing showed **5+ downloads**, updated **2026-07-25**. | **Adjacent, weak original comparison.** Manipulating mass is shared, but input, pace, goal, and level supply differ. Its tiny displayed band is not a usable demand signal. |
| [Cargo Chaos — creator itch page](https://acemoisan.itch.io/cargo-chaos) | Redistribute loose cargo among runaway train carts to balance before junctions; speed and track difficulty increase. Identifies itself as an Alberta Game Jam 2023 entry. | **Close neighboring rule/fantasy.** Continuous transport plus balance is established. The description does not state a sliding counterweight or value-based intentional jettison mechanic. |
| [Cargo Car, Go! — creator itch page](https://bokonon-yossarian.itch.io/cargo-car-go) | Stack, organize, and balance payloads while driving over increasingly difficult terrain; delivery-time competition; full touchscreen controls. | **Adjacent mobile-playable substitute.** Cargo balancing and delivery are established. Manual driving and arrangement differ from automatic travel, fixed load positions, and sacrifice decisions. No meaningful demand count was established. |

Internal comparison: the pre-refresh queue's **Highwire Courier** already uses a
sliding counterweight to damp sway under gusts, sag, and asymmetric loads. Merely
replacing a courier with a cart would not justify a second slot. Tilt Freight is
worth keeping over that simpler variant only if removing a crate changes both
the payout and the future balance problem. A low-value load must sometimes be
valuable ballast, and a high-value load must sometimes be the correct sacrifice.
Source: `Work/GamesFactory/08 Shared game candidate queue`, pre-refresh v2.

**Bounded implementation judgment:** low–medium for a fixed set of cargo slots,
one angular position/velocity model, a counterweight slider, visible weight and
value labels, and seeded advance warnings. General rigid-body stacking, cargo
collision chains, and procedural roads would expand the risk substantially.
Keep only the bounded model in a prototype contract.

**Cheapest distinguishing test:** on a small fixed seed set, compare adaptive
play with always keeping every crate, always discarding the heaviest, always
discarding the least valuable, and a simple centering controller. Reject or
redesign if one trivial sacrifice policy reliably wins, if balancing alone
eliminates the need to sacrifice, or if a newly landed crate can force loss
before the player can respond. Session target remains 60–90 seconds; delivered
cargo creates the complete result boundary.

## Six Good Shots: finite composition opportunities with consequences

| Primary source | Verified source claim and observation | Similarity assessment |
| --- | --- | --- |
| [BebopBee — official site](https://www.bebopbee.com/) | The developer still presents Snapimals under its other games. The opened page did not supply a current install count or enough rules to test the proposed shutter effect. | **Historical photography precedent only.** The initial citation was too weak to establish current market size or precise differentiation. Current Android availability was not verified. |
| [Jurassic GO — US App Store](https://apps.apple.com/us/app/jurassic-go-dinosaur-snap-adventures/id1123652342) | Photograph dinosaurs, fill a museum, zoom, and use goofballs/harmonica to draw out creatures. Listing showed **670 ratings**, **4.8/5**, and latest listed version **1.0.1 on 2016-08-09**. | **Adjacent mobile precedent.** Wildlife photography combined with actions that change animal behavior already exists. Old accumulated ratings do not demonstrate current Android demand. |
| [Flock Around — Steam](https://store.steampowered.com/app/3618030/Flock_Around/?l=english) | Photograph birds in different poses, complete a guidebook, and use actions/items to lure species in a nature sanctuary; supports solo and cooperative play. Released **2026-04-24**. Initial retrieval showed **1,918 total reviews, 98% positive**, and **148 recent reviews, 95% positive**. Main-agent recheck returned **1,929 total, 98% positive**, and **130 recent, 96% positive**. | **Current adjacent competition and bounded interest signal.** Bird photography has an audience on PC. Its exploration, social play, species collection, and biome scope differ materially from a minute-long 2D score attack; the count cannot predict Android conversion or retention. Retrievals differ, so they must not be used to infer growth. |
| [Wild Focus — creator itch page](https://hypervoid01.itch.io/wild-focus) | Build an animal-photo portfolio with a **15-picture limit**, timed shots, camera movement, and zoom. | **Close resource precedent.** A restricted photo budget plus timing is already implemented as a published concept. The description does not claim that each photo changes later animal positions. No demand number established. |

The defensible proposal is narrower than “a photography game with limited film.”
It is a readable sequence of opportunity costs: taking a useful composition now
spends one of six photographs **and** sends specified nearby birds toward
different perches, creating or destroying the next composition. This is an
inference about a possible distinction, not a finding that the combination is
globally unique. Do not market ordinary pose scoring or wildlife interaction as
new inventions.

Internal comparison: **Exposure Lock** uses brightness, motion, and depth
constraints, so it is a different rule but the same small portfolio's photography
slot. Six Good Shots offers a cheaper hypothesis if those photographic
simulation controls are excluded. **Murmuration** directly steers a leader and
delayed flock through obstacles; shared birds alone are not mechanical overlap.
Source: `Work/GamesFactory/08 Shared game candidate queue`, pre-refresh v2.

**Bounded implementation judgment:** revise “low effort” to **low–medium**. A
small deterministic perch/flight state machine and geometric frame containment
are feasible; legible score attribution and startle consequences are the hard
part. Use a fixed zoom and a few clear score ingredients, with an in-frame score
preview. Avoid realistic exposure/focus/depth simulation, open-world movement,
large species collections, and arbitrary image-quality scoring.

**Cheapest distinguishing test:** compare score-chasing immediate shots, waiting
for crowded frames, periodic shots, and planned setup shots on identical seeds.
Reject or redesign if waiting reliably dominates, if all six photos can be taken
immediately without meaningful sacrifice, or if players cannot explain why a
shot caused the next opportunity. Session target: 60 seconds; show the complete
six-photo album before any optional result-screen offer.

## Echo Tag: direct prior-self collision

| Primary source | Verified source claim and observation | Similarity assessment |
| --- | --- | --- |
| [LoopDodge — creator itch page](https://benjatk.itch.io/loopdodge) | Collect coins each loop; the previous self becomes an obstacle repeating exact movements. High-score arcade; a development log is dated **2022-08-03**. | **Direct collision.** Coin collection, accumulating recorded movement hazards, and the high-score retry objective reproduce the core Echo Tag pitch. A ten-second round length or touch port would not create a materially different rule. |
| [GHOST — NEURACADE first-party page](https://neuracade.com/games/ghost/) | Each completed lap creates a ghost replaying exact movement; the arena accumulates prior selves to avoid. Advertises browser play with touch/mouse controls. | **Another direct collision**, including the intended short-session mobile interaction. No audience size or retention figures established. |
| [Does not Commute — Google Play](https://play.google.com/store/apps/details?id=com.mediocre.commute) | Player drives the vehicles that turn a small town into traffic chaos; the listing describes a temporal driving game. Showed **10M+ downloads**, updated **2024-04-24**. | **Adjacent successful historical mobile example.** Its vehicle destinations, driving, and authored town differ from coin survival. The lifetime install band establishes historical reach, not current bestseller status or support for copying its structure. |

The prior answer understated Echo Tag's competitive overlap. The proposal may be
easy to demonstrate, but ease does not meet the owner's “completely different”
criterion. It should not displace a more distinctive candidate just because
recording and replay are inexpensive. Even a prototype still needs fair token
spawns, time-aligned collision checks, readable overlapping trails, and
protection against repetitive safe routes. No further rule expansion is
recommended in this bounded audit.

## Implemented-loop boundary checked

[Shardsway's README](/home/codex/projects/casual-skill-test-worktree/games/casual-skill-test/README.md)
describes holding to grow a halo, capture inward shards, release to bank
`10 × count²`, and survive recovery before a core hit ends the run. None of the
three proposals above copies that capture/bank state machine. However, the
queue's Firefly Aperture (open an iris to catch fireflies, close to bank before
threats enter) is close enough that visual theme cannot justify an independent
candidate. That is a portfolio exclusion observation, not an external competitor
claim.

The inspected generic exclusion note
`Work/GamesFactory/07 Implemented games - mechanic and setting exclusions`
records only Route Forge and One Flip Ahead; it therefore cannot on its own be
treated as a complete inventory of implemented games. This audit did not edit
that note or the queue.

## Practical meaning of the evidence

There is no evidence here that any finalist will be commercially successful or
highly replayable. The two retained proposals are **tests worth considering**:
Tilt Freight must prove that salvage choices add depth to its existing balance
family; Six Good Shots must prove that the finite, scene-changing shutter creates
decisions beyond passive photo timing. Avoid claiming “no competition,” and
prefer these falsifiable gates over precise hypothetical scores.

## Queue alternatives: current primary-source observations

These pages were opened or returned by the browser's current source retrieval on
2026-09-11. Publisher descriptions establish claimed mechanics. Similarity and
implementation implications in the final column are our judgments.

| Candidate | Source observations | Implication for screening |
| --- | --- | --- |
| Fuse Garden | [Flutterburst](https://play.google.com/store/apps/details?id=com.pixelis.elunara) describes a 6×6 garden, taps adding nectar, position-dependent capacities, and orthogonal cascades. Displayed **0+ downloads**, updated **2026-08-23**. [Vine Farmer](https://play.google.com/store/apps/details?id=com.LooaazoFZLLC.VineFarmer) describes directional tapped-piece destruction and chain power-ups. Displayed **10K+ downloads**, updated **2026-07-28**. | Botanical chain reactions are established. Retain only for real-time growth pressure, pruning decisions, and persistent ash changing future opportunities. Neither listing validates this proposed combination's retention or revenue. |
| Wick Relay | [Lantern Leap](https://play.google.com/store/apps/details?id=com.thebadget.lantern) describes one-touch timed hops among floating lanterns; displayed **1+ downloads**, updated **2026-07-20**. [Lantern Leap Spirit Path](https://play.google.com/store/apps/details?id=com.pe58f9c73.complete_arcade_called_lantern) describes jumping, airborne steering, accurate-landing combos, and cosmetic lanterns; displayed **50+**, updated **2026-07-31**. | Renaming does not establish differentiation. Wick spending versus the cost of waiting must change successful decisions. Tiny displayed bands supply collision evidence but no useful demand estimate. |
| Tide Tuner | [Floaty Boat](https://snootboop.itch.io/floaty-boat) is a creator-published GGJ17 game where thrown rocks make waves that guide a paper boat around debris. [Paper Boat](https://kayuusha.itch.io/paper-boat) is a browser prototype using stone-created waves to move a paper boat and collect objects. | The broad “control the water instead of the boat” novelty claim fails. Two-source phase interference for lifting over reefs versus settling at a dock remains a narrower hypothesis, with greater technical/readability risk than the queue's original score implied. No credible audience-size signal was established. |
| Tide Tuner's earlier comparators | [Skiff Wager](https://play.google.com/store/apps/details?id=com.skiff.wager) is a passenger-weight placement puzzle with 18 described levels; displayed **50+**, updated **2026-08-11**. [Sync – Sink Companion](https://play.google.com/store/apps/details?id=com.SyrupyGames.SyncOrSink) is positioned as a companion app. | These are weaker comparisons than the wave-created-boat movement games. Their existence should not be used to suggest an unoccupied wave mechanic. |
| Glassline | [Resonant Ember](https://play.google.com/store/apps/details?id=com.auricowl.resonantember) describes glassmaking through heat, breath, wall thickness, rotation, and target musical tone across 120 authored challenges; displayed **0+**, updated **2026-08-06**. | Glassblowing is already a game theme; this is an adjacent rather than exact rule match. The stronger reason to defer Glassline is internal: radius adjustment through known apertures may reduce to tracking one prescribed target, while thermal/inertia complexity adds work. No simulation tested that concern. |
| Territory Loop | [Paper.io 2](https://play.google.com/store/apps/details?id=io.voodoo.paper2) describes drawing a trail to capture territory while opponents can cut it. Displayed **100M+ downloads**, updated **2026-09-10**. | This directly occupies the stated rule and has very substantial cumulative reach. Terrain variation alone does not establish a different concept. |

The 2026-09-02 source refresh was recovered read-only from repository history at
commit `556770a`, path `docs/research/short-session-android-candidate-refresh-2026-09-02.md`.
It is absent from the current tree. Historical numbers in that document were not
carried forward as fresh observations. The old broad Tide Tuner search result
was superseded by the closer creator examples above.

## Market context and its limits

[Sensor Tower's State of Gaming 2026 summary](https://sensortower.com/blog/state-of-gaming-2026)
reports falling mobile downloads alongside rising revenue in 2025, and highlights
strategy leaders Last War/Whiteout Survival plus European puzzle gains from Royal
Match/Gossip Harbor. This supports caution about taking broad category growth as
an entry opportunity; it does not rank the proposed microgames or provide their
acquisition economics. The report's underlying period is **2025**, not September
2026 live performance.

Two current first-party listings illustrate the limited inference available from
simple games. [Stack](https://play.google.com/store/apps/details?id=com.ketchapp.stack)
showed **50M+** cumulative downloads and now describes additional modes, missions,
cosmetics, and cloud saves. [Okay?](https://play.google.com/store/apps/details?id=de.stollenmayer.philipp.Pop_1_1_Android)
showed **10M+** and advertises optional hint ads without forced interruptions.
Simple mechanics and voluntary monetization have precedents, but neither source
establishes the current revenue or repeat-play prospects of these five concepts.
Their mature scope is not a specification to reproduce.

## Reproducible scope of the comparison

- **Desk-screen population:** 21 named active rows from queue v2 plus Tilt Freight,
  Six Good Shots, and Echo Tag; all eight unranked incubator families, three
  already blocked concepts, and prior rejections remained historical exclusions.
- **Internal evidence:** queue v2, implemented exclusion note, and inspected
  READMEs/rule sources across the main tree and existing game worktrees. Cascade
  Dispatch is already implemented; Firefly Aperture overlaps Shardsway.
- **External queries:** exact candidate/neighbor titles; cargo balancing and
  counterweight play; limited-film animal photography and reactive wildlife;
  collecting coins while avoiding prior selves; botanical cascades; lantern
  transfers; creating waves to move boats; glassmaking/size-control play; and
  territory capture.
- **Source coverage:** Google Play and App Store publisher descriptions, Steam,
  creator itch pages, developer sites, and Sensor Tower's own report summary.
  Listings can be cached, incomplete, or inaccurate. No downloaded binaries or
  hands-on competitor sessions were used.
- **Not researched as measured outcomes:** ad revenue, paid acquisition, lifetime
  value, retention, store-conversion rates, or trademark clearance. No numerical
  winner score is warranted. No gameplay prototype or policy simulation ran.
- **Durable decision owner:** the refreshed Obsidian queue, which contains five
  conditional validation candidates and a complete disposition table. This file
  is supporting evidence, not a second active backlog.
