# Short-session Android candidate refresh

Status: research complete; live evidence checked 2026-09-02.

## Outcome

This refresh changes the evidence behind the shared candidate queue in two
important ways:

1. **Checkout Blitz and Signal Flags Sprint no longer have the distinct market
   gaps claimed by the 2026-08-31 snapshot.** Close Android products now surface
   for both concepts, including one that implements Checkout Blitz's simulated
   miss-and-replan differentiator and one that implements Signal Flags Sprint's
   timed recognition, reverse identification, mastery tracking, and ad-unlocked
   drills. Beta Recall's generic watch-and-replay route mechanic also has a
   current direct listing, although the climbing setting remains untested.
2. **There are credible mechanics outside the queue's routing, sorting, packing,
   and knowledge-drill concentration.** The strongest evidence-backed additions
   to screen are compact solitaire tactics, bounded numeric elimination,
   no-guess relational deduction, one-tap precision with a real choice axis, and
   one-shot ricochet puzzles. None is ready to copy: each needs a rules-level
   identity and a cheap replay test.

The current official Play listing for Block Blast still supplies the strongest
live demand signal among the queue's small-game families: the US English page
showed `1B+` downloads, `5.34M` reviews, ads and in-app purchases, offline and
single-player labels, and `#4 top free puzzle` when checked. The rank is a
volatile US storefront observation, and the other figures are cumulative; none
proves retention or a new entrant's prospects
([Google Play listing](https://play.google.com/store/apps/details?hl=en-US&id=com.block.juggle)).

That external market signal does **not** make generic block placement a viable
next candidate. Verified repository history shows Games Factory already built a
playable version of **Signal Loom**: a 9x9 board, a three-piece hand, and two
marked contract cells that had to be cleared within a two-hand window. The
owner recorded `HUMAN G1 KILL` because placing shapes on open cells remained
shallow and the paired-cell contract did not materially change decisions. This
is retained in commit `8353a569d5d0cfdc7e1f91ae9bd9eb00576cfbfa`, file
`games/endless-blocks/docs/design/brief.md`; removal commit
`b00cdfd0ba859105e097a0f72468b9fd02f6302f` confirms that the playable game,
rules, UI, and tests were retired. **Inference:** keep an endless-block slot at
unranked `INCUBATE_RULE` at most, below concrete differentiated survivors.
Explicitly exclude Signal Loom's base loop and target-contract variant. Re-entry
requires a fundamentally different conflict and state transition, not new
targets, scoring, art, or theme on the same placement loop.

## Scope and method

The research question was: what current primary-source evidence should change
selection of a small, offline-first Android game with short sessions, intrinsic
replay pull, low art/content/maintenance cost, and non-disruptive monetization?

Sources were limited to:

- current Google Play policy and Google AdMob implementation/policy pages;
- live Google Play listings, whose download bands, ratings, review counts,
  categories, and publisher-authored descriptions are first-party storefront
  observations;
- original empirical game-motivation research; and
- first-party Games Factory Git history for the implemented Signal Loom rules
  and recorded owner disposition.

No secondary market estimates or popularity articles were used. Store download
bands are cumulative lower bounds, not active users, growth, retention, revenue,
or profitability. A publisher's feature description verifies how that publisher
positions the product; it does not independently verify the feature's quality or
commercial performance. Current ranking labels vary by country, language,
personalization, and time.

“Addictive” is not treated as a store keyword or a compulsion target. Across four
original studies, perceived in-game autonomy and competence were associated
with enjoyment, preference, and future play; intuitive controls, optimal
challenge, skill acquisition, and useful feedback are the relevant design
inputs
([Ryan, Rigby, and Przybylski, 2006](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf)).
Games Factory therefore needs to observe voluntary retry and returning play; a
listing that calls itself “addictive” is not evidence.

## Material changes to the current top niche candidates

The `Verified` column records only current source observations. The `Inference`
column is a Games Factory judgment, not a claim made by the linked product.

| Queue candidate | Verified current evidence | Games Factory inference and queue effect |
| --- | --- | --- |
| **Checkout Blitz** | **Checkout Coach: Darts Trainer**, updated 2026-06-18, describes offline checkout drills from 41–170, weak-finish repetition, a progression ladder, five seeded daily checkouts, X01 sprint, bogey checks, a simulated first-dart scatter that makes the player re-plan, occasional ads, and one-time ad removal. Its listing showed only `50+` downloads at check time ([listing](https://play.google.com/store/apps/details?id=com.tapricot.checkoutcoach)). **My Dart Training**, updated 2026-08-25, showed `1M+` downloads, ads/IAP, and many physical-practice and scoring modes ([listing](https://play.google.com/store/apps/details?hl=en_US&id=at.steirersoft.mydarttraining)). | The former “adaptive simulated miss” gap is occupied almost exactly. The `50+` band neither proves failure nor demand because the listing is young, but it destroys the no-direct-competitor premise. The `1M+` utility validates interest in darts tooling, not a no-board arcade game. The subsequent mechanics hard-gate archives this current loop; a materially different mechanic would be a new candidate. |
| **Signal Flags Sprint** | **Signal Deck**, updated 2026-04-11, describes visual identification, reverse flag selection, memory matching, timed pressure, streak and per-flag mastery tracking, short-ad drill unlocks, and premium unlimited/ad-free access ([listing](https://play.google.com/store/apps/details?hl=en_US&id=com.ejessop.SignalDeck)). **Maritime Academy: ICS Flags** showed `10K+` downloads, `1.32K` reviews, 104 levels, 35 challenges, progressive repetition, offline use, and one-time IAP ([listing](https://play.google.com/store/apps/details?id=digital.dong.maritimeacademy)). **Nautical Flags Helper** still showed `50K+` downloads, a `3.4` rating, and ads ([listing](https://play.google.com/store/apps/details?hl=en_US&id=com.napolovd.nautical.flagshelper)). | Timed recognition/encoding plus respectful ad removal is no longer an obvious gap. Market evidence alone supports demotion; the subsequent mechanics hard-gate makes the stricter canonical disposition `ARCHIVED_REJECTED` because faster factual recall is not a new decision system. If operational material is ever used in a different game, source it from the current IMO International Code of Signals rather than competitor copy; IMO lists the 2005 edition with the 2022 update as current ([IMO](https://www.imo.org/en/ourwork/safety/pages/imo-documents-relevant-to-sar.aspx)). |
| **Beta Recall** | **Remember Path!**, updated 2026-06-13, describes watching a grid route, replaying it without a mistake, quick rounds, handcrafted progression, and an endless escalating mode ([listing](https://play.google.com/store/apps/details?id=de.apposaurus.rememberpath)). Climbing apps such as **Griptonite** show an app-using audience (`100K+` downloads), but focus on real routes, progress, and community rather than this game loop ([listing](https://play.google.com/store/apps/details?hl=en&id=com.griptonite.app)). | The generic mechanic is occupied and the climbing wrapper has no direct game-demand evidence. A climbing skin alone risks being a reskin under the portfolio's own originality rule. The subsequent mechanics hard-gate therefore makes the canonical disposition `ARCHIVED_REJECTED`; a future climbing game needs a different conflict/state transition rather than an A/B-tested skin. |

These findings are especially material because Google Play's policy, effective
2026-05-27, says apps must create unique content or services and disallows apps
that merely provide the same experience or multiple apps with highly similar
functionality, content, and user experience
([Developer Programme Policy](https://support.google.com/googleplay/android-developer/answer/17105854?hl=en-GB_ALL&rd=1)).
Changing nouns, colors, or store metadata is not a sufficient selection thesis.

## Additional mechanic families to add to screening

These are queue inputs, not final rankings or implementation approvals. Proposed
territories deliberately avoid Route Forge's place-and-connect corridor graph
and One Flip Ahead's pre-programmed simultaneous signal network.

### Explicit setting-first collisions to exclude

Fresh settings do not create a market gap when the same verb and fantasy are
already live:

- **Scrapyard magnet collection/sorting is occupied.** Magnet Scrap Sort,
  updated 2026-05-05, is explicitly a tap-fast game about using a scrapyard
  magnet to collect metal and avoid junk; CAR STACK, updated 2026-05-08, already
  combines an electromagnet crane, scrapyard setting, and physics stacking
  ([Magnet Scrap Sort](https://play.google.com/store/apps/details?id=com.GreeXanExclusive.magnetscrapsort),
  [CAR STACK](https://play.google.com/store/apps/details?hl=en_US&id=pok0r.carstack)).
- **Hold/release kite flight is occupied.** Kite Capers: Wind Runner, updated
  2026-08-06, describes a 60-second courier run controlled by holding to climb
  and releasing to dive through gates for a local best score
  ([listing](https://play.google.com/store/apps/details?id=ai.pggame.kitecapers)).
- **One-tap herding is occupied.** Pen It!, updated 2026-08-09, describes fast
  one-tap/joystick sheepdog herding across procedurally generated worlds, ads,
  and one-time ad removal; Herdly, updated 2026-05-21, already uses loop drawing
  to fence target animals under a limited-fence constraint
  ([Pen It!](https://play.google.com/store/apps/details?id=com.purplepandaconsulting.pen_it),
  [Herdly](https://play.google.com/store/apps/details?id=com.foxagile.herdly)).

**Inference:** do not add a magnet scrapyard, hold/release kite, or simple
herding pitch merely because its theme differs from the current queue. A future
concept in any of those settings needs a separately stated conflict, state
transition, objective, and mastery loop, followed by another live collision
search.

### Bounded collision pass on the proposed shortlist

A 2026-09-02 Play search found **no close rule match for Tide Tuner's two
paddles changing wave phase to lift or settle a skiff**; the nearest surfaced
listings balance a skiff by passenger weight or turn phones into coordinated
multiplayer oars, so search silence is only permission to prototype, not proof
of uniqueness ([Skiff Wager](https://play.google.com/store/apps/details?id=com.skiff.wager),
[Sync Or Sink](https://play.google.com/store/apps/details?id=com.SyrupyGames.SyncOrSink)).
**Fuse Garden has a meaningful adjacent collision:** Flutterburst already uses
taps on a garden grid to prepare plant-pad chain cascades, while Vine Farmer
uses tapped directional pieces to propagate destructive chains; retain only if
mature-only ignition, continuously growing vines, pruning trade-offs, and
persistent ash create decisions those loops do not
([Flutterburst](https://play.google.com/store/apps/details?id=com.pixelis.elunara),
[Vine Farmer](https://play.google.com/store/apps/details?id=com.LooaazoFZLLC.VineFarmer)).
**Lantern Leap collides in title, fantasy, and adjacent action:** a current game
with that exact title already offers one-touch timed travel between floating
lanterns, and another uses the expanded title *Lantern Leap Spirit Path*;
rename it, then validate that trading wick for a wider transfer arc and
releasing between swaying lanterns creates materially different play rather
than another one-touch precision hop
([Lantern Leap](https://play.google.com/store/apps/details?id=com.thebadget.lantern),
[Lantern Leap Spirit Path](https://play.google.com/store/apps/details?id=com.pe58f9c73.complete_arcade_called_lantern)).

| Family and possible distinct setting | Verified source signal | Fit inference | Required cheapest test / stop condition |
| --- | --- | --- | --- |
| **Compact solitaire tactics** — for example, a weather station allocating a tiny visible hand across shelter, power, and forecast risks | **Card Thief** showed `1M+` downloads, ads/IAP, offline play, and a publisher-stated `2 to 3 minutes per game`; its listing describes solitaire risk/reward and roguelike variation, with four heists, 12 equipment cards, and 10 rule-changing characters ([listing](https://play.google.com/store/apps/details?id=com.tinytouchtales.cardthief)). | Best new fit for consequential choice, short complete rounds, seedable deals, mastery, and a natural result boundary. It is not the cheapest: icon/state legibility and rule interactions can become an art/content treadmill. A non-fantasy, non-heist setting helps portfolio variety but is not itself enough differentiation. | Grey-box one 12-card ruleset with three resources and fully visible outcomes. Advance only if at least three strategically distinct choices recur and testers immediately start another deal after both close wins and legible losses. Stop if interest requires unlock trees, dozens of cards, characters, or narrative content. |
| **Bounded number-pair elimination** — for example, balancing cargo weights on a paper manifest rather than clearing an endless abstract digit sheet | **Number Match** showed `50M+` downloads, `576K` reviews, ads/IAP, and a rule set that removes equal pairs or pairs summing to ten, permits adding remaining numbers, and scores clearance and distance; the current listing labels it offline, single-player, and abstract ([listing](https://play.google.com/store/apps/details?hl=en&id=com.easybrain.number.puzzle.game)). | Very low art, localization, and simulation cost with strong cumulative adoption. Risks are commodity positioning, visual scanning instead of planning, unbounded sessions, and weak setting value. A new target algebra, topology, resource limit, or collapse consequence must change decisions. | Prototype 60–120 second seeded boards with no more than two input verbs. Advance only if players can explain a plan beyond “find a pair” and replay to improve efficiency. Stop if the differentiator is a background skin, a metagame, or merely new scoring constants. |
| **No-guess relational deduction** — for example, an archaeological survey using two clue relationships on an irregular field, not mines on an eight-neighbor square grid | **Minesweeper GO** and **Minesweeper – The Clean One** each showed `1M+` downloads, ads/IAP, offline play, and explicit guess-free modes or boards; both were updated in June 2026 ([GO listing](https://play.google.com/store/apps/details?hl=en&id=com.EvolveGames.MinesweeperGo), [Clean One listing](https://play.google.com/store/apps/details?hl=en&id=ee.dustland.android.minesweeper)). | Deterministic state, procedural boards, solver certification, short difficulty bands, and legible mastery fit the factory. Classic mines, flags, square-grid eight-neighbor counts, and first-click conventions are crowded territory. A second clue relation or different graph is needed at the rules level. | Build a solver and 30 small no-guess seeds before presentation. Advance only if every accepted board is logically solvable and the changed clue system is learned in under a minute. Stop if generation needs manual repair or if players describe it only as themed Minesweeper. |
| **One-tap precision with a choice axis** — possible settings include a pottery kiln, harbor crane, or kinetic sculpture; avoid weapons and abstract dot-on-circle trade dress | **Stack** showed `50M+` downloads, ads/IAP, offline single-player play, high-score mastery, and an update on 2026-08-27 ([listing](https://play.google.com/store/apps/details?hl=en-US&id=com.ketchapp.stack)). **aa** showed `50M+`, ads/IAP, offline one-tap timing, and 1,300+ publisher-described levels ([listing](https://play.google.com/store/apps/details?hl=en_US&id=com.aa.generaladaptiveapps)). **Knife Hit** showed `100M+`, ads/IAP, offline play, and a 2026-08-25 update ([listing](https://play.google.com/store/apps/details?hl=en-US&id=com.ketchapp.knifehit)). | The family has durable cumulative adoption, tiny controls, very short failures, local high scores, and low base art. Pure timing offers little autonomy or consequential choice and lives or dies on feel. It only fits if the player sometimes selects lane, payload, orientation, or risk before timing the tap. | Prototype one endless run with deterministic playback and one real pre-tap trade-off. Advance only if choice quality predicts outcome alongside timing and testers attribute failure to learnable timing/choice. Stop if the sole improvement is faster reaction or if polish is doing all the work. |
| **One-shot ricochet / board clear** — for example, strike tuned glass markers in one gesture, with geometry generated from certified solutions | **Okay?** showed `10M+` downloads, a `4.7` rating from `281K` reviews, offline single-player play, and a publisher-described model with no interruption/banner ads and an optional ad only for a hint ([listing](https://play.google.com/store/apps/details?id=de.stollenmayer.philipp.Pop_1_1_Android)). | Strong evidence that a minimal offline puzzle can expose a genuinely voluntary hint-ad moment. Geometry, collision tolerances, and satisfying audiovisual response add more feel work than the state size suggests; handcrafted levels and finger-precision failures are maintenance and trust risks. | Generate from successful trajectories and show an aim preview within a forgiving tolerance. Advance only if 30 seeds span several solution shapes without pixel hunting and players retry misses immediately. Stop if most difficulty comes from sub-pixel aiming or manual level authoring. |
| **Compact generated map skirmish** — for example, seasonal wetland stewardship with adjacent expansion and upkeep, not real-time territory-loop drawing | **Antiyoy Classic** showed `5M+` downloads, a `4.6` rating from `105K` reviews, offline single-player play, simple turn-based rules, and a random-map generator; its developer explicitly says the game has no ads ([listing](https://play.google.com/store/apps/details?id=yio.tro.antiyoy.android)). | Evidence for low-art generated strategy, but not for short sessions or ad acceptance. Opponent AI, economic balance, stalemates, and longer matches make it a larger risk than its presentation suggests. Keep below the five families above. | Time-box a rules-only simulation and cap matches at three minutes. Advance only if a simple deterministic opponent creates varied decisions and matches reach clean outcomes. Stop if fun requires campaigns, diplomacy, many unit types, or sessions too long to form frequent natural breaks. |

### Lower-priority evidence, not a recommended addition

Nonograms have substantial cumulative adoption—**Nonogram.com** showed `50M+`
downloads and `892K` reviews—but its own description emphasizes a large
collection of non-repeating pictures, seasonal events, daily challenges, and
tournaments
([listing](https://play.google.com/store/apps/details?hl=en-US&id=com.easybrain.nonogram)).
Another publisher advertises more than 100,000 unique-solution offline puzzles
([listing](https://play.google.com/store/apps/details?hl=en_US&id=org.popapp.jc)).
That is evidence that the reveal content is part of the product, not evidence
that an unfiltered generator removes the content burden. Keep this family below
no-guess relational deduction unless a procedural reveal system produces
recognizable, satisfying outcomes without an art pipeline.

## Ad-friendly selection rules

The existence of an ad placement must be designed from the session state
machine, not added after a mechanic is chosen.

### Verified policy and platform facts

- Google Play prohibits unexpected full-screen ads during gameplay and at the
  beginning of a level or content segment. It explicitly gives an ad after a
  game's score screen as an example that does not interrupt the user's action,
  and exempts rewarded ads that users explicitly opt into from the unexpected
  interstitial rule
  ([Play ads policy](https://support.google.com/googleplay/android-developer/answer/9857753?hl=en)).
- AdMob says interstitials belong at natural transition points in linear flows
  with clear starts and stops. Its recommended implementation places them
  between stages and warns that showing one after the player has already tapped
  `Next` can be surprising
  ([general guidance](https://support.google.com/admob/answer/6066980?hl=en),
  [recommended placement](https://support.google.com/admob/answer/6201350?hl=en)).
- Rewarded inventory requires clear disclosure of the action and reward, an
  affirmative and unambiguous opt-in, a dismiss/decline path that does not
  interfere with normal use, and delivery of the promised reward
  ([AdMob rewarded policy](https://support.google.com/admob/answer/7313578?hl=en-GB)).
- Google's Android ad APIs expose explicit load-failure callbacks for both
  rewarded and interstitial units
  ([rewarded Android guide](https://developers.google.com/admob/android/rewarded),
  [interstitial Android guide](https://developers.google.com/admob/android/interstitial)).

### Games Factory inferences

1. Prefer candidates with a discrete `PLAYING -> RESOLVED -> RESULTS` sequence.
   A bounded deal, puzzle, or run is safer than an endless activity with no
   player-recognized stopping point.
2. Show the full result and earned payoff before any automatic-ad decision. Do
   not place an ad behind the `Retry`, `Next`, or promised reward tap. Apply a
   portfolio frequency cap; “there is a boundary” is not permission to use every
   boundary.
3. Rewarded value should repair information or one attempt—hint, replay a
   memory sequence, one undo, or one rescue—without making the base game unfair.
   A reward must never be required to reach the normal next round.
4. Offline gameplay must not wait for an ad request. Treat load failure or no
   connectivity as an ordinary state: hide or disable the reward offer with a
   plain explanation, continue immediately, and preserve the same deterministic
   gameplay rules.
5. The `Okay?` listing is a useful product observation: a publisher can make the
   only advertised video opportunity an optional hint and still show a large
   cumulative install band. It is not causal proof that this model generated
   the installs or sufficient revenue.

## Recommended queue effects

These recommendations combine the market refresh with the subsequent canonical
mechanics hard-gate. They therefore use the queue v2 status vocabulary and are
stricter than market collision evidence alone:

1. Move the current **Checkout Blitz** loop to `ARCHIVED_REJECTED`. Its claimed
   differentiator is directly represented on Play, and the remaining checkout
   lookup supplies too little consequential choice. A materially different
   rules pitch would be a new candidate, not a reskin pivot.
2. Move the current **Signal Flags Sprint** loop to `ARCHIVED_REJECTED`. Direct
   alternatives cover the drill and respectful-monetization pitch, while the
   recognition/encoding state still offers one correct action rather than a
   decision system.
3. Move the current **Beta Recall** loop to `ARCHIVED_REJECTED`. Remember Path
   occupies the generic watch-and-replay rule, and a climbing wrapper does not
   cure one-correct-answer recall play. A future climbing game needs a different
   conflict and state transition.
4. Correct the generic endless-block archive recommendation. Games Factory has
   already implemented and owner-killed Signal Loom, including the proposed
   target-cell contract. Keep the broad family unranked as `INCUBATE_RULE`, below
   concrete differentiated survivors; exclude the 9x9 three-piece placement
   loop plus two-cells-within-two-hands contract. Only reconsider a pitch with a
   fundamentally different conflict and state transition that first survives a
   grey-box decision-depth test.
5. Treat compact solitaire tactics and bounded number-pair elimination as the
   best **rules-pitch leads**, followed by no-guess relational deduction,
   one-tap choice-plus-timing, and one-shot ricochet. Do not add a family label
   or setting pair to the active queue. Add only a concrete candidate whose
   objective, information structure, state transition, and mastery loop have
   survived a live collision search and grey-box thought experiment.
6. Preserve portfolio variety by requiring the next three concepts to occupy
   different conflict and presentation territories—for example: spatial
   packing, visible-hand risk management, and timing/dexterity—not three more
   dark graphs, sort vessels, or domain quizzes.

## Evidence still missing before implementation selection

- No Play listing or download band proves voluntary retry, D1/D7 retention,
  revenue, or acquisition cost. The top three must still pass a behavioral
  prototype gate.
- No primary source found provides reliable market size for Checkout Blitz,
  Signal Flags Sprint, or Beta Recall as standalone games. Adjacent utilities
  cannot substitute for representative-player tests.
- A strong block-puzzle market signal coexists with negative first-party
  prototype evidence. Signal Loom's target-contract rule was implemented, not
  merely proposed, and failed the approved decision-impact gate. No replacement
  rule with a fundamentally different conflict has yet survived even a
  grey-box test.
- The new families need portfolio-overlap and generator-quality checks before
  scoring. In particular, “different setting” must not conceal the same state
  machine as Route Forge or One Flip Ahead.
