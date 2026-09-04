# Market assessment: a non-developer mobile game factory

**Research date:** 2026-09-04  
**Decision:** **Conditional GO for a narrow Android release-assurance product; NO-GO for a broad general-purpose game-and-tool builder.**

## Executive summary

There is proven demand for visual and AI-assisted app creation, but the creation surface itself is crowded. FlutterFlow reports 3.3 million users, Bubble reports 6 million builders and 8 million apps, Thunkable reports 8 million apps created across 184 countries, and Construct says more than 250,000 projects are created each month. These are vendor-reported figures, not audited active-user or revenue measures, but they establish that non-developers do try to make software at meaningful scale.

The broad proposition—“describe any game or tool, debug it on a phone, and publish it”—would enter against well-funded and fast-moving products:

- Rork already markets prompt-built native apps and games, physical-phone preview, source ownership on paid plans, and store publishing.
- FlutterFlow, Bubble, Thunkable, Adalo, Appy Pie, and Bravo cover increasingly capable no-code/AI mobile-app workflows.
- GDevelop, Construct, and Buildbox cover no-code game creation and mobile export.
- Expo/EAS, Codemagic, Bitrise, fastlane, Firebase Test Lab, BrowserStack, AWS Device Farm, and Kobiton separately cover build, submission, and device validation.

The remaining gap is not another blank canvas. It is a trusted path from a constrained, playable game idea to an **owned, policy-aware, physically verified Android release in the creator's own Google Play account**, with immutable evidence and clear handling of steps that cannot be automated. Games Factory already proves unusually much of this operational path for one title. Route Forge 0.1.2 has reached `CLOSED_TEST_STARTED`, backed by a clean source commit, signed candidate, runtime and generated-APK evidence, completed closed-track release, and exact tester group. The repository also has deterministic game conventions, Kubernetes builds, a locked physical Pixel workflow, signing isolation, Play listing/tester/release automation, and a resumable release state machine.

That is valuable technical proof, but it is not yet a service. It assumes a trusted operator's NAS, Kubernetes cluster, Pixel, Git setup, Google identity, and 1Password environment. It lacks a user UI, authentication, tenant isolation, billing, safe customer credential connections, a generalized game schema, secure remote device connectivity, iOS, production publishing, and general-purpose tool backends. Country/market policy is recorded but country availability is not automated.

The recommended first product is therefore:

> **From a constrained game idea to an owned Google Play closed test on your phone—without Android Studio.**

Start as a paid, concierge-assisted Android service for solo creators and very small studios. Offer a few game-mechanic families, user-owned source and store identity, guided physical-device review, store-readiness evidence, and closed-test delivery. Do not promise revenue, tester participation, store approval, arbitrary tools, iOS, or production-market rollout in the first product.

Bottom-up operating scenarios put the opportunity between roughly **$125k and $2.34m annualized revenue**, with a base case around **$600k**, before fixed costs and customer acquisition. Those figures are scenarios, not forecasts: they require 25–300 new paying customers per month, 4–6 months average paid lifetime, and disciplined support/compute costs. This can plausibly become a durable small software business. The current evidence does not support a venture-scale outcome or a multi-year platform build.

## Scope and method

This assessment compares products in five overlapping markets:

1. AI-native app and game builders.
2. Visual/no-code mobile app builders.
3. No-code game creation platforms.
4. Real-device testing services.
5. Build, signing, and app-store delivery automation.

Sources are official product, pricing, documentation, app-store policy, and repository materials accessed on the research date. Company traction figures are identified as self-reported. Prices are public list prices and may vary by billing term, geography, usage, or promotion. No unsourced top-down “TAM” is used because app-builder market reports tend to combine enterprise low-code, internal tools, websites, and consumer apps that are not realistic customers for this proposition.

## What Games Factory already proves

The repository is more advanced on release operations than a typical game prototype, but less productized than its workflow can initially make it appear.

| Capability | Current evidence | Service implication |
|---|---|---|
| Reproducible game scaffold | `./tool/gf game create`; each game independently buildable under `games/<slug>` | A sound substrate for constrained templates, not yet a user-facing creation model |
| Game implementation model | Flutter + Flame, deterministic Dart rules, injected time/randomness, offline-first bias | Well suited to compact games; not a general tool/app runtime |
| Quality pipeline | `./tool/gf check`, remote dependency resolution, analysis, tests, and Android builds in Kubernetes | A strong release-assurance differentiator if tenant isolation is added |
| Physical-device loop | Canonical debug artifact qualification, checksum/package/version/signer verification, exclusive Pixel install, smoke, and review | Strong operator workflow; users still need a secure companion or desktop bridge for their own phones |
| Release evidence | Schema-validated state, immutable candidate/source binding, runtime smoke, generated Play APK verification, review receipts | Unusually strong proof and auditability for non-technical creators |
| Signing and credentials | Isolated Android release signing and scoped Google commands; credentials kept off normal runner | Good security posture for one operator, not yet a customer credential architecture |
| Play delivery | Listing/assets, tester group, signed bundle, closed-track mutation, readback, resumable advancement | A meaningful existing wedge, subject to API and account limitations |
| Real completed path | Route Forge 0.1.2 is at `CLOSED_TEST_STARTED` with an exact candidate and Play evidence | One end-to-end reference implementation, not proof of repeatable multi-tenant demand |

The current workflow is documented in the [repository README](../../README.md), [release workflow](../development/release-workflow.md), and [Google platform contract](../development/google-platform.md). Route Forge's machine state is in [`games/route-puzzle/docs/releases/0.1.2/release-state.json`](../../games/route-puzzle/docs/releases/0.1.2/release-state.json).

### Material gaps before this is a service

- No browser UI, user authentication, organizations, roles, billing, quotas, support console, or tenant-level audit log.
- No safe per-customer source repository, secrets, Google Play account, signing identity, and build-worker isolation.
- No user-facing way to describe or edit rules, scenes, assets, controls, accessibility, store metadata, or privacy declarations.
- No secure path from hosted service to a customer's physical Android phone. The current ADB target is an operator-owned always-on Pixel.
- No generalized template library or compatibility boundary for arbitrary games. The only completed game is a compact Flutter/Flame puzzle.
- No arbitrary “tool” capabilities such as data modeling, authentication, cloud databases, integrations, notifications, or collaborative workflows.
- No iOS build/signing/TestFlight/App Store path.
- No production release path. The present contract intentionally stops at closed testing.
- No automated country availability mutation. `marketPolicy` is evidence-bound, but selected-market delivery is not implemented.
- No automated content/IP review, malware/abuse controls, user-generated asset moderation, privacy-policy hosting, tax handling, or customer terms.

The correct productization question is therefore not “can the existing CLI be put behind a form?” It is whether customers will pay enough for the high-trust release outcome to fund the tenant, credential, device, policy, and support infrastructure around it.

## Competitive landscape

### Closest creation competitors

| Product | Product and target user | Device loop and publishing | Ownership / lock-in | Public price and traction signals | Gap relative to the proposed wedge |
|---|---|---|---|---|---|
| **Rork** | Prompt-to-native apps and games for non-developers; advertises React/Vite, SwiftUI, Kotlin/Compose, 3D, physics, and multiplayer | Phone preview and store workflows; publishing is part of the proposition | Paid users own generated code and can use two-way GitHub export | Free entry; paid tiers described as roughly $25–$200+ monthly; “thousands” of published apps, self-reported in its [FAQ](https://rork.com/faq) | Most urgent direct threat. Games Factory must win on predictable scoped mechanics, physical-device proof, policy evidence, and release ownership—not prompt generation |
| **FlutterFlow** | Mature visual/AI Flutter builder for mobile and web apps | Local Run on real devices; APK/code download; one-click store deployment. Local Run requires a paid plan and local Flutter tooling; iOS requires Mac/Xcode ([docs](https://docs.flutterflow.io/testing/local-run/)) | Source export and GitHub integration reduce lock-in; user owns application data and supplies store accounts ([ownership](https://docs.flutterflow.io/misc/application-data-ownership/)) | Free; Basic $39/mo, Growth from $80/mo, Business from $150/mo; 3.3m users, self-reported on [pricing](https://flutterflow.io/pricing) | Powerful for apps, but still asks users to understand project structure, accounts, testing, declarations, and review; no opinionated small-game outcome |
| **Bubble** | AI + visual web and React Native mobile builder with a large plugin ecosystem | BubbleGo real-device preview and native submission flow ([mobile](https://bubble.io/mobile/)) | User owns app data/design, but apps run only on Bubble and source cannot be exported; leaving requires rebuilding logic ([ownership](https://manual.bubble.io/account-and-marketplace/application-and-data-ownership)) | Mobile-capable Starter $59/mo annual, Growth $209, Team $549; 6m builders and 8m apps, self-reported ([pricing](https://bubble.io/pricing/compare), [home](https://bubble.io/)) | Broad and increasingly AI-native, but platform lock-in and workload pricing create room for owned-source/release assurance; not game-specialized |
| **Thunkable** | Block-based native app builder aimed at non-coders and education | Thunkable Live phone app and web preview; its docs say Live Test is a preview, not an error-checking tool ([Live Test](https://docs.thunkable.com/get-started/live-test)) | Users own their apps, but maintenance requires a subscription; some published apps become unavailable after plan expiry; test downloads expire after 72 hours | Builder $37/mo annual or $59 monthly; Advanced $99 annual or $189 monthly; one versus unlimited live published apps ([pricing](https://thunkable.com/pricing)). 8m apps in 184 countries, self-reported ([about](https://thunkable.com/about-us)) | Good creation accessibility, but weaker diagnostic/evidence story and meaningful subscription lock-in |
| **Adalo** | AI-assisted visual database and native app builder for entrepreneurs | Mobile preview and automated app-store builds; user still supplies developer accounts, listing, privacy, and review material ([publishing](https://www.adalo.com/products/app-store-publishing/)) | Editable source export is unavailable; after downgrade, actions in published native apps stop and new builds are blocked ([capability](https://help.adalo.com/resources/what-can-adalo-do), [pricing FAQ](https://help.adalo.com/resources/adalo-pricing-faqs)) | Free; Starter $36/mo annual for one published app; Professional $52 for two ([pricing](https://www.adalo.com/pricing)) | Easier CRUD/app workflows, but strong platform dependency and no game/release-assurance specialization |
| **Appy Pie** | Template/AI app builder for very non-technical small businesses | Android publishing with first-submission assistance; user supplies developer account | Subscription is per app; apps can be locked after cancellation | Basic shown at $16/app/month promotional versus $32 list, with 500 downloads/month ([pricing](https://www.appypie.com/app-builder/pricing-plan)) | Demonstrates demand for assisted publishing, but also the low-quality/template association Games Factory must avoid |
| **Bravo Studio** | Figma-to-native mobile builder for designers | Preview app and store-ready native builds | No source access in Studio; downgrade can cause published apps to show a blocked message | Solo $22/mo ([pricing](https://www.bravostudio.app/pricing/)) | Strong design workflow; weak fit for original game logic and owned, independently maintainable output |

Rork changes the strategic timing. “AI writes the app” is no longer a durable differentiator. The defensible layer, if any, is the release contract: a constrained app class, repeatable quality gates, direct physical-device evidence, user-owned identity and source, store-policy guardrails, and an accountable final state.

### Game-creation incumbents

| Product | Creation and game depth | Test / device path | Publishing and economics | Strategic reading |
|---|---|---|---|---|
| **GDevelop** | Open-source, event-based 2D/3D engine with AI assistance, extensions, templates, physics, and multiplayer services | Live preview and debugger; editor works on phone, tablet, and desktop ([download](https://gdevelop.io/download)) | Free tier includes limited Android/desktop builds; paid plans increase Android and Google Play builds, with iOS quotas. Core editor/engine is MIT-licensed ([pricing](https://gdevelop.io/pricing)) | Strongest game-specific incumbent. Its public showcase includes games reporting 1m downloads and 5m plays ([game makers](https://gdevelop.io/en-gb/game-makers)). Compete on completed release and accountability, not editor breadth |
| **Construct 3** | Mature browser event-sheet engine for 2D games, with plugins and broad export targets | Remote Preview via URL/QR supports real-device browser profiling; wrapper-specific differences may require an exported build ([testing](https://www.construct.net/en/make-games/manuals/construct-3/overview/testing-projects)) | Personal $129.99/year or $15.99/mo; no royalties; Android build service and iOS Xcode export ([pricing](https://www.construct.net/en/make-games/buy-construct), [features](https://www.construct.net/en/make-games/new-features)) | Large and capable editor; still leaves native wrapper/store/account operations to creators. Reports 250k+ projects created monthly ([about](https://www.construct.net/en/about)) |
| **Buildbox** | Visual mobile-game construction and templates | Preview inside its environment; native project export | Beginner $19.98/mo and Pro $249.98/year on its [official plan page](https://signup.buildbox.com/plans/bb3); users export then compile with Xcode or Android Studio ([export docs](https://www.buildbox.com/help/buildbox-3-manual/export-project-2/)) | Directly validates non-coder game interest, but the last-mile native toolchain remains exposed |

Game engines offer much more expressive freedom than the repository currently does. Games Factory should not rebuild their editors. A viable wedge deliberately trades freedom for a higher probability of completing a small, original, stable game and reaching a real closed test.

### Adjacent device and delivery products

| Category | Representative products and evidence | What it means for Games Factory |
|---|---|---|
| Real-device cloud testing | BrowserStack App Live accepts APK/AAB/IPA or store apps and exposes device logs, crashes, UI inspection, and network data; it reports 30k+ devices and 50k+ customers ([product](https://www.browserstack.com/app-live), [debugging](https://www.browserstack.com/docs/app-live/session-debugging)). AWS Device Farm charges $0.17/device-minute or $250/device slot/month after a one-time 1,000-minute allowance ([pricing](https://aws.amazon.com/device-farm/pricing/)). | Device access is purchasable infrastructure. The differentiation must be selecting the right checks, binding them to source and release state, and making evidence comprehensible to non-developers |
| Android testing | Firebase Test Lab provides daily no-cost quotas; Blaze includes 30 physical-device minutes/day and then charges $5/hour physical or $1/hour virtual. Android Device Streaming includes 30 minutes/month and then $0.15/minute ([pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing)) | Broad device coverage can be added without owning a device farm, but it does not replace a customer's tactile playtest on their own phone |
| Managed device cloud | Kobiton starts at $83/month for 500 minutes and $399/month for 3,000, combining manual and automated real-device access ([pricing](https://kobiton.com/pricing)) | Helps estimate infrastructure cost and supports a later browser-streamed testing option |
| Build and submission | Expo EAS offers 15 Android and 15 iOS builds on free, Starter at $19/month, and Production at $199/month ([pricing](https://expo.dev/pricing)). EAS Submit uploads binaries, but the first Android release may require manual Play Console work and listing management remains separate ([docs](https://docs.expo.dev/deploy/submit-to-app-stores/)). Codemagic offers 500 free macOS M2 minutes/month for individuals, then usage pricing ([pricing](https://codemagic.io/pricing)). [fastlane](https://fastlane.tools/) is open source. | Build/upload mechanics are commodities. A markup on CI minutes or a prettier upload button is not a business moat |
| Assisted publication | GoodBarber charges $50 for five submission credits and works through the customer's developer accounts, covering screenshots, submission, and rejection follow-up ([service](https://www.goodbarber.com/app-publishing-service/)). | Customers will pay for assistance, but publishing assistance alone is low-value and easily bundled. Game-specific proof and controlled iteration must be the premium layer |
| Closed-test access | Existing [Games Factory research](google-play-closed-testing-services-2026.md) found services commonly charging roughly $15–$30 for nominal 12–25 tester access over 14 days, with no legitimate guarantee of production approval | Tester recruitment is commoditized and risky if represented as guaranteed approval. Keep participation external and evidence-based; never impersonate or manufacture engagement |

## Store constraints shape the business

Store accounts cannot safely be abstracted away as if publishing were a generic deployment target.

### Google Play

- New personal developer accounts created after 13 November 2023 must run a closed test with at least 12 opted-in testers continuously for 14 days before applying for production access. Approval is not automatic ([Google Play requirement](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en-GB)).
- Closed, open, and production tracks can be restricted to selected countries; internal testing cannot. Eligibility follows a tester's Play country, not their physical location ([country distribution](https://support.google.com/googleplay/android-developer/answer/7550024/distribute-app-releases-to-specific-countries?hl=en-GB)). Market selection is therefore necessary but not differentiated.
- The Android Publisher API operates on an existing Play app and cannot accept legal agreements or change an app from published to unpublished ([Edits API](https://developers.google.com/android-publisher/edits)). Its `countryTargeting` field is limited to `inProgress` production releases, so closed-test country configuration cannot simply be promised as a fully automated API operation ([tracks API](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks?hl=en)).
- Google rejects repetitive/low-quality or merely similar apps and requires a stable, responsive, engaging experience ([repetitive content](https://support.google.com/googleplay/android-developer/answer/9899034?hl=en), [functionality](https://support.google.com/googleplay/android-developer/answer/9898783?hl=en)). Mass prompt-to-template output creates a platform-level policy risk.
- A Play developer account has a one-time $25 registration fee and identity verification requirements ([account setup](https://support.google.com/googleplay/android-developer/answer/14659200?hl=en)).

### Apple

Apple is a separate product, not a small second export target. App Review Guideline 4.2.6 says apps created from a commercialized template or app-generation service will be rejected unless submitted directly by the provider of the app's content; generation services should not submit apps on behalf of clients ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)). Apple also rejects saturated or indistinguishable apps under guideline 4.3. Availability can be selected across 175 regions in App Store Connect ([availability](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store)).

The product should use **bring-your-own store accounts and signing identity** from the start. This reduces platform-policy risk, preserves creator ownership, and makes transfer or exit credible. Games Factory may automate and guide work within explicit authorization, but the creator/content provider remains the publisher and legal declarant. Do not launch with a shared “Games Factory publisher” account.

## Demand and willingness-to-pay signals

The evidence supports demand for creation help, but not yet demand for this exact end-to-end outcome.

### Positive signals

- Millions of users/apps reported by FlutterFlow, Bubble, and Thunkable, plus Construct's reported 250k monthly projects, demonstrate a large creator funnel.
- Users already pay approximately $16–$59/month at entry tiers and roughly $80–$200+ for more capable app-building plans. Game engines charge from low monthly prices to about $130–$250 annually. This anchors a self-service creation subscription.
- Assisted store submission can sell separately, while developer-oriented build systems charge for usage. Customers recognize both recurring creation value and a one-time delivery event.
- Google Play's mandatory closed-test process creates a concrete job with a binary observable outcome: a specific candidate is available to the exact tester group.
- The repository has already completed that path once. This materially lowers technical feasibility risk compared with a concept-only startup.

### Negative signals

- The strongest builders bundle generation, preview, source/build, and submission. Feature comparison will compress price unless Games Factory owns a clearer outcome.
- Most hobby game ideas earn little or nothing. Publishing does not solve discovery, retention, monetization, or creator follow-through.
- Cheap closed-test access services cap the value of “we get your app into a test” when there is no quality, iteration, or evidence layer.
- No-code subscriptions often depend on platform hosting lock-in. An owned-source product may be more trusted, but it also loses that coercive retention mechanism and needs recurring value after launch.
- Each store/account failure can become high-touch support. At consumer price points, a few hours of manual troubleshooting can erase gross margin.

## Bottom-up commercial scenarios

These scenarios model an eventual self-service product plus a paid launch package. They are operating hypotheses, not forecasts or market-size claims.

### Shared assumptions

- Subscription provides guided creation, builds, device iteration, source ownership/export, and release evidence.
- Launch package covers identity freeze, store-readiness review, signed candidate, listing/declaration guidance, closed-track setup, and readback in the customer's Play account.
- “Qualified visitor” means someone actively considering making and releasing an Android game, not general website traffic.
- Steady-state active subscribers equal new paid customers per month multiplied by average paid lifetime. This simplification ignores cohort growth and seasonality.
- Variable cost includes AI usage, build minutes, artifact storage, device/testing usage, and direct support labor. Fixed engineering, security, legal, marketing, refunds, taxes, and founder compensation are excluded.

| Scenario | Acquisition and retention assumptions | Monthly revenue run rate | Variable-cost hypothesis | Monthly contribution before fixed costs |
|---|---|---:|---:|---:|
| **Conservative** | 2,500 qualified visitors/mo × 1% paid = 25 new/mo; 4-month average life = 100 active; $79/mo; 10 launch packs/mo × $249 | $7,900 subscription + $2,490 launch = **$10,390**; **$124,680 annualized** | $35/active + $140/launch = **$4,900** | **$5,490 (53%)** |
| **Base** | 10,000 qualified visitors/mo × 1% = 100 new/mo; 5-month life = 500 active; $79/mo; 35 launch packs/mo × $299 | $39,500 + $10,465 = **$49,965**; **$599,580 annualized** | $30/active + $140/launch = **$19,900** | **$30,065 (60%)** |
| **Upside** | 25,000 qualified visitors/mo × 1.2% = 300 new/mo; 6-month life = 1,800 active; $89/mo; 100 launch packs/mo × $349 | $160,200 + $34,900 = **$195,100**; **$2,341,200 annualized** | $25/active + $120/launch = **$57,000** | **$138,100 (71%)** |

The conservative case can support a small operation only if customer acquisition is mostly organic/partner-led and support stays tightly bounded. The base case is an attractive small software business. Even the upside case is not obviously venture-scale, particularly after acquisition, compliance, refunds, fixed engineering, and founder labor. A later studio/agency tier or adjacent release-assurance products could improve the ceiling, but should not be assumed in the initial decision.

The most sensitive variables are not build compute. They are:

1. Paid conversion from a qualified audience.
2. Whether creators stay subscribed after the first test release.
3. Human support hours per successful release.
4. The fraction of created prototypes that are original and good enough to pass store quality review.
5. Customer acquisition cost in a market with strong incumbents and high hobbyist abandonment.

## Recommended wedge and positioning

### Target customer

Start with a motivated solo creator who has a small Android game idea, can make product decisions, is willing to own a Google Play account, but does not want to install or learn Flutter, Android Studio, Gradle, signing, ADB, or Play track mechanics. Secondary early customers are indie designers and small agencies creating a bounded promotional or community game.

Avoid “anyone with an idea” as the target. It invites low intent, unbounded scope, excessive support, copied IP, and poor store outcomes.

### Product promise

> Design a small original game, feel it on your own Android phone, and deliver the exact approved build to a Google Play closed test—with your source, package, signing identity, store account, and release evidence remaining yours.

The promise should emphasize:

- **Completion over possibility:** a limited set of game forms that reliably ship.
- **Physical proof over simulator theater:** install, play, logs, screenshots, and bounded smoke checks on the user's actual phone.
- **Owned output over platform captivity:** user-owned repository, package, signing identity, and Play account.
- **Release evidence over opaque automation:** exact source, artifact hash, version, track, tester group, and store readback.
- **Honest authority boundaries:** explicit user decisions, access assists, automated authorized work, and external waits.

“Selected markets” should be described as guided store configuration until the country-setting path is proven for each track. It is table stakes, not the headline benefit.

### Scope the creation model deliberately

The first creation UI should expose product intent and safe, high-leverage decisions rather than become a miniature general engine. A useful initial library might include three to five families such as one-touch survival, route/connection puzzle, timing/precision challenge, compact turn-based puzzle, and score-attack sorting. Every family should have:

- A small deterministic state model.
- Touch-first controls and accessibility defaults.
- A bounded content/variation generator.
- Explicit win/loss/scoring and replay driver.
- Theme and asset slots with IP/licensing declarations.
- Automated invariants and smoke scenarios.
- Known store metadata, privacy, permission, and capability profile.

This is closer to a “releaseable game protocol” than to drag-and-drop scene editing. That constraint is the source of quality and operating leverage.

## MVP

### Include

1. **Guided brief and scope check**: target player, mechanic family, session length, controls, replay driver, content source, visual theme, name/package proposal, and policy/IP questions.
2. **Playable iteration UI**: parameter and theme editing for supported mechanic families, web preview for speed, version history, and clear unsupported-request handling.
3. **Owned project generation**: a customer-specific Flutter/Flame repository with deterministic rules, test fixtures, source export, and migration/exit documentation.
4. **Isolated Android pipeline**: tenant-scoped build job, caches, artifacts, logs, quotas, signing boundary, malware checks, and deletion/retention policy.
5. **Customer-device companion**: a narrowly privileged Android companion or desktop ADB relay that pairs explicitly, installs only verified customer artifacts, captures app-scoped logs/screenshots, and can be revoked. Never expose arbitrary remote shell access.
6. **Decision loop**: ready-to-review artifact, physical-device checklist, feedback capture, and GO/PIVOT/KILL state tied to the exact candidate.
7. **Bring-your-own Google Play integration**: guided account setup, permanent identity freeze, least-privilege authorization, user-controlled signing, listing/assets, tester group, bundle upload, completed closed release, and live readback.
8. **Evidence and boundary model**: immutable receipt containing source commit, artifact hash, package/version, signer certificate, runtime result, track/status/group, user decisions, manual assists, and external waits.
9. **Policy-safe handoff**: no approval guarantee, no fabricated testers, no production release, and an exportable bundle of source and release evidence.

### Exclude

- Arbitrary productivity tools, databases, authentication, backends, integrations, multiplayer, live operations, and user-generated content.
- iOS, TestFlight, and App Store submission.
- Production publication or paid/free changes.
- Ads, billing, analytics SDKs, sensitive permissions, or data collection in the default capability profile.
- A general node editor, full code editor, plugin marketplace, or unbounded prompt-to-code agent.
- Recruitment, payment, or impersonation of closed-test participants.
- Claims that a game will be approved, gain production access, attract users, or make money.

## Pricing hypotheses

Test pricing as an outcome package first; do not optimize a complex plan grid before willingness to pay is established.

| Offer | Hypothesis | Reasoning |
|---|---:|---|
| Concept / web preview | Free, tightly limited | Creates a qualified funnel but must stop before expensive native builds and support |
| Creator | **$49–$79/month** | Sits near FlutterFlow/Bubble entry plans and above template tools; includes a bounded number of native iterations |
| Device + release workspace | **$99/month** or usage add-on | Appropriate only if repeated physical builds, evidence, and support are genuinely valuable |
| Closed-test launch package | **$249–$399 once** | High enough to fund manual account/policy troubleshooting; materially above commoditized tester-access services because it includes a qualified candidate and evidence |
| Studio/agency, later | **$199–$499/month** plus launch events | Higher-value ownership, multiple projects, roles, branded handoff, and audit trail; validate only after the individual workflow works |

An alternative pilot is a single **$399–$699 “idea to closed test” concierge package** with explicit scope and two iteration rounds. That is preferable during validation because it tests the actual outcome and exposes support costs. If customers will pay only $20–$40, the release-assurance model is unlikely to sustain the required support and security.

Avoid revenue share. The service does not control discovery or game success, and revenue share complicates trust, accounting, and account ownership. Avoid per-seat pricing for solo creators. Meter expensive native builds and AI generation transparently rather than introducing opaque “work units.”

## Principal risks and mitigations

| Risk | Why it matters | Initial mitigation |
|---|---|---|
| AI-builder feature compression | Rork and broad builders can add game templates and publishing quickly | Own a narrow, measurable release outcome and evidence model; integrate or export rather than compete on model novelty |
| Low game quality / store spam | Cheap generation produces repetitive, low-value apps that may violate Play or Apple policy | Curated mechanics, originality checks, per-title content review, minimum playability gate, rate limits, and rejection before release work |
| Creator economics | Most hobby games do not earn enough to justify long subscriptions | Sell creative completion and trusted release, not income; test agencies/promotional games as higher-WTP segment |
| Support destroys margin | Identity, signing, device, Gradle, and Console failures are individually messy | Android-only scope, supported device/account matrix, preflight doctor, good error evidence, capped iterations, paid exception handling |
| Store/API limitations | Legal attestations, account verification, first releases, country controls, and review remain partly manual | Explicit `HUMAN_ASSIST` states, BYO account, least privilege, guided Console deep links, never claim full automation |
| Credential or signing compromise | Multi-tenant release credentials are high-impact assets | Hardware/managed secret isolation, per-tenant keys and workers, short-lived tokens, audited scopes, incident/revocation design before pilots |
| Remote-device abuse | A device bridge could become a general remote-execution channel | App-scoped signed protocol, explicit pairing/consent, allow-listed operations, artifact identity verification, rapid revocation |
| Ownership ambiguity | AI assets, templates, fonts, and generated code may have conflicting terms | Clear license inventory/SBOM, approved asset sources, user declarations, owned repo and keys, export test |
| Retention cliff after launch | Owned-source users may cancel once published | Ongoing iteration, compatibility maintenance, regression/release checks, and portfolio management must earn renewal; never rely on lock-in |
| Apple policy and operational complexity | Template/generation rules, signing, Mac builds, review, and account roles differ materially | Defer iOS; later launch it as a separately validated product with direct content-provider submission |
| Publishing mistaken for distribution | A technically shipped game can have zero players | Make acquisition/marketing explicitly out of scope or partner-led; provide no success guarantee |

## Validation plan and gates

Run a six-week concierge validation before building multitenant self-service infrastructure.

### Week 1–2: problem and price discovery

- Interview 15–20 people who have recently attempted to make or publish a small mobile game: abandoned no-code users, GDevelop/Construct creators, designers, hobby developers, and two to five small agencies.
- Ask for the last concrete attempt, tools used, where it stopped, hours/money spent, account ownership preferences, and reaction to physical-device/release evidence. Avoid asking whether the idea “sounds useful.”
- Show three offers: $79/month self-service, $299 launch package, and $499 concierge outcome. Ask for a deposit or scheduled paid pilot.
- Launch a narrow page with the exact Android closed-test promise and a mechanic-family gallery. Measure qualified applications and paid conversion, not email signups.

### Week 2–6: ten paid concierge pilots

Use the current operator workflow with manual orchestration where safe. Do not pretend manual work is automated. Select customers whose concepts fit supported mechanics and who agree to own the Play account and provide truthful declarations.

Record:

- Time from accepted brief to first installed physical-device build.
- Number of iterations to owner GO/PIVOT/KILL.
- Staff minutes by category: design, build failure, device, account, declarations, store rejection, support.
- Build/device/AI variable cost.
- Completion and abandonment reason at every stage.
- Whether the customer can understand the release receipt and independently retain source/account access.
- Store policy defects found before upload and post-upload outcomes.

### Go, pivot, and stop thresholds

**GO to a tenant architecture and self-service alpha only if:**

- At least 4 of 10 qualified pilots pay at least $299 for closed-test delivery, or pay at least $59/month plus a launch fee.
- At least 5 of 10 reach a playable APK installed on their own phone without needing development knowledge.
- At least 4 reach a completed Google Play closed release when external tester participation is excluded from the denominator.
- Median direct staff intervention is at most 2 hours per successfully shipped title after the first two learning cases.
- At least 70% approve a supported core loop within two revision rounds.
- Variable cost stays below 40% of collected revenue.
- There are zero cross-tenant secret, signing, artifact, or device-authorization failures.

**PIVOT to a higher-touch studio/agency release-assurance service if** creators strongly value completion but individual willingness to pay is below sustainable support cost, while agencies will pay $1,000+ per delivered title or a meaningful retainer.

**NO-GO / stop broad product development if** fewer than 3 of 10 high-intent candidates pay, successful titles require more than 6 hours median operator intervention after learning cases, or most customers demand arbitrary app/tool functionality rather than the constrained game outcome. Do not answer lack of demand by expanding scope.

## Suggested sequence

1. **Concierge outcome:** ten paid Android pilots using the existing pipeline; manually bridge UI gaps and measure every minute.
2. **Creator portal:** guided brief, supported mechanic configuration, builds, owned source, and secure customer-device review.
3. **Closed-test release assurance:** BYO Play account, identity freeze, listing/declaration workflow, signed candidate, closed track, exact readback, and evidence receipt.
4. **Self-service hardening:** tenant isolation, billing, quotas, support tooling, export/recovery, policy checks, and a small template library.
5. **Production markets only after separate validation:** add exact country configuration, production authorization, pricing posture, rollback, and review operations. Preserve a human decision at this irreversible boundary.
6. **Evaluate extensions independently:** agencies/promotional games first; iOS or non-game tools only with separate demand and policy evidence.

## Final assessment

**GO:** Validate an Android-first, owned-output, physical-device and closed-test release-assurance service around constrained small games. The repository has rare and relevant implementation proof, the store workflow creates a real customer job, and a few hundred retained customers could support a useful small business.

**PIVOT if needed:** If consumer creators will not support the required service cost, sell the same evidence-heavy pipeline to small studios, design agencies, educators, or branded-game producers that value predictable delivery and auditability.

**NO-GO:** Do not first build a broad UI for arbitrary games and tools, a generic AI app builder, a shared publisher account, an iOS+Android promise, or production publishing “to selected markets.” Those propositions are crowded, operationally unbounded, and insufficiently supported by either repository capabilities or demand evidence.

The commercial opportunity is credible but narrow: **the product is confidence that a bounded game can safely cross the last mile, not unlimited software generation.**
