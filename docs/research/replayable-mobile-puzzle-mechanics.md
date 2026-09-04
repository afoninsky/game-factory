# Replayable mobile puzzle mechanics

Status: retained historical design research for Route Forge, researched
2026-08-31. It is not a current candidate queue, workflow, or implementation
instruction. New game work enters through `$games-factory` and uses the active
Obsidian candidate queue.

## Outcome

This research identifies **18 distinct mechanic families** that can plausibly be
reduced to a small, offline, portrait touch game. They are deliberately not
ranked. The evidence supports a screening rule: advance mechanics that repeatedly
offer understandable, consequential choices; make improvement legible; and can
generate or remix valid situations without depending on compulsion-oriented
rewards.

“Addictive” is treated here as voluntary replay driven by mastery, discovery,
and satisfying system response—not pressure, artificial waiting, streak loss,
or variable-ratio monetization. This interpretation follows original game-
motivation research linking in-game autonomy and competence with enjoyment,
preference, and intended future play, and first-party design guidance arguing
for intrinsically rewarding play instead of timers, notifications, collectible
pressure, and similar compulsion hooks
([Ryan, Rigby, and Przybylski, 2006](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf),
[Mini Metro: When Less is More](https://www.gdcvault.com/play/1024250/-Mini-Metro-When-Less)).

This note is evidence for a later product decision. It does not select a final
mechanic or a top three.

## Method and scope

The research question was: which mechanic families can support repeatable,
challenging, short-session play while remaining feasible for one deterministic
Flutter/Flame game?

Sources were limited to:

- original empirical research papers;
- official game rules and first-party source code;
- first-party developer talks, postmortems, and product documentation; and
- original technical papers describing a puzzle domain.

Secondary reviews, popularity lists, app-store clones, retention playbooks, and
unsourced claims about “addiction” were excluded. A source proves the stated
rule, implementation, or observed research result; the Games Factory fit and
originality notes are explicitly design inferences rather than claims that the
source endorses a future game.

Each family was screened against these project constraints:

- one-thumb or simple drag/tap control on a portrait phone;
- a compact state that can be serialized and replayed from a seed;
- deterministic rules independent of rendering and frame timing;
- meaningful choices, rising mastery, and a clear action-to-payoff chain;
- sessions that can reach a result quickly but permit repeated attempts; and
- a concept that can be transformed into an original objective, topology,
  vocabulary, and visual identity rather than reproducing an identifiable game.

“Repeatable” does not require one endless mode. The official Tetris mobile
description demonstrates that one ruleset can expose both a few-minute Quick
Play mode and an endless Marathon mode, while remaining available offline
([official Tetris mobile product page](https://tetris.com/products/video-game/tetris)).
For this project, either bounded seeded runs or score-attack runs are valid if
the player can immediately understand why another attempt could go better.

## Evidence-backed design principles

### 1. Build around autonomy and competence, not activity

Across four studies, perceived in-game autonomy and competence were associated
with enjoyment, game preference, and changes in well-being; in the online-player
study, autonomy, competence, and relatedness independently predicted enjoyment
and future play. The same paper associates intuitive controls with autonomy and
competence, and describes ongoing optimal challenges, skill acquisition, and
positive feedback as competence-supporting conditions
([Ryan, Rigby, and Przybylski, 2006](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf)).

Games Factory implication: a valid turn must not merely change the board. It
should express a choice among plausible alternatives, reveal a consequence, and
help the player form a better model for the next turn or run.

### 2. Preserve genuine choice at the smallest difficulty

The official Flood rules require at least three colors because two colors leave
only one legal move at every stage and therefore no choice. Its difficulty is
then controlled by a solver-derived move limit
([Flood manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flood.html)).

Games Factory implication: count strategically distinct options, not just touch
targets. A tutorial board can be easy, but it still needs at least one decision
whose consequences differ.

### 3. Raise mastery gradually; do not equate difficulty with pressure

The original game-motivation study frames competence as feeling challenged but
not overwhelmed and identifies ongoing optimal challenge as a support for
intrinsic motivation
([Ryan, Rigby, and Przybylski, 2006](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf)).
Subset Games' first-party *Into the Breach* postmortem warns that puzzle-game
difficulty has an “unsolvable” cliff and explicitly notes that easy situations
can still be fun
([postmortem slides](https://media.gdcvault.com/gdc2019/presentations/Into%20the%20Breach%20Postmortem%20Final.pdf)).

Games Factory implication: scale the reasoning burden—branching choices,
look-ahead, interacting constraints, or efficiency target—before adding speed.
Use a clock only when timing is itself the chosen skill.

### 4. Prototype the system response, not the theme

The MDA paper separates mechanics, the dynamics they produce during play, and
the resulting player experience; it cautions that small mechanical changes can
cascade through those layers
([Hunicke, LeBlanc, and Zubek, 2004](https://www.cs.northwestern.edu/~hunicke/MDA.pdf)).
Patrick Traynor's first-party *Patrick's Parabox* talk is explicitly system-
centric and covers mechanic iteration, puzzle construction, and playtesting in
service of showcasing the recursive system
([GDC 2024 talk](https://www.gdcvault.com/play/1034415/System-Centric-Puzzle-Design-in)).

Games Factory implication: a proposed design should state the recurring
decision and its payoff in one sentence. Theme, animation, and progression
cannot rescue a loop that produces no interesting dynamics in a grey-box test.

### 5. Make cause, progress, and payoff visible

The motivation study found that perceived intuitiveness of controls was related
to autonomy, competence, and presence, and treated easy-to-master controls as
part of the player's “price of admission”
([Ryan, Rigby, and Przybylski, 2006](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf)).
Several official rule sets pair a simple action with an immediately legible
state change: Net highlights the portion connected to the center, Same Game
collapses the board after a removal, and Flood visibly grows one connected
region
([Net manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/net.html),
[Same Game manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/samegame.html),
[Flood manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flood.html)).

Games Factory implication: preview affected cells or paths, animate the exact
state transition briefly, and expose why a move scored, failed, or improved the
position. Sound and haptics may reinforce that proof but must not be its only
channel.

### 6. Treat deterministic generation and solvability as product features

Simon Tatham's collection can reconstruct the same puzzle from a descriptive
game ID or random seed, preserves full history in saves, and exposes command-
line generation; the manual also warns that a seed may change meaning when a
generator version changes
([common-features manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/common.html)).
Individual generators can guarantee properties such as a unique Net solution,
a fully deducible Mines board, or at least one Same Game solution
([Net manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/net.html),
[Mines manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/mines.html),
[Same Game manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/samegame.html)).

Games Factory implication: persist a versioned full puzzle description for
long-lived saves and a seed for compact reproduction. Every generated challenge
should carry solver or construction evidence for its promised properties.

### 7. Separate an endless supply from meaningful replay

Pattern and Rectangles both automatically generate an inexhaustible supply, but
their manuals also expose the trade-off: generated Pattern boards lose the
meaningful reveal image, and generated Rectangles may have lower design quality
than handcrafted puzzles
([Pattern manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/pattern.html),
[Rectangles manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/rect.html)).

Games Factory implication: procedural quantity is insufficient. A generator
needs measurable quality filters, a readable difficulty signal, and a satisfying
completion payoff. A small set of authored templates with seeded variation may
outperform unconstrained random generation.

### 8. Prefer intrinsic feedback over compulsion scaffolding

The first-party *Mini Metro* design talk calls out timers, rewards, particle
overload, collectibles, notifications, and sharing bribes as techniques that can
play on compulsions, and argues that a captivating experience can instead be
built around an intrinsically rewarding design and a disciplined visual language
([Mini Metro: When Less is More](https://www.gdcvault.com/play/1024250/-Mini-Metro-When-Less)).

Games Factory implication: use fair restarts, personal bests, solution quality,
new rule interactions, and visible mastery. Do not use streak loss, expiring
energy, deceptive urgency, or rewards disconnected from play quality.

## Mechanic families

The table is intentionally **unordered**. “Fit” and “risk” are Games Factory
inferences from the sourced rules and the local product constraints, not
rankings or evidence of market demand.

| Mechanic family | Essential decision and payoff | Primary evidence | Games Factory fit and deterministic shape | Main risk and originality direction |
| --- | --- | --- | --- | --- |
| Falling-piece packing under rising tempo | Rotate and place a current piece while trading immediate line completion against future surface quality; a completed row disappears, while an overfilled skyline ends the run. | Official rules specify a procession of falling pieces, rotation/movement/drop, horizontal line completion, increasing speed, and skyline failure ([Tetris: About](https://www.tetris.com/about)). The current official mobile product offers Quick Play, Marathon, offline play, score attack, and line-clear objectives ([official product page](https://tetris.com/products/video-game/tetris)). | Integer grid, current/next piece, input queue, and fixed-step clock are straightforward to seed and replay. It naturally provides a short mode and a mastery-heavy score mode. | Extremely identifiable rule and presentation bundle. Do not reproduce the seven-piece set, Matrix/Skyline terminology, scoring, trade dress, or exact tempo curve; use a different topology, inventory economy, objective, and loss model if borrowing packing pressure. |
| Global slide-and-merge | Choose one global direction that compresses every tile; equal-valued neighbors merge, increase score, and make room, but each effective move also adds uncertainty and can exhaust the board. | The original 2048 interface states that equal tiles merge, while its source moves the full grid in one of four directions, awards the merged value, adds a random tile after an effective move, and ends when neither space nor a merge remains ([official interface source](https://github.com/gabrielecirulli/2048/blob/master/index.html), [original game-state source](https://github.com/gabrielecirulli/2048/blob/master/js/game_manager.js)). The author's README identifies the project's inspirations and clone lineage ([original README](https://github.com/gabrielecirulli/2048/blob/master/README.md)). | A four-action state machine is small, portrait-friendly, and highly testable. A seeded spawn stream permits exact run replay and counterfactual tests. | High clone risk and shallow early choices if copied directly. Change the combination algebra, movement topology, spawn contract, win condition, and information model; do not present powers-of-two tiles on a 4×4 board. |
| Rotate-in-place network reconstruction | Rotate local connectors so every tile joins one network without loops; each orientation can satisfy nearby edges while creating or resolving global contradictions. | Net starts from a connected network, randomizes tile rotations, requires a fully connected loop-free solution, highlights the region connected to the center, and can enforce uniqueness; barriers and wrapping vary the constraint structure ([Net manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/net.html)). | Bitmask ports on a compact grid yield pure rotation transitions, cheap connectivity checks, and solver-backed generation. Touch is one tap per rotation, with long-press available for a lock/note affordance. | A static “rotate pipes” presentation is familiar and may feel like homework. Give connectivity an active consequence—powering, synchronizing, or rescuing moving tokens—and invent a non-pipe visual language and topology. |
| Push-only transport with deadlocks | Move through free space to push objects onto goals; every push changes access and may irreversibly make a level unsolvable, so the player plans order and staging space. | The original research domain defines a grid maze with movable stones and goals where the player can push but never pull; research identifies unsolvable deadlock states as a defining search difficulty ([Pereira et al., 2016](https://webdocs.cs.ualberta.ca/~holte/Publications/ijcai2016-sokoban.pdf), [Junghanns and Schaeffer, 1998](https://cdn.aaai.org/AAAI/1998/AAAI98-059.pdf)). | Small boards, tap-to-path movement, bounded pushes, and a reverse-generated solver can produce compact portrait levels. “Pushes used” is a transparent mastery metric. | Direct warehouse/crate/goal styling would be an obvious clone, and accidental deadlocks can feel punitive. Use a different interaction verb and setting, preview irreversible danger, allow instant undo, and generate from solved states with deadlock checks. |
| Forced-motion route planning | Choose a direction, then commit while the token travels until a wall or stop intervenes; plan the order of pickups and stopping positions while avoiding hazards. | Inertia allows orthogonal or diagonal starts, continues movement until a wall or stop, collects gems without stopping, and treats contact with a mine as fatal ([Inertia manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/inertia.html)). | Eight discrete actions, static obstacles, and deterministic travel rays form a very small rules engine. A run can be a 30–120 second route with move-count or no-rewind goals. | Sparse levels can solve themselves, while dense levels can hide reachability. Use a solver to enforce multiple early choices and bounded look-ahead; change the object set, movement topology, and objective rather than recreating gems/mines/stops. |
| Simultaneous neighborhood toggling | Trigger one cell knowing that a defined neighborhood flips with it; solve the global target by reasoning about overlapping local effects. | Flip changes the selected square and associated squares, can use the standard cross neighborhood or a different random shape for every square, and has an all-lit goal ([Flip manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flip.html)). | Boolean vectors and XOR-like transitions are deterministic, compact, and exhaustively testable on small grids. Move minimization creates a replay target beyond mere completion. | The classic cross pattern is instantly recognizable and can become mechanical once learned. Use asymmetric authored influence glyphs, evolving target patterns, or limited charges, while always previewing affected cells. |
| Cluster removal with gravity and collapse | Remove a contiguous same-type group, balancing a tempting large immediate score against the future adjacency created when cells fall and columns close. | Same Game removes connected color regions, rewards larger groups, applies downward then sideways collapse, wins on a clear board, and loses when only isolated cells remain. Color count controls difficulty, and generation can guarantee at least one solution ([Same Game manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/samegame.html)). | Flood fill, collapse, score, and terminal checks are simple pure functions. A known solution can certify solvability, while alternate removal orders naturally support score and efficiency replay. | Generic colored blocks read as a commodity clone, and greedy taps may dominate weak boards. Use typed entities with interaction consequences, limited removals, or a secondary spatial objective; ensure the first move has several non-equivalent groups. |
| Controlled flood expansion under a move budget | Choose the next state/color of one connected territory to absorb adjacent regions; plan a sequence that covers the board before the move limit. | Flood grows the top-left connected region by a chosen color, asks for full coverage in as few moves as possible, derives its limit from an internal solver, and requires at least three colors because two remove all choice ([Flood manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flood.html)). | One tap selects a state; the transition is a deterministic flood fill. Solver length gives a direct difficulty and mastery measure, and small grids fit short sessions. | Plain recoloring has weak fantasy and may be inaccessible by color alone. Use symbols plus color, a different adjacency graph, and a payoff in which claimed regions visibly activate a larger system. |
| No-guess hazard deduction | Reveal safe cells and mark hazards by combining local count clues; a mistake has a clear consequence, while deductions can unlock large safe regions. | Mines hides hazards, reveals the count in eight neighboring cells, loses on a hazard, auto-expands zero regions, and by default generates boards that can be completely deduced without guessing ([Mines manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/mines.html)). | A seeded layout plus a deterministic deduction verifier supports reproducible, fair boards. Tap/long-press input and small portrait grids are feasible. | The minefield vocabulary and exact eight-neighbor rules are strongly familiar; mis-taps can feel unfair. Change the clue relationship or graph, use safe two-step marking, and retain the no-guess guarantee rather than copying the skin. |
| Run-length binary deduction | Decide whether each cell is filled or empty so ordered row and column run clues are simultaneously true; completion can reveal a larger pattern. | Pattern specifies ordered run lengths for every row and column and binary cell states. Its automatic generator gives an unlimited supply but produces random groupings rather than meaningful pictures ([Pattern manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/pattern.html)). | Bit rows, clue derivation, and a line solver are deterministic and testable. Drag painting suits touch if zoom is unnecessary on the chosen grid size. | Random solutions weaken payoff; authored images create a content treadmill. Build solutions from small combinable motifs, reveal an animated machine/state rather than copied pixel art, and filter for logical solvability and clue quality. |
| Single-loop edge deduction | Mark or reject edges so one non-branching, non-crossing loop satisfies local edge-count clues; local certainty gradually closes a global route. | Slitherlink's official rules require a single non-branching, non-crossing loop and use numbers to specify surrounding edge counts ([Nikoli Slitherlink rules](https://www.nikoli.co.jp/en/puzzles/slitherlink/)). Loopy demonstrates that the same rule family works on square, triangular, hexagonal, and more exotic grids ([Loopy manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/loopy.html)). | Edge-state taps, degree checks, union/find loop checks, and solver-backed generation are deterministic. Alternate tilings provide a path to an original portrait geometry. | Dense edge tapping is error-prone on phones and exact square-grid presentation is familiar. Use larger nodes, a compact non-square graph, previewed gestures, and a thematic completion event driven by the closed circuit. |
| Arithmetic-cage Latin constraints | Assign values so every row and column is unique while each irregular cage satisfies an arithmetic clue; deductions propagate across two constraint systems. | Keen combines row/column uniqueness with addition, multiplication, subtraction, or division cages; its generator exposes grid-size and multiple reasoning difficulty levels, with backtracking reserved for the highest level and unique solutions retained ([Keen manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/keen.html)). | A constraint model and solver can generate, rate, and verify small boards. Tap-to-select plus a fixed number rail avoids keyboard dependence in portrait. | Numeric entry and pencil marks can feel like worksheet UI, and established KenKen presentation is recognizable. Replace digits with a small symbolic resource algebra or spatial operators while preserving cross-constraint reasoning. |
| Exact-area partitioning | Draw boundaries that partition every cell into rectangles, each containing one clue whose value equals its area; candidate regions compete for shared space. | Rectangles requires every region to be rectangular, contain exactly one clue, and match that clue's area. It generates arbitrary sizes, can enforce uniqueness, and exposes a parameter that changes the balance of large and small regions ([Rectangles manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/rect.html)). | Candidate rectangles can be enumerated, making generation and uniqueness checks tractable on small grids. Dragging a rectangle is direct touch input with a satisfying shade/fill confirmation. | Large ambiguous regions can require imprecise drags and procedural boards may be less elegant than authored ones. Snap gestures to candidates, reject ambiguous inputs, and use a distinct objective such as allocating modules with visible post-solve behavior. |
| Gap-based sliding permutation | Move only through one empty space, choosing temporary disorder to bring every tile to a target order or arrangement. | Fifteen uses a grid with one empty cell, permits adjacent tiles to slide into it, and targets a fixed numerical ordering; width and height are configurable ([Fifteen manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/fifteen.html)). | Pure permutation state, legal-move generation, and scramble-by-legal-moves guarantee reachability. Swipe or tap controls are compact and deterministic. | The traditional numbered board has little novelty and long solutions can outlast a short session. Use a smaller irregular graph, multi-cell movement effects, and a semantic arrangement payoff rather than a numbered 4×4 recreation. |
| Arrow-constrained sequence linking | Link every cell into one ordered chain while respecting each cell's permitted direction; joining one chain constrains both its predecessor and successor ranges. | Signpost requires a continuous numbered sequence across the grid, constrains each successor to the direction of the current cell's arrow, supports drag linking, and propagates known or temporary chain labels as links form ([Signpost manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/signpost.html)). | A directed candidate graph, path-cover constraints, and chain propagation fit a deterministic engine. Dragging endpoints can feel like physically weaving a route. | Dense arrows and temporary labels can overload a phone screen. Limit directions, emphasize only legal destinations on selection, and use an original graph/objective rather than reproducing a full rectangular arrow puzzle. |
| Telegraphed-threat displacement micro-tactics | See all imminent attacks, then use a small action budget to move, block, redirect, or exploit them; success comes from turning several threats into one efficient response. | Subset Games describes *Into the Breach* as minimalist turn-based combat in which all enemy attacks are telegraphed and the player analyzes them for a counter each turn; each attempt presents a new generated challenge ([official game page](https://subsetgames.com/itb.html)). Its first-party postmortem discusses RNG and puzzle difficulty as explicit design decisions ([GDC postmortem](https://www.gdcvault.com/play/1025772/-Into-the-Breach-Design)). | Reduce the family to one portrait board, one player action per turn, a few deterministic threat intents, and a bounded survival objective. The complete turn can be simulated before animation and verified from a seed. | Units, weapons, upgrades, and campaigns would exceed a small game. Keep only telegraph–counter–resolution, use abstract routing interactions rather than mech combat, and cap content to composable threat rules. |
| Constrained network load balancing | Draw and redraw a limited route network while demand nodes appear and traffic flows automatically; decide where scarce lines and capacity produce the largest resilience gain. | Dinosaur Polo Club describes drawing lines between stations, redrawing them as new stations open, allocating limited resources, and sustaining an increasingly busy city ([official Mini Metro page](https://dinopoloclub.com/games/mini-metro/)). Its press kit describes dynamically growing cities, multiple modes, upgrades, and daily/weekly challenge variants ([first-party press kit](https://dinopoloclub.com/press/mini-metro/)). | A small event-driven graph can remain deterministic with a seeded demand schedule and fixed simulation ticks. Short runs can end at a visible overload threshold while replays invite better route edits. | A real-time simulation, routing UI, and balancing model are materially larger than a static puzzle, and subway-map styling is identifiable. Use a different transported entity/topology, pause during edits, and prove a tiny three-resource model before adding progression. |
| Physical rule rewriting | Rearrange rule tokens that define properties and relationships, causing the same objects to acquire new behavior and opening solutions through semantic reinterpretation. | Hempuli describes rules as physical objects in the game world that players manipulate to change behavior and create surprising interactions ([official Baba Is You page](https://www.hempuli.com/baba/)). The developer's implementation talk focuses on parsing in-world sentences and the data structure required to support changing rules ([GDC 2020 talk](https://www.gdcvault.com/play/1026628/Reading-the-Rules-of-Baba)). | A deliberately tiny grammar—two subjects, a few properties, and one relation—can be a deterministic symbolic state machine. It offers strong discovery and visible “aha” payoffs. | Combinatorial interactions, solver complexity, and authored-level demand can exceed a one-game scope. Do not imitate the noun–IS–property syntax or visual style; prototype one original rule-manipulation verb and reject the family if it needs a broad grammar to become interesting. |

## Implications for Games Factory

### Candidate design contract

Every proposed prototype should specify all of the following before gameplay
implementation:

1. **Recurring consequential choice:** what alternatives the player compares on
   almost every turn, and how choosing one closes or opens future options.
2. **Visible payoff:** what immediately changes when the choice is good—route
   closure, threat cancellation, territory growth, cascade, solved subgoal, or
   improved efficiency—and how the game explains it without relying on audio.
3. **Mastery axis:** the skill that improves across runs, such as look-ahead,
   constraint propagation, spatial staging, route efficiency, or multi-threat
   combination.
4. **Failure with agency:** the state the player can learn to prevent. A random
   unwinnable board or an untelegraphed failure is not a challenge contract.
5. **Replay variation:** seeded layout, offer order, demand schedule, topology,
   or rule combination; random cosmetics do not count.
6. **Originality delta:** at least the objective, state topology, interaction
   verb, information structure, and visual vocabulary must be considered as a
   bundle. If the result is still named most clearly by another game's title,
   the design has not moved far enough.

### Grey-box evidence to require

Before visual polish, a candidate should pass a small deterministic harness:

- the same versioned seed recreates the exact initial state and event stream;
- every accepted input produces one inspectable state transition, and no-op or
  illegal input explains itself;
- generated bounded puzzles carry a verified solution or construction trace;
- any “no guessing,” uniqueness, move-limit, or reachability promise is checked
  by code rather than assumed;
- save/restore at every turn boundary reproduces the same future outcomes;
- at least two strategically different legal options exist in representative
  early, middle, and late states;
- one complete run reaches a result in a short device session, followed by an
  immediate restart with a clear reason to try a different plan; and
- a playtest can ask “what were you deciding?” and receive an answer about the
  game state, not merely “where to tap.”

Simon Tatham's versioned game IDs, seed behavior, generation CLI, history-
preserving saves, and solver hooks demonstrate that reproducibility can coexist
with a large supply of puzzle instances
([common-features manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/common.html)).
They are an implementation precedent, not a recommendation to copy the
collection's individual games.

### Scope controls for a small Flutter/Flame game

- Keep authoritative rules in plain Dart as an immutable or transaction-like
  state transition. Flame should visualize time and feedback, not own puzzle
  correctness.
- Prefer one board, one primary gesture, one secondary support gesture, and one
  mastery metric in the first prototype.
- For generated puzzles, begin with constructive generation from a valid solved
  state; add solver-rated difficulty only after the core decision is enjoyable.
- Prefer bounded rule composition over handcrafted level volume. Pattern and
  Rectangles show that unlimited generation is technically possible while still
  leaving quality and payoff problems to solve
  ([Pattern manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/pattern.html),
  [Rectangles manual](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/rect.html)).
- Keep randomness visible or reconstructible. *Into the Breach* is a useful
  precedent for combining generated attempts with fully telegraphed immediate
  threats, but a small prototype should use far fewer interacting systems
  ([official game page](https://subsetgames.com/itb.html)).
- Reward competence with readable outcomes, efficient solutions, and fair
  personal bests. Avoid coercive return loops; the first-party *Mini Metro*
  design talk provides the applicable ethical direction
  ([GDC 2017 talk](https://www.gdcvault.com/play/1024250/-Mini-Metro-When-Less)).

### Questions for later synthesis

Current concept work should compare candidate combinations—not isolated skins—
against these questions without treating this historical note as a ranking:

- Does the first move already require a meaningful trade-off?
- Can a player explain both the immediate goal and why a better line exists?
- Is the satisfying event caused by the player's reasoning rather than an
  arbitrary reward animation?
- Can difficulty rise through richer interactions before speed or punishment?
- Can a generator prove fairness and still produce materially different plans?
- Can the complete mechanic be taught by one guided action and one counterexample?
- Does the transformed design have its own objective, topology, terms, and
  visual identity?
- Can one developer implement the solver/generator, UI, accessibility, audio,
  save model, tests, and polish without a content treadmill?

## Sources

All sources below are primary sources used above; accessed 2026-08-31.

### Research and design frameworks

- Richard M. Ryan, C. Scott Rigby, and Andrew Przybylski,
  [“The Motivational Pull of Video Games: A Self-Determination Theory Approach”](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf),
  original empirical paper, 2006.
- Robin Hunicke, Marc LeBlanc, and Robert Zubek,
  [“MDA: A Formal Approach to Game Design and Game Research”](https://www.cs.northwestern.edu/~hunicke/MDA.pdf),
  original design/research framework, 2004.
- Patrick Traynor,
  [“System-Centric Puzzle Design in Patrick's Parabox”](https://www.gdcvault.com/play/1034415/System-Centric-Puzzle-Design-in),
  first-party GDC talk, 2024.
- Matthew Davis / Subset Games,
  [*Into the Breach* design postmortem](https://www.gdcvault.com/play/1025772/-Into-the-Breach-Design)
  and [slides](https://media.gdcvault.com/gdc2019/presentations/Into%20the%20Breach%20Postmortem%20Final.pdf),
  first-party GDC material, 2019.
- Jamie Churchman,
  [“Mini Metro: When Less is More”](https://www.gdcvault.com/play/1024250/-Mini-Metro-When-Less),
  first-party GDC talk, 2017.
- Arvi Teikari,
  [“Reading the Rules of Baba Is You”](https://www.gdcvault.com/play/1026628/Reading-the-Rules-of-Baba),
  first-party GDC talk, 2020.

### Official rules, first-party code, and original domain papers

- The Tetris Company,
  [official rules overview](https://www.tetris.com/about) and
  [official mobile product description](https://tetris.com/products/video-game/tetris).
- Gabriele Cirulli,
  [original 2048 README](https://github.com/gabrielecirulli/2048/blob/master/README.md),
  [interface/rules source](https://github.com/gabrielecirulli/2048/blob/master/index.html),
  and [game-state source](https://github.com/gabrielecirulli/2048/blob/master/js/game_manager.js).
- Simon Tatham,
  [common features and game IDs](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/common.html),
  [Net](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/net.html),
  [Fifteen](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/fifteen.html),
  [Rectangles](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/rect.html),
  [Pattern](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/pattern.html),
  [Mines](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/mines.html),
  [Same Game](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/samegame.html),
  [Flip](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flip.html),
  [Loopy](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/loopy.html),
  [Inertia](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/inertia.html),
  [Keen](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/keen.html),
  [Signpost](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/signpost.html),
  and [Flood](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/doc/flood.html)
  manuals.
- Nikoli,
  [official Slitherlink rules](https://www.nikoli.co.jp/en/puzzles/slitherlink/).
- Andreas Junghanns and Jonathan Schaeffer,
  [“Single-Agent Search in the Presence of Deadlocks”](https://cdn.aaai.org/AAAI/1998/AAAI98-059.pdf),
  original Sokoban search paper, 1998.
- André G. Pereira, Robert Holte, Jonathan Schaeffer, Luciana S. Buriol, and
  Marcus Ritt,
  [“Improved Heuristic and Tie-Breaking for Optimally Solving Sokoban”](https://webdocs.cs.ualberta.ca/~holte/Publications/ijcai2016-sokoban.pdf),
  original research paper, 2016.
- Subset Games,
  [official *Into the Breach* game page](https://subsetgames.com/itb.html).
- Dinosaur Polo Club,
  [official *Mini Metro* page](https://dinopoloclub.com/games/mini-metro/) and
  [first-party press kit](https://dinopoloclub.com/press/mini-metro/).
- Hempuli,
  [official *Baba Is You* page](https://www.hempuli.com/baba/).
