# Web-game distribution and income

Status: current market and platform research, researched 2026-09-05. Terms,
eligibility, ad products, and payout rules can change; revalidate a platform's
current agreement before submitting a game.

## Outcome

Games Factory can earn income from externally developed HTML5 games, but there
is no dependable "upload once, collect passive income" route. The strongest
channels are curated, revenue depends on retention and geography as much as on
headline revenue share, and almost every advertising portal requires its own
SDK-only build.

The recommended routes are:

1. **Poki first for a deliberately reserved flagship.** It offers the clearest
   premium partnership and unusually useful performance benchmarks, but its
   preferred deal normally takes broad web exclusivity. Pitch it before any
   public web release.
2. **CrazyGames first for a non-exclusive game.** Its 7–21 day Basic Launch is
   the best documented public validation loop. The standard compensation
   percentage is private, so live results and actual payouts—not audience
   claims—must decide whether it works commercially.
3. **Yandex Games and one syndication network after validation.** Yandex adds a
   distinct geographic audience and IAP/advertising options. GameDistribution
   has the clearest aggregator contract; GamePix and GameMonetize advertise
   higher headline shares but expose less complete or less clear public terms.
4. **Treat itch.io, Telegram, Facebook Instant Games, YouTube Playables, and
   Steam as different businesses, not equivalent portals.** They respectively
   require owned community, owned acquisition/operations, partner approval,
   early-access approval, or a packaged desktop product. Newgrounds currently
   has no recurring ad-revenue program and prohibits prompt-generated games.

This is a route-to-market recommendation, not an income forecast. No official
source provides enough comparable data to forecast revenue per game before a
live test.

## Method and interpretation

The comparison uses only official developer documentation, agreements, terms,
SDK documentation, and first-party platform announcements available on the
research date. Platform-reported audience sizes are marketing claims using
different units (players, plays, sites, or Mini App users), are not independently
verified here, and are not used to rank platforms.

"Revenue share" is not a comparable number unless its base is known. For
example, 33% of contractually defined net revenue may be more predictable than
45% of an incompletely defined advertising amount. A useful working model is:

`developer revenue = sessions × qualified ad opportunities × fill rate × eCPM
÷ 1,000 × contractual share − permitted deductions`

This formula is an analytical model, not a platform promise. Session length,
geographic mix, ad demand, consent, eligibility, invalid-traffic adjustments,
format mix, and platform placement all affect the result. Income should be
evaluated as **paid currency per 1,000 sessions**, reconciled to payout receipts,
not estimated from a platform's reach or nominal share.

## Platform comparison

| Platform | Access and distribution | Public economics and payout | License, SDK, and policy constraints | Games Factory assessment |
| --- | --- | --- | --- | --- |
| **Poki for Developers** | Selective application followed by moderation, player-fit and web-fit tests, contract, QA, soft release, and global release ([submission](https://developers.poki.com/guide/share), [testing](https://developers.poki.com/guide/how-testing-works)). Poki reports 100M+ monthly players, but that self-reported reach is not a revenue forecast. | Poki describes an indicative preferred deal of 50/50 for users Poki acquires and 100% to the developer for direct/search/community traffic; the signed agreement controls. A non-exclusive deal is usually a one-time fee with no continuing share ([deal types](https://developers.poki.com/guide/revenue-deal-types), [partnership model](https://developers.poki.com/guide/working-with-poki)). Wire and PayPal are documented, but public docs do not state a universal cadence or minimum ([billing](https://developers.poki.com/guide/payouts-billing)). | Preferred partnerships are normally exclusive on the open web for five years, including Discord and YouTube Playables, while Steam, consoles, and app stores remain open. Monetization is Poki SDK advertising only; no IAP or third-party ads. Builds must support desktop, mobile, and tablet, work in incognito, bundle resources by default, and obtain approval for external services; Google Analytics is not allowed ([monetization](https://developers.poki.com/guide/how-monetization-works), [quality requirements](https://developers.poki.com/guide/requirements-quality), [external resources](https://developers.poki.com/guide/external-resources-policy)). | **First choice for one reserved flagship.** Do not publish that candidate elsewhere before Poki decides. Its documented healthy test floor is 3+ minutes average playtime and 25%+ of plays exceeding three minutes; Poki advises targeting 65%+ conversion and 5+ minutes average playtime, or 10+ minutes for management/simulation ([test benchmarks](https://developers.poki.com/guide/how-testing-works)). |
| **CrazyGames** | Developers worldwide may submit, but publication is curated. Basic Launch runs for at least 7 days and 500 plays, ending after at most 21 days; ads remain off. Strong games progress to monetized Full Launch ([documentation](https://docs.crazygames.com/), [Basic Launch](https://docs.crazygames.com/resources/basic-launch-metrics/)). | The base share is not public. Compensation is calculated monthly from traffic and ad performance/advertiser demand. Tipalti supports wire, ACH/direct deposit, eCheck, and PayPal depending on country; €100 minimum, contractually Net 60, although CrazyGames says it currently targets about the 10th of the next month ([current terms, Article V](https://files.crazygames.com/documents/developer_terms_20250818.pdf), [payouts](https://docs.crazygames.com/payouts/)). | The normal license is non-exclusive and ownership stays with the developer. Full Launch compensation requires originality, the current SDK, no competing portal branding, and no non-CrazyGames ads. An optional two-month browser-exclusive, CrazyGames-hosted period increases compensation by 50% during those two months; that is a 50% uplift, not a 50-point revenue share ([current terms, Articles III and V](https://files.crazygames.com/documents/developer_terms_20250818.pdf)). Selected IAP integrations require approval ([requirements](https://docs.crazygames.com/requirements/intro/)). | **Best first public validation route for non-exclusive titles.** Published strong-title examples are 10+ minute average playtime, 10–15% D1 retention, and 80%+ one-minute conversion, often with sub-10-second load and sub-20MB builds. CrazyGames calls these a compass, not a guaranteed threshold ([Basic Launch metrics](https://docs.crazygames.com/resources/basic-launch-metrics/)). |
| **Yandex Games** | Open developer-console submission with mandatory SDK and moderation; hosted browser games can use fullscreen, rewarded, and sticky ads, IAP, referral tools, analytics, rankings, and featuring ([quick start](https://yandex.com/dev/games/doc/en/concepts/quick-start), [requirements](https://yandex.com/dev/games/doc/en/concepts/requirements), [monetization](https://yandex.com/dev/games/doc/en/services/about-monetization)). | For the current non-Russia/Belarus publishing agreement, the public fee is 50% of publisher **License Revenue** from player payments, net of listed taxes, processing, store/intermediary fees, fraud, refunds, and similar adjustments. The agreement does not promise one universal ad share. The reporting period is monthly; wire payout is within 20 business days after period end, and amounts below $150/€100/AED 500 may roll over ([publishing agreement, definitions and §8](https://yandex.com/legal/licensegames/en/), [payments](https://yandex.com/dev/games/doc/en/payments)). | The license is non-exclusive, worldwide, royalty-bearing, and sublicensable. The main Yandex Games platform terms make the game available worldwide **except the EU**; EU targeting needs the separate agreement. SDK use, no forced login before play, focus/audio handling, and Yandex payment mechanisms are mandatory ([platform terms](https://yandex.com/legal/yandexgames/en/), [EU agreement](https://yandex.com/legal/gamesforeurope/en/), [requirements](https://yandex.com/dev/games/doc/en/concepts/requirements)). | **Strong second direct portal**, particularly for a localized mobile-first build. Ranking uses card conversion, meaningful play, returns, session duration, revenue, ratings, and technical eligibility, so Russian/English metadata, accurate assets, fast first play, saves, and recurring content matter ([ranking and featuring](https://yandex.com/dev/games/doc/en/concepts/ranking-and-featuring), [metrics](https://yandex.com/dev/games/doc/en/concepts/metric), [promotion](https://yandex.com/dev/games/doc/en/concepts/promotion)). Complete counterparty, sanctions, tax, currency, and EU-agreement review before signing. |
| **GameDistribution** | Aggregator/syndication network rather than one destination portal. It reports 3,000+ publishers, 350M+ monthly gameplays, and 105+ countries. Registration is open, followed by SDK integration and QA ([developer partnership](https://gamedistribution.com/developers/partnership/)). | Developer receives 33% of Net Revenue after contractually defined advertising/hosting, payment-provider, tax, fraud, and related deductions. Reports are monthly; payout is due within 60 days after the report once €100 is reached. No revenue is guaranteed and no universal payout method is specified publicly ([developer terms, §6](https://static.gamedistribution.com/terms/developer.html)). | Developer grants a worldwide, non-exclusive, sublicensable license. The agreement runs indefinitely and either party may terminate with 30 days' notice. The SDK and GameDistribution hosting are mandatory unless agreed otherwise. The latest equivalent English build must contain no third-party ads, IAP, or tracking and no unapproved external links ([developer terms](https://static.gamedistribution.com/terms/developer.html)). | **Preferred first aggregator because the economics and deductions are explicit.** Editorial distribution considers revenue, gameplay and ad scores, session length, metadata, thumbnail, keywords, and relevance ([Editor’s Pick criteria](https://blog.gamedistribution.com/editor-pick-publisher-network/)). The clear but relatively low net share makes this a scale/long-tail channel, not a premium partnership. |
| **GameMonetize** | Open workflow: register, add game, integrate and verify SDK, upload, then request activation for review ([SDK workflow](https://gamemonetize.com/sdk)). The site reports distribution across thousands of sites, but its own pages publish inconsistent exact network counts. | Public offer is 45% of ad revenue to the developer; owning the publishing site can add the separate 45% publisher share. It advertises real-time statistics, payment within 25 days for the previous month, $30 minimum, PayPal or USDT ERC20, and worldwide availability ([developers](https://gamemonetize.com/developers), [FAQ](https://gamemonetize.com/faq)). | Branding and outgoing links are allowed. The SDK requires gameplay/audio pause and resume around ads ([official SDK repository](https://github.com/MonetizeGame/GameMonetize.com-SDK)). Material ambiguity: the Terms say a submitted game cannot be removed because publishing is under an "exclusive agreement," yet later permit either party to terminate without notice; the SDK page separately markets exclusive deals ([Terms of Use](https://gamemonetize.com/termofuse.php)). | **Trial only after written clarification.** Obtain the exact share base, removal right, exclusivity scope, sublicensing, post-termination distribution, invalid-traffic adjustments, and payout currency/fees in writing before uploading valuable IP. Its low threshold and headline share do not outweigh unclear control of a game. |
| **GamePix** | Developer registers, integrates the SDK, submits for QA, and GamePix hosts and syndicates the game to its network ([developer program](https://partners.gamepix.com/developers)). | Public page advertises a 45% developer revenue share and an RPM/analytics dashboard. The official public pages reviewed do not expose the calculation base, deductions, payout cadence, minimum, methods, or complete developer terms. | SDK integration and QA are required. The public developer page describes distribution and optimisation but does not provide enough contract detail to assess termination, update, sublicensing, or exclusivity obligations. | **Promising aggregator, pending contract due diligence.** Request the agreement and a sample monthly statement before prioritising it over GameDistribution. Do not treat its nominal 45% as comparable until the denominator and deductions are known. |
| **Kongregate** | Current developer application and approval; accepts HTML5/WebGL and iframe games for browser play. It is a curated community portal rather than an automatic syndication network ([submission guide](https://blog.kongregate.com/hc/en-us/articles/44395849259661-SUBMISSION-How-do-I-submit-a-game-to-Kongregate-It-s-Easy)). | Opt-in Revenue Share Programs can pay up to 70% of net, but the exact share, eligibility, and duration appear in the developer portal and may vary. Payment is generally within 45 days after month-end via PayPal or US EFT; the current threshold is $500 ([program](https://blog.kongregate.com/hc/en-us/articles/44216859526797-ROYALTY-How-do-the-Revenue-Share-Programs-work), [rate](https://blog.kongregate.com/hc/en-us/articles/44203765666061-ROYALTY-What-is-the-royalty-rate-for-developers-on-Kongregate), [payment](https://blog.kongregate.com/hc/en-us/articles/44203946902285-PAYMENT-How-and-when-are-developers-paid)). | No third-party ads, sponsorship, external authentication, or non-Kongregate microtransactions. English support and AI-use declarations are required. | **Useful secondary direct portal**, especially for deeper games that benefit from ratings, tags, comments, updates, and returning community players. The $500 payout threshold and private title-specific rate make it less attractive for an initial income proof. Its dashboard exposes growth, engagement, retention, monetization, and sentiment metrics ([dashboard](https://blog.kongregate.com/hc/en-us/articles/45163064122381-GAME-DASHBOARD-Understanding-the-performance-metrics)). |
| **itch.io** | Straightforward HTML5 ZIP or single-file hosting in a browser iframe ([HTML5 uploads](https://itch.io/docs/creators/html5)). Discovery is marketplace/community driven rather than allocated portal traffic. | Creator sets itch.io's share from 0–100%; the default is 10%, plus processor fees. Payout mode supports PayPal/Payoneer, has a $5 minimum, a seven-day transaction availability period, and a review that usually takes 10–14 days. Direct PayPal/Stripe is also available ([payments](https://itch.io/docs/creators/payments)). HTML5 projects currently accept payments only as donations; paid access requires changing the project to Downloadable ([HTML5 uploads](https://itch.io/docs/creators/html5)). | No advertising on project pages. HTML5 limits include 500MB extracted, 200MB per file, 1,000 files, relative paths, and HTTPS-compatible assets. Automatically generated or minimally supervised bulk content can be treated as spam/deindexed, and generative-AI use must be disclosed ([quality guidelines](https://itch.io/docs/creators/quality-guidelines), [indexing](https://itch.io/docs/creators/getting-indexed)). | **Portfolio, demo, jam, devlog, and donation channel—not an ad-income portal.** It works when Games Factory brings a community or uses it to convert interest into another product. |
| **Facebook Instant Games** | Active HTML5 surface inside Facebook and Messenger, but public launch requires entry to the Approved Partner Program, business verification, App Review, and Quality Review. The application asks for existing live-game evidence, and rejection carries a 180-day reapplication wait ([platform](https://developers.facebook.com/documentation/games), [partner program](https://developers.facebook.com/documentation/games/launch/approved-partner-program), [launch review](https://developers.facebook.com/documentation/games/launch/overview)). | Official monetization documentation describes Meta payments for Audience Network ads and platform IAP, with the commonly documented economics approximately 70% to the developer / 30% to Meta. Exact net definitions, eligibility, country availability, taxes, and current payout terms must be confirmed in the accepted developer agreement and monetization account ([IAP](https://developers.facebook.com/documentation/games/monetize/in-app-purchases), [in-app ads](https://developers.facebook.com/documentation/games/monetize/in-app-ads/overview)). | Platform SDK, review, policy compliance, approved payments, and ad products are required. Social context is central: entry points, challenges, leaderboards, sharing, and cross-platform identity require deliberate design rather than a generic embed. | **Later-stage route after Games Factory has live proof.** Partner gating makes it a poor first experiment. A candidate should have sub-three-second perceived start, polished touch play, strong return/social mechanics, and proven retention/ARPDAU before the application. Use official Gaming Insights after launch ([analytics](https://developers.facebook.com/documentation/games/tools/gaming-insights)). Public docs were less consistently accessible during this research than the other platforms, so reverify all economics in the portal. |
| **Telegram Mini Apps / Games** | Open technical surface: host HTML5, connect it to a bot, and open it in Telegram. Game bots can expose high scores, while Mini Apps provide richer app integration ([HTML5 games](https://core.telegram.org/bots/games), [Mini Apps](https://core.telegram.org/bots/webapps)). Telegram does not promise catalog traffic; featuring is discretionary and the developer owns hosting and acquisition. | Digital goods/services in Telegram apps must use Telegram Stars, not another currency/provider. Official docs currently state a developer reward equivalent to $0.013 per Star, with balances subject to a hold and withdrawal through Fragment/TON where available. Bot owners may also receive 50% of Telegram Ads revenue from ads displayed in bot chats; this is not a general in-game ad network ([Stars](https://core.telegram.org/bots/payments-stars), [bot-developer terms](https://telegram.org/tos/bot-developers), [ad revenue](https://core.telegram.org/api/revenue)). | Requires secure server-side validation of Telegram init data, payments/support/refunds, bot operations, hosting, analytics, and owned distribution. Scores for classic Game Bots also pass through an intermediary server ([Games API](https://core.telegram.org/api/bots/games)). | **A social product lane, not passive portal distribution.** Pursue only when invites, group competition, chat context, affiliates, or Star purchases are the actual growth loop and the ongoing backend/operational cost is justified. This conflicts with the factory's default offline-first/no-backend bias. |
| **YouTube Playables** | Supports HTML5/WebGL/Canvas games, but developer access remains application/early access through an interest form rather than open self-service ([developer overview](https://developers.google.com/youtube/gaming/playables)). | The public official pages reviewed describe platform-provided advertising but do not publish a standard developer share, minimum, payout method, or revenue guarantee. | Requires the YouTube Playables SDK and lifecycle/readiness integration. Off-platform advertising and IAP are not permitted in the Playables build ([SDK reference](https://developers.google.com/youtube/gaming/playables/reference/sdk), [monetization requirements](https://developers.google.com/youtube/gaming/playables/certification/requirements_monetization)). Poki's preferred web exclusivity explicitly includes YouTube Playables. | **Register interest, but do not forecast it.** Economics are too private and access too gated for the first income experiment. |
| **Newgrounds** | Accepts an HTML5 ZIP with a root `index.html`; games are immediately exposed to community judgment and low-scoring submissions can be removed ([submission](https://www.newgrounds.com/wiki/help-information/content-submission/games-and-movies)). | Its official monetization page says the old ad revenue-sharing material is legacy and the programs are inactive; future monetization language is aspirational ([monetization](https://www.newgrounds.com/wiki/creator-resources/monetization)). Contests or awards are variable, not recurring game income. | Only creator-owned browser games are accepted. Third-party tracking/API use needs notice and opt-out. Prompt-generated games and AI-generated thumbnails are prohibited; other AI use must be disclosed ([game guidelines](https://www.newgrounds.com/wiki/help-information/terms-of-use/game-guidelines)). | **Not a current income route for the factory.** It can provide community feedback for a substantially human-created title, but its AI rule creates a material acceptance risk and there is no active recurring ad share. |
| **Steam** | Steam distributes installable desktop depots and requires an OS-specific launch executable. It does not host ordinary browser-play HTML5 games ([SteamPipe](https://partner.steamgames.com/doc/sdk/uploading)). | $100 Steam Direct fee per app, recoupable after $1,000 adjusted gross revenue ([app fee](https://partner.steamgames.com/doc/gettingstarted/appfee)). Current title economics are governed by Steam's developer agreement; there is no browser-ad share. | A web-technology game would need to become a separately packaged, reviewed desktop application with store assets, executable builds, platform QA, and the store's release process ([review process](https://partner.steamgames.com/doc/store/review_process)). | **Not web distribution.** Consider only after demand supports a separate premium desktop port and its maintenance cost. |

## Working strategies

### 1. Choose exclusivity before distribution

Classify each title before any public upload:

- **Flagship/exclusive candidate:** privately pitch Poki first. A release on
  CrazyGames, an aggregator, YouTube, or another open-web site can eliminate the
  preferred Poki route or reduce it to a flat-fee deal.
- **Non-exclusive portfolio candidate:** use CrazyGames Basic Launch first,
  improve against its live KPIs, and add Yandex and one aggregator only after
  the game qualifies for Full Launch or otherwise proves player demand.

Do not submit the same build to multiple overlapping aggregators at once.
Duplicate placements, SDK conflicts, and untraceable publisher overlap make it
hard to learn which channel creates value.

### 2. Ship one source with separate portal adapters

Poki, CrazyGames, GameDistribution, Yandex, and YouTube each expect their own
lifecycle, advertising, storage, or account integration and commonly prohibit
competing advertising/tracking code. Keep deterministic gameplay shared, define
a small platform-neutral capability interface, and produce one build per portal.
At minimum the interface should cover:

- game loading/readiness and focus pause/resume;
- audio mute/unmute around ads;
- commercial break and opt-in rewarded result;
- save/load and authenticated/guest identity;
- score/leaderboard where supported; and
- consent-safe analytics events owned by the permitted platform SDK.

Never treat "the ad request returned" as permission to grant a reward. Grant it
only from the portal SDK's completed/reward callback, and keep restart/failure
paths deterministic and testable.

### 3. Build for conversion before monetization

A practical cross-portal readiness target is:

- meaningful play in one click and within ten seconds;
- compressed initial path below 5MB where feasible and certainly below 20MB;
- responsive desktop and mobile layout with pointer, keyboard, and touch where
  appropriate;
- no external runtime resource dependency unless a platform approves it;
- incognito/local-storage denial fallback;
- correct focus, pause, visibility, audio, resize, fullscreen, and ad lifecycle;
- a first session that explains itself through play, not an intro; and
- a small, accurate title/card image set suitable for A/B testing.

Poki reports that quick, repeatable roughly three-minute loops often work well
and recommends about an hour of content, continuous action, and clear
progression ([engagement guidance](https://developers.poki.com/guide/engagement)).
CrazyGames' successful-title examples emphasize 10-minute aggregate sessions,
sub-10-second loading, 80%+ one-minute conversion, and 10–15% D1 retention
([Basic Launch metrics](https://docs.crazygames.com/resources/basic-launch-metrics/)).
These are compatible: use short rounds with immediate replay and progression
that chains several rounds into a longer visit.

### 4. Put ads only at natural result boundaries

First prove that the unmonetized loop retains players. Then:

- offer rewarded ads for an optional revive, reroll, bonus, or multiplier whose
  value is clear before the player opts in;
- request interstitials only after a completed/failed round, level transition,
  or another genuine pause—not during active input or before a promised action;
- let the platform enforce fill and pacing; and
- compare retention and paid revenue per 1,000 sessions before increasing ad
  opportunities.

CrazyGames says midgame ads can represent a large portion of casual-game
earnings, recommends requesting them at natural breaks, and caps actual delivery
through its own pacing ([midgame guidance](https://docs.crazygames.com/resources/midgame-ads-pacing/)).
Poki likewise distinguishes commercial breaks from explicitly opt-in rewarded
ads ([monetization guidance](https://developers.poki.com/guide/monetization)).
Yandex warns that more ads can reduce retention and recommends evaluating A/B
tests over at least seven days ([analytics](https://yandex.com/dev/games/doc/en/concepts/analytics)).

### 5. Operate a KPI gate, not an upload quota

For each platform build, record:

- card click-through rate and load completion;
- start-to-meaningful-play conversion at 60 seconds and, for Poki, three
  minutes;
- average playtime, rounds/session, completion/failure reason, and immediate
  replay;
- D1/D7 return where sample size permits;
- qualified ad opportunities, impressions/fill, rewarded opt-in/completion;
- geography/device mix, ARPDAU, and currency paid per 1,000 sessions; and
- user rating, feedback themes, and portal placement changes.

Change one material variable per test and hold it for at least a week unless it
causes a clear regression. Stop spending integration time on a title that
neither crosses the portal's promotion/monetization gate nor shows a specific,
fixable conversion or retention problem.

### 6. Treat metadata and localization as distribution features

Portal ranking starts before gameplay. Test honest, legible icons and covers;
use a descriptive title; keep the first frame consistent with the card promise;
and localize game UI plus store text for the actual target market. Yandex
explicitly exposes cover/icon CTR, meaningful-play conversion, returns,
session duration, revenue, geography, and device segmentation
([metrics](https://yandex.com/dev/games/doc/en/concepts/metric)). GameDistribution
uses thumbnails, keywords, relevance, and performance in editorial selection
([Editor’s Pick criteria](https://blog.gamedistribution.com/editor-pick-publisher-network/)).

### 7. Maintain a contract register per title

Before submission, capture the agreement version and review:

- exclusivity surface, territory, start, duration, and allowed app/desktop
  carve-outs;
- ownership, sublicensing, promotional/derivative-material rights, and whether
  the developer can remove the game;
- update, support, parity, hosting, and post-termination obligations;
- gross/net revenue definition, deductions, invalid traffic, refunds, offsets,
  withholding/VAT, currency, threshold, cadence, method, and dormant-balance
  rules;
- SDK, external-resource, analytics, IAP, data, child-directed content, and ad
  restrictions; and
- governing entity, territory/sanctions availability, dispute terms, and
  unilateral amendment rights.

Dashboard estimates are not receivables. Reconcile every month's platform
statement and paid amount before comparing channels.

## Games Factory technical fit

The existing Flutter/Flame architecture is technically compatible with these
HTML5 distribution routes, but the current web output is a preview surface—not
a portal-ready commercial artifact.

The repository pins Flutter 3.47.2 / Dart 3.13.2
([toolchain](../development/toolchain.md)). Official Dart documentation confirms
that `dart:js_interop` can call JavaScript APIs and exposes the same interop
abstraction when compiled to JavaScript or Wasm
([API](https://api.dart.dev/dart-js_interop/),
[guide](https://dart.dev/interop/js-interop)). A small capability adapter can
therefore bridge each portal's official JavaScript SDK without moving game
rules out of Dart. This is technical feasibility, not proof that any current
game satisfies a portal's acceptance criteria.

Inspected retained web artifacts show that download size is already plausible:

- Route Puzzle's retained `web-release.tar.gz` is 13,858,907 bytes overall,
  while its actual Chromium first-load engine/code path is approximately
  2,737,817 gzip bytes: `main.dart.js` 647,291, Chromium CanvasKit JavaScript
  27,252, and CanvasKit Wasm 2,063,274, before small app assets.
- Program Pulse's corresponding engine/code path is approximately 2,701,257
  gzip bytes, but its three PNG atlases add 6,059,109 gzip bytes if all are
  loaded before play—approximately 8.76MB total.

The measurements are local artifact evidence, not browser telemetry. They imply
that code size is not the immediate blocker, while atlas and content scheduling
can be. Program Pulse would need progressive asset loading to approach Poki's
recommended 5MB initial and 8MB total targets
([Poki loading requirements](https://developers.poki.com/guide/requirements-quality)).
Every candidate still needs an instrumented cold-load test on constrained
mobile/Chromebook-class hardware, portal iframe testing, compression/header
verification, and SDK lifecycle tests.

Under current project rules, web output remains preview-only. Publishing a game
to any revenue platform, adding its SDK/data/advertising capability, accepting
exclusivity, or changing the release surface requires an explicit owner-approved
commercial/release contract and the Games Factory workflow. This research does
not grant that authority.

## Suggested first experiment

Run a bounded validation rather than integrating every portal:

1. Select one existing or future title with demonstrated voluntary replay pull.
2. Decide explicitly whether it is a Poki-reserved flagship or non-exclusive.
3. Profile cold first play and make a platform-neutral lifecycle/monetization
   adapter, but integrate only the chosen first portal.
4. For Poki, submit privately and follow its test path. For non-exclusive,
   submit a clean SDK-free Basic Launch build to CrazyGames and use its daily
   conversion, playtime, and retention evidence.
5. Monetize only after the platform gate is passed. Reconcile at least one real
   payout period or a meaningful statement balance.
6. If the metrics hold, add Yandex and then one aggregator; compare paid revenue
   per 1,000 sessions and maintenance cost. If they do not, improve the specific
   failed KPI or stop the title instead of multiplying low-performing uploads.

The stopping point is a verified distribution decision backed by retention,
conversion, and reconciled revenue—not presence on the largest possible number
of portals.

## Remaining uncertainty

- Poki's signed economics, payment cadence, and acceptance decision are private.
- CrazyGames' base compensation percentage and title-specific ad economics are
  private.
- Yandex publishes its player-payment share, but ad remuneration varies by
  monetization arrangement; EU distribution requires additional terms.
- GamePix does not publish enough contract or payout detail for a complete risk
  comparison.
- GameMonetize's public removal/exclusivity language is internally ambiguous.
- Facebook partner acceptance, country eligibility, net definitions, and final
  payment terms must be verified inside its current onboarding flow.
- YouTube Playables does not publish standard developer economics.
- None of the platforms publishes comparable game-level eCPM, fill, placement,
  geography, or hit-rate data. Therefore no defensible monthly-income estimate
  exists until Games Factory runs a representative live experiment.
