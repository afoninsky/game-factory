# ZX Spectrum-inspired game candidates

**Research date:** 2026-09-11
**Decision scope:** choose mechanics for a new, original Games Factory game;
do not port code, art, audio, text, names, characters, level layouts, or other
recognisable expression from the cited games.

## Outcome

The best next portfolio prototype is a **Deathchase-inspired procedural forest
interception game**, rebuilt around scanning wildlife rather than shooting
riders. It is not the absolute cheapest implementation, but it adds a
first-person, real-time score chase that none of the four current games covers.
Its appeal and return-frequency advantage over the cheaper concepts is a
**hypothesis to test**, not evidence.

A **Splat!-inspired drifting labyrinth** is the strongest lower-cost fallback.
A **Mined-Out-inspired hidden-hazard traversal puzzle** is the easiest build in
isolation, but falls just outside the overall top five because the current
portfolio already has two routing puzzles and two grid exploration/tactics
games.

The top five are:

1. **Procedural forest interception**, inspired by *Deathchase*.
2. **Drifting labyrinth survival**, inspired by *Splat!*.
3. **Counter-tool objective defence**, inspired by *Pssst*.
4. **Moving-gap ascent**, inspired by *Jumping Jack*.
5. **Single-screen salvage and launch**, inspired by *Jetpac*.

These are rankings of **mechanical seeds**, not recommendations to ship a
remake. None of the historic names is a proposed product name.

## Fit with this repository

The selection strongly favours games that match the accepted architecture:
plain Dart owns deterministic rules, Flame owns the playable canvas and
temporal feedback, and Flutter/overlays own menus and accessibility-heavy UI
([ADR 0001](../architecture/decisions/0001-use-flutter-and-flame.md)). Android is
the product target and the same Flutter/Flame source must support the browser
feedback surface ([toolchain](../development/toolchain.md)). The factory brief
also favours simple controls, low content burden, offline play, short complete
sessions, voluntary replay, and monetisation only at natural result boundaries
([agent guide](../../AGENTS.md#product-purpose-and-game-design-mandate)).

This is not merely theoretical stack fit. Existing source already demonstrates:

- bounded, solver-checked seeded generation and a PRNG with identical native
  Dart and JavaScript streams
  ([`DispatchGenerator`](../../games/cascade-dispatch/lib/game/dispatch_rules.dart#L192),
  [seeded RNG](../../games/cascade-dispatch/lib/game/dispatch_rules.dart#L365));
- the desired separation in which the Dart model owns turns and Flame renders
  feedback ([`DungeonScene`](../../games/vault-expedition/lib/rendering/dungeon_scene.dart#L11));
- accessible semantic touch targets combining taps and swipes
  ([turntable control](../../games/program-pulse/lib/ui/one_flip_ahead_screen.dart#L1303));
  and
- seeded grid placement
  ([grid location generation](../../games/arcane-frontier/lib/location_framework/grid_location.dart#L526)).

Those are patterns to follow inside a new independently buildable game, not a
reason to extract new shared production code before a second stable use exists.

## Ranking method

Scores are design hypotheses, not observed player evidence. In particular,
appeal, replay, return frequency, fairness, and fun remain unknown until a
representative human playtest. Each dimension is scored from 1 (poor) to 5
(excellent). The rubric starts from the repository's game-design selection
criteria, raises implementation weight for the user's “easy” constraint, and
adds portfolio distinctness and IP headroom.

| Criterion | Weight | Interpretation |
|---|---:|---|
| Meaningful decisions | 18% | Different visible states make different actions preferable |
| Decision-relevant variation | 14% | Seeds/recombination change choices, not only appearance |
| Learning and mastery | 13% | Skilled choices can keep improving without opaque rules |
| Appeal / return-frequency hypothesis | 13% | Plausible desire for a fast voluntary replay |
| Resistance to low-skill policy | 10% | Idle, hold, spam, or one fixed action should lose |
| Commercial fit / boundaries | 8% | Frequent natural results without interrupting active play |
| Goal and control clarity | 5% | Phone-readable objective and input |
| Implementation/content risk | 9% | Small code, tuning, art, test, and maintenance surface |
| Portfolio distinctness | 5% | Adds a loop not already represented in the repository |
| IP clearance headroom | 5% | Practical room for fresh expression; not legal clearance |

| Rank | Original reference -> original concept | Decisions | Variation | Mastery | Return | Anti-policy | Commercial | Clarity | Ease | Portfolio | IP | Fit |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | *Deathchase* -> **Canopy Intercept** | 4 | 5 | 5 | 5 | 3 | 5 | 4 | 3 | 5 | 3 | **86/100** |
| 2 | *Splat!* -> **Drift Maze** | 4 | 5 | 5 | 4 | 4 | 5 | 3 | 4 | 5 | 1 | **84/100** |
| 3 | *Pssst* -> **Core Custodian** | 4 | 4 | 4 | 4 | 3 | 5 | 5 | 5 | 5 | 1 | **80/100** |
| 4 | *Jumping Jack* -> **Faultline Climber** | 3 | 4 | 5 | 4 | 4 | 5 | 5 | 5 | 4 | 1 | **80/100** |
| 5 | *Jetpac* -> **Orbital Salvage** | 4 | 4 | 4 | 4 | 4 | 5 | 4 | 3 | 5 | 1 | **78/100** |

Raw ease alone would choose the near-miss Signal Path concept described below.
The weighted recommendation instead chooses Canopy Intercept because another
grid route game has lower portfolio learning value and risks competing with
[`Cascade Dispatch`](../../games/cascade-dispatch/README.md) and
[`One Flip Ahead`](../../games/program-pulse/README.md) for the same player
attention, while another exploration/tactics concept would sit near
[`Knellburrow`](../../games/vault-expedition/README.md) and
[`Arcane Frontier`](../../games/arcane-frontier/README.md). The numerical gaps
are not measurements; they make the decision assumptions inspectable.
Core Custodian and Faultline Climber round to the same score; Core Custodian is
placed first because threat triage offers more decision depth and tests a more
distinct portfolio loop.

## 1. Canopy Intercept — procedural forest pursuit

### What is worth keeping

*Deathchase* combines steering, acceleration/deceleration, and firing in a
first-person forest pursuit. The original instructions gate firing on top speed
and proximity, add higher-value tanks and helicopters, and frame progress as a
day/night patrol through up to eight sectors
([original instructions](https://worldofspectrum.net/pub/sinclair/games-info/d/Deathchase.txt)).
The game fit in a 16K Spectrum release
([archive record](https://worldofspectrum.net/item/0001303/)), useful evidence
that the essential state and content are compact even though modern feel and
accessibility need more work.

### Original version to prototype

Make a non-violent wildlife-interception game: pilot a low-altitude camera sled
through a stylised alien canopy, align a target in a scan reticle, and choose
whether to bank completed scans or risk the next faster sector. A fixed seed
drives obstacle bands, target paths, weather, and light cycles.

- **Target/player hypothesis:** players who want two-thumb arcade mastery may
  return for a vivid speed fantasy and instantly legible personal best. This is
  untested.
- **Meaningful decisions:** leave the safest corridor to acquire a valuable
  target; hold alignment versus dodge early; bank a scan streak versus enter a
  faster sector.
- **Dominant-policy risk:** staying centred while permanently holding scan could
  trivialise the loop. Target trajectories, occluding trees, scan decay, and
  score evidence must make that policy lose without creating unavoidable hits.
- **Controls:** drag horizontally to steer and hold a large scan button. Let
  speed ramp automatically first; add brake/boost only if playtesting proves it
  creates choices rather than control clutter.
- **Target session:** 2–6 minutes per patrol.
- **Replay/return hypothesis:** changing target/obstacle conflicts, near-miss
  mastery, streak risk, and a fast restart may create “one more sector” pull.
  Only human play can establish this.
- **Proposed content supply:** obstacle/target patterns, day/night/weather
  palettes, seeded sector modifiers, and a rising speed curve.
- **Prototype cost:** **low to medium**. Flame can render scalable tree strips
  and targets without a 3D engine; the main cost is high-quality speed feel,
  collision fairness, and audio variation.
- **Natural monetisation boundary:** only after a patrol result or a voluntarily
  banked checkpoint. Never interrupt a live chase or offer paid collision
  forgiveness.
- **Portfolio case:** this is the only shortlisted loop that tests first-person
  real-time action and speed feel, making it the most informative complement to
  the current games.

### IP separation

The original instructions themselves carry a copyright warning. Avoid the
historic title, motorcycles, warlord story, weapons, cash scoring, exact enemy
roster, sector count, colour treatment, and sounds. The ecological scan fantasy
also removes the original's casual human-target violence.

## 2. Drift Maze — hostile scrolling labyrinth

### What is worth keeping

In *Splat!*, the player moves inside a maze while the viewing box itself travels
in changing directions; survival depends on not being crushed against the
screen edge. Creator Ian Andrew said the route direction and duration were
randomised to make each play different, with logic that kept the journey within
bounds and returned it to the next level's start
([creator interview](https://www.wizwords.net/splat)). His own page describes
the goal as reaching the level-seven gate while eating grass/fruit and avoiding
hazards ([creator's page](https://www.ianandrew.com/copy-of-mined-out)).

### Original version to prototype

Place a maintenance bot in a giant moving machine blueprint. The world slides
independently while the player chooses between safe pockets, route exits, and
optional pickups. Use a seeded route director with readable pre-motion warnings
and maze chunks validated for reachability and escape pockets.

- **Target/player hypothesis:** maze and reflex players may enjoy controlled
  panic and route improvisation in very short runs. This is untested.
- **Meaningful decisions:** commit early to one of several escape pockets; leave
  safety for a multiplier; choose a longer route with more options over a short
  corridor likely to close.
- **Dominant-policy risk:** camping at screen centre or hugging one edge may be
  optimal. Generated geometry and scoring must make both policies fail in
  simulation while warnings preserve fairness.
- **Controls:** drag-to-steer with a large invisible control surface, plus an
  accessible four-button alternative. Avoid rapid discrete swipe recognition.
- **Target session:** 1–4 minutes per survival run.
- **Replay/return hypothesis:** seeded motion routes, near misses, and learning
  to read warnings may support immediate retries. Human testing must show the
  randomness feels readable rather than arbitrary.
- **Proposed content supply:** seeded maze chunks, route sequences, hazards, and
  risk/reward pickups.
- **Prototype cost:** **low**. Collision, scrolling, and generation are simple;
  tuning fairness, telegraphing, touch latency, and reduced-motion behaviour are
  the material work.
- **Natural monetisation boundary:** after a completed or failed run, never
  during a drift sequence or immediately after a control miss.
- **Portfolio case:** a real-time spatial-survival loop is distinct from the
  current routing and tactical games while remaining cheaper than Canopy
  Intercept.

### IP separation

The original instruction archive explicitly says the game name, software,
audio, graphics, illustrations, and text were claimed as protected
([original instruction transcription](https://worldofspectrum.net/pub/sinclair/games-info/s/Splat.txt)).
The creator links a 2022 remake, and *Splat!* is also listed in a current licensed
Spectrum handheld
([creator's page](https://www.ianandrew.com/copy-of-mined-out),
[2026 handheld list](https://www.hypermegatech.com/home-computer-handhelds/)).
Use none of its title, character, maze, hazards, collectibles, speech, scoring,
or visual identity.

## 3. Core Custodian — counter-tool defence

### What is worth keeping

In *Pssst*, three pest types attack a growing plant and three corresponding
sprays counter them; the wrong spray only stuns a pest. Protecting leaves speeds
growth, pickups help, and the original instructions state an approximately
two-to-five-minute growth time
([original inlay instructions](https://worldofspectrum.net/pub/sinclair/games-info/p/Pssst.txt)).
That is a small but complete defend/triage/grow arc in one arena.

### Original version to prototype

Use a different fiction: a mobile technician keeps a central energy lattice
online while corrosion, static, and heat faults approach through several ports.
Three handheld tools counter different fault states; a mismatched tool delays a
fault but consumes time, while a correct response clears it. Optional charge
cells speed the lattice's repair cycle.

- **Target/player hypothesis:** players who like busy prioritisation may enjoy
  the quick competence fantasy and clear cause/effect. This is untested.
- **Meaningful decisions:** which fault to answer first, whether to use the
  carried tool imperfectly or cross the arena for the correct tool, and whether
  to collect a charge cell while the lattice is exposed.
- **Dominant-policy risk:** camping at the lattice or using one tool repeatedly
  may win. Mixed fault timing, spatially separated tools, recovery costs, and a
  no-idle score model must defeat those policies without demanding frantic
  tapping.
- **Controls:** tap a tool station, then tap a lane/target; direct character
  pathing can be automatic. This keeps the original's five-key movement/fire
  scheme off the phone.
- **Target session:** 3–5 minutes for one repair cycle.
- **Replay/return hypothesis:** changing threat combinations and the tension
  between correct counterplay and travel time may produce frequent retries.
  The three-counter system could instead prove shallow; playtest it before
  adding meta-progression.
- **Proposed content supply:** seeded fault recipes, port layouts, tool side
  effects, and optional high-risk charge cells.
- **Prototype cost:** **very low to low**. One arena, three threat archetypes,
  three tools, growth/health state, pathing, and spawn recipes are enough.
- **Natural monetisation boundary:** repair-complete or lattice-failed result
  screen. Never interrupt an active fault wave or monetise the correct tool.
- **Portfolio case:** it adds real-time single-screen defence with a much lower
  presentation cost than Canopy Intercept.

### IP separation

The archive marks *Pssst* distribution as denied
([archive record](https://worldofspectrum.net/item/0009401/)), and the inlay
asserts rights in the program, packaging, and documentation. Do not use its
title, robot, flower, pests, sprays, compost, leaves, blossom cadence, art,
sounds, arena, or text. Keep only the abstract “match a tool to a threat while
protecting a developing objective” conflict.

## 4. Faultline Climber — moving-gap ascent

### What is worth keeping

*Jumping Jack* starts with eight wraparound horizontal layers and two gaps
moving in opposite directions. The player moves left/right and times jumps
through gaps above while avoiding gaps below; successful jumps add more gaps,
and later screens add upward-moving hazards
([original instructions](https://www.gamesdatabase.org/Media/SYSTEM/Sinclair_ZX_Spectrum/Manual/formated/Jumping_Jack_-_1984_-_Imagine_Software.htm)).
This supplies a tiny three-input ruleset whose geometry changes during play.

### Original version to prototype

Make an abstract faultline ascent: a spark climbs through shifting conductive
bands, wrapping horizontally while openings propagate upward and downward.
Passing an opening charges a multiplier; dropping a band discharges it. Use a
seeded schedule rather than authored screens and telegraph where the next
opening will enter.

- **Target/player hypothesis:** timing-game players may return to chase a clean,
  rhythmic ascent and recover from near falls. This is untested.
- **Meaningful decisions:** jump immediately through a risky opening or wait for
  better alignment; move toward an upward opening while accounting for a lower
  gap; preserve a multiplier versus take a safe recovery line.
- **Dominant-policy risk:** waiting indefinitely, staying in one horizontal
  lane, or spamming jump could dominate. A bounded danger clock, converging gap
  paths, and input buffering should punish those policies without hiding rules.
- **Controls:** left/right touch zones plus one large jump target; buffer one
  jump so a small timing miss is legible rather than arbitrary.
- **Target session:** 2–5 minutes per ascent.
- **Replay/return hypothesis:** readable timing mastery and seeded gap schedules
  may create rapid retries. Generated schedules must change route/timing choices,
  not only gap positions.
- **Proposed content supply:** gap speeds/directions, band effects, hazard
  combinations, and daily seeds. No twenty-screen authored campaign.
- **Prototype cost:** **very low to low**. Band geometry, gaps, one avatar, a
  few hazards, scoring, and deterministic timing tests are sufficient.
- **Natural monetisation boundary:** ascent-complete or failed-run result only.
  Never insert an ad between jumps or sell recovery from a mistimed input.
- **Portfolio case:** a timing climber is distinct and cheap, though less
  strategically deep than the top three.

### IP separation

The original manual explicitly claims the title, mechanics, audiovisual
presentation, and documentation and calls the name a registered trademark. A
remastered emulated edition is currently sold by Pixel Games UK
([current Steam listing](https://store.steampowered.com/app/1978200/Jumping_Jack/)).
Do not use the title, character, poem, unconscious/falling presentation, exact
twenty-screen progression, hazard designs, art, or audio. The abstract spark,
scoring, generated structure, and visual composition must be independently
designed; legal review is prudent before publishing even a mechanically distant
version.

## 5. Orbital Salvage — single-screen collect and launch

### What is worth keeping

The *Jetpac* loop is unusually economical: move through one arena, carry rocket
parts to assemble a ship, collect six fuel pods, take valuables, fight hazards,
and launch to the next destination. Its controls are left, right, thrust, and
continuous fire
([original inlay instructions](https://worldofspectrum.net/pub/sinclair/games-info/j/Jetpac.txt)).
That is a complete collect/defend/escape arc inside one screen.

### Original version to prototype

Use a new zero-gravity salvage premise: tow differently shaped gate modules to
docking rails, energise them with drifting charge cells, then choose when to
evacuate before a debris storm peaks. A one-tap defensive pulse keeps the phone
control budget manageable.

- **Target/player hypothesis:** arcade players may enjoy fluid movement plus a
  greedy “one more pickup before launch” decision. This is untested.
- **Meaningful decisions:** assemble versus defend, take a safe charge versus a
  high-value salvage route, and launch now versus extend the multiplier.
- **Dominant-policy risk:** hovering in one safe location with permanent
  auto-fire could dominate. Resource trajectories, pulse cooldown, storm
  pressure, and score causality must make active routing preferable.
- **Controls:** one-thumb drag for horizontal/vertical thrust and one pulse
  button; test auto-defence only as an accessibility option, not a free optimal
  policy.
- **Target session:** 3–7 minutes per launch cycle.
- **Replay/return hypothesis:** movement mastery, faster assembly, greedier
  salvage, and riskier launch timing may support retries. This needs human and
  same-seed policy evidence.
- **Proposed content supply:** module order, platform geometry, debris mixes,
  changing gravity, and risk modifiers.
- **Prototype cost:** **low to medium**. The arena and entity catalogue are
  small, but simultaneous movement, towing, spawning, and multi-touch need more
  tuning than Core Custodian or Faultline Climber.
- **Natural monetisation boundary:** after the gate launches or the pilot is
  lost. Never pause assembly/charging for an ad.
- **Portfolio case:** it adds a distinct collect/defend/escape loop, but similar
  mechanics remain commercially active under a powerful current rights-holder.

### IP separation

Treat this only as distant mechanical inspiration. The original *Jetpac* is
still commercially included with *Jetpac Refuelled*, published by Microsoft
Studios and developed by Rare
([current Xbox listing](https://www.xbox.com/en-US/games/store/jetpac-refuelled/bps4jrqn2cg5));
the preservation archive marks distribution as denied
([archive record](https://worldofspectrum.net/item/0009362/)). Do not use the
name, Jetman, rocket silhouette, six-pod cadence, enemies, levels, sounds,
visual style, or marketing language. Before production, compare the new loop
and screen composition against the current title, not only the 1983 version.

## Why famous alternatives did not make the top five

- **Mined-Out / Signal Path is the easiest technical build**, but not the best
  next portfolio bet. *Mined-Out* asks the player to cross a hidden minefield
  while each move reports the count in orthogonally adjacent cells; later
  stages add rescues, moving hazards, and trail removal. Creator Ian Andrew
  stressed that a safe route could always be deduced without guessing
  ([creator interview](https://www.wizwords.net/the-making-of-mined-out),
  [creator's page](https://www.ianandrew.com/mined-out)). A fresh signal-field
  version could be generated and solver-validated cheaply, but its commercial
  distinctness and return pull are weaker hypotheses because this repository
  already contains two grid-routing games. Keep it as the fallback if the sole
  objective becomes minimum implementation time.
- **Chaos and Maziacs** offer excellent systemic variation, but both land near
  the portfolio's existing tactical/exploration territory. *Chaos* also needs
  phase rules, a spell/status catalogue, AI, tooltips, and extensive balance
  work; its original manual allows two to eight wizards and estimates five to
  thirty minutes depending on player count
  ([original manual](https://worldofspectrum.net/pub/sinclair/games-info/c/Chaos.pdf)).
  The creator's current studio explicitly connects the original to *Chaos
  Reborn*, increasing identity risk
  ([Snapshot Games](https://www.snapshotgames.com/team/j-gollop-bio)).
- **Precision platformers** such as *Manic Miner*, *Jet Set Willy*, and
  *Chuckie Egg* are mechanically implementable in Flame, but their value is
  concentrated in tuned jump physics and many authored screens. Virtual phone
  controls also make their original precision less forgiving. The *Chuckie
  Egg* archive, for example, classifies it as a platform game with up to four
  competing players and player-selected keys or joystick
  ([archive record](https://worldofspectrum.net/item/0000958/),
  [instruction transcription](https://worldofspectrum.net/pub/sinclair/games-info/c/ChuckieEgg.txt)).
- **Isometric adventures** such as *Knight Lore*, *Head Over Heels*, and
  *Highway Encounter* add occlusion, depth-ordering, collision ambiguity, and
  substantial handcrafted map/puzzle work. Their distinctive screen
  composition also increases clone-comparison risk.
- **Simulation-heavy classics** such as *Skool Daze* and *Elite* are compelling
  because of interacting systems, but recreating enough NPC behaviour, world
  state, content, and UI to expose that appeal is not an “easy” factory game.

## IP rule for all five

Age and archive availability do not mean a game is free to clone. UK IPO
guidance says copyright protects the expression rather than the underlying idea,
while software, art, music, recordings, and other game elements can each be
protected ([UK IPO basics](https://www.gov.uk/government/publications/ip-basics/ip-basics)).
WIPO likewise describes video games as complex works combining software and
audiovisual elements, with treatment varying by jurisdiction
([WIPO video-games overview](https://www.wipo.int/en/web/copyright/activities/video_games)).

Practical rule:

1. Borrow only a high-level conflict or interaction pattern.
2. Write all code independently and create a different objective, fiction,
   nouns, progression, scoring, tuning, UI composition, art, animation, audio,
   text, and level/generation data.
3. Do not use historic screenshots or binaries as runtime assets or trace them
   into new assets.
4. Do a fresh product-name search before naming approval; EUIPO provides
   eSearch plus and TMview across EU and participating national offices
   ([EUIPO search tools](https://www.euipo.europa.eu/en/search-ip)).
5. If the accepted prototype still looks or plays like a recognisable remake,
   obtain specialist legal advice or redesign it before external publication.

This note is product/technical research, not legal advice or a completed rights
clearance.

## Recommendation and stopping point

Prototype **Canopy Intercept** first as a one-screen, fixed-seed greybox with:

- horizontal drag steering and hold-to-scan;
- three short sectors, one bank/continue checkpoint, and instant replay;
- tree-band collision, two target trajectories, scan decay, and causal scoring;
- deterministic rules with the clock and random source injected;
- same-seed simulations for idle, centre-and-hold, fixed steering, random
  steering, and an intended target-seeking policy; and
- a representative phone playtest after those low-skill policies demonstrably
  lose.

Stop before art production, progression, monetisation, or release integration.
The prototype gate should answer one question: **does leaving a safe corridor
to acquire and bank moving targets create voluntary “one more sector” pull on a
phone?** Code and policy simulation cannot answer that appeal question. If
human play does not support it, move to Drift Maze rather than hiding a weak
loop under progression or polish.
