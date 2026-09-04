# Google Play closed-testing services research

Status: complete, checked 2026-09-02. The policy baseline below uses
only first-party Google sources. Commercial-service findings are recorded
separately in this document and do not override the policy baseline.

## Google policy baseline

### Applicability and current minimum

Google's mandatory pre-production test applies to an app published from a
**personal Play Console developer account created after 13 November 2023**. It
does not state this requirement for organisation accounts or older personal
accounts. Google describes personal accounts as the appropriate type for
students, hobbyists and amateur developers; an organisation account represents
an organisation or business and requires a D-U-N-S number. Account type should
therefore reflect the developer's real legal situation, not be selected merely
to avoid the test.

For an affected account, the current published minimum is **12 testers, not
14**. At the moment the developer applies for production access, at least 12
testers must be opted into the app's closed test and each must have remained
opted in continuously for the preceding 14 days. The closed test can begin only
after app setup is complete. [Google: testing requirements for new personal
accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
[Google: choosing a developer account
type](https://support.google.com/googleplay/android-developer/answer/13634885?hl=en)

“Continuously” refers to consecutive opt-in status. A tester who opts out before
14 days does not count; if they later opt back in, that tester needs a new
consecutive 14-day period. Google tells developers to keep testers opted in for
the full period. Testers need a Google or Google Workspace account, must be in
the configured email list or Google Group, and must individually use the
tester's opt-in link. [Google: testing requirements, FAQ and engagement
guidance](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
[Google: set up an open, closed or internal
test](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)

The public Help Centre does not specify a daily-launch rule, a required number
of sessions or a minimum number of minutes. That is not permission to use
inactive accounts: Google separately evaluates whether tester engagement was
sufficient, asks how features were exercised and can require more testing for
“insufficient tester engagement.” A robust test should therefore produce real,
app-appropriate use and feedback, not only 12 opt-ins or installs.
[Google: testing requirements and application
outcomes](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)

### Production-access application

Completing the numerical minimum only enables the developer to **apply**. It
does not automatically grant production access or publish the app. The Play
Console application asks for:

- how easy tester recruitment was;
- tester engagement, including whether all available features were used and
  whether use resembled expected production behaviour;
- a summary of feedback and how it was collected;
- the app/game's specific target audience;
- its user value proposition, or what makes a game unique;
- an estimated first-year install range;
- changes made because of the closed test; and
- how production readiness was determined.

Google reviews the application, usually within seven days but sometimes longer.
It may require the developer to continue closed testing, including when fewer
than 12 testers qualify or engagement is insufficient. Approval unlocks the
Production and Open testing pages; the app and any production release remain
subject to Google Play policy and review. Google therefore makes **no published
promise that 12 opt-ins plus 14 elapsed days will be approved**.
[Google: apply for production access and review
outcomes](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)

### Paid or third-party testers: published evidence boundary

The first-party Google sources reviewed for this baseline do **not explicitly
prohibit compensating closed-test participants or hiring a third party to
recruit/manage them**. They also do not certify testing vendors or exempt their
customers from Google's engagement and production-readiness review. Absence of
an explicit compensation ban is therefore not a guarantee that any paid service
or test will be accepted.

The material risk is a nominal service that supplies enrolments but no credible
testing. Google recommends testers representative of the intended audience,
feature coverage, a feedback channel, review of feedback and changes based on
what was learned. It expressly names insufficient tester engagement as a reason
for further testing. A vendor should consequently be evaluated on demonstrable
feature use, app-specific written feedback, continuity and replacement handling,
not just its promised tester count.
[Google: closed-testing best practices and review
outcomes](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)

The developer must answer the application truthfully. Google's Developer
Distribution Agreement requires information supplied to Google to be current,
true, accurate, supportable and complete. Fabricating feedback, feature use,
test-derived changes or other application answers to make nominal participants
look like an adequate test would conflict with that obligation.
[Google Play Developer Distribution Agreement, sections 2.1 and
11.4](https://play.google.com/about/developer-distribution-agreement.html)

Separate from the closed-test gate, Google expressly prohibits manipulating
public ratings, reviews or install counts, including fraudulent or incentivised
ratings/reviews and automated services that inflate installs. A paid QA service
must not be treated as permission to buy those store-promotion signals. This
policy is not evidence of a blanket ban on compensation for genuine private QA;
it is a clear reason to reject vendors that bundle fake installs, ratings or
reviews with the closed test. [Google: User Ratings, Reviews, and
Installs](https://support.google.com/googleplay/android-developer/answer/9898684?hl=en)

### Policy-safe criteria for comparing a low-friction service

A service is materially safer only if it can support all of the following:

1. At least 12 eligible testers remain opted in without interruption
   for the full preceding 14 days, ideally with spare participants for attrition.
2. Testers install through the official Play closed-test path and genuinely use
   the app in ways appropriate to its intended audience and feature set.
3. The developer receives app-specific feedback and an honest record of what
   was exercised, observed and changed.
4. The service does not promise guaranteed Google approval, fabricated feedback
   or ready-made questionnaire answers unrelated to the actual test.
5. Pricing, device/region coverage, replacement policy, privacy handling and
   refund/retest terms are disclosed before purchase.

Items 1–3 track Google's published criteria; items 4–5 are due-diligence
criteria inferred from Google's discretionary review and the developer's duty
to provide supportable information.

Google can change the threshold or review process. Recheck the controlling Help
Centre page immediately before paying a provider and before starting the
qualifying 14-day window.

## Commercial options

### How the comparison was made

No provider below is Google-approved. Service claims were checked against the
provider's current price, terms and refund pages; reliability was then weighted
by public evidence such as Google Play presence, independent marketplace order
history and third-party review volume. Provider success-rate and apps-published
claims were not treated as independently verified facts. Prices are the amounts
displayed on 2 September 2026 and can change or gain VAT, card or platform fees
at checkout.

The relevant purchase is genuine private QA and retention, not installs or
ratings. Google says closed-test users cannot leave public reviews, while its
policy prohibits manipulated ratings, reviews and install counts. A vendor that
bundles public ratings, automated installs or fabricated production-access
answers is therefore excluded regardless of price. [Google: test feedback is
private](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)
[Google: User Ratings, Reviews, and
Installs](https://support.google.com/googleplay/android-developer/answer/9898684?hl=en)

### Price-scope legend

The headline prices are not directly comparable. In the tables below:

- **per app/campaign** means one app, one qualifying 14-day run; another app or
  a repeat normally costs again unless a refund/retest promise applies;
- **bundle** means a fixed number of separate app campaigns;
- **subscription** is a recurring platform fee and often excludes tester
  rewards;
- **per tester/session** buys a completed research task, not 14 days of retained
  Play opt-in; and
- **quote** means the provider publishes no usable cash price.

Marketplace prices are the displayed base tier before Fiverr/Upwork fees, VAT
or other checkout tax. Promotional prices, localized currency displays and
seller packages can change. “Public evidence” below describes counterparty
history, not proof that Google will approve a particular test.

### Expanded turnkey-provider price comparison

| Provider / plan | Advertised price | Exactly what the price buys | Test coverage | Reliability evidence and concern |
| --- | ---: | --- | --- | --- |
| [Testers Community Starter](https://www.testerscommunity.com/android-app-testing-service) | USD 15 or EUR 14 | **One app / one 14-day campaign** | 15 testers | Largest public footprint found in the cheap specialist category: 50K+ Play downloads and 1,300+ Trustpilot reviews. Uses its shared Google Group and has one credible recent activity-verification complaint. |
| Testers Community Pro | USD 25 or EUR 24 | **One app / one 14-day campaign** | 25 testers; ASO add-on | Same footprint and shared-group caveat as Starter. The 10 extra testers are useful; the ASO report is irrelevant to eligibility. |
| [PrimeTestLab Starter](https://primetestlab.com/pricing-plan) | USD 19.99 + 5% = **USD 20.99** | **One app / one 14-day campaign** | 12 testers | 700+ Trustpilot reviews and individual-email CSV option, but no spare tester and provider claims remain self-reported. |
| PrimeTestLab Professional | USD 29.99 + 5% = **USD 31.49** | **One app / one campaign** | 20 testers | Same evidence; currently worse value than its own 25-tester promotion. |
| PrimeTestLab Enterprise promotion | USD 27.99 + 5% = **USD 29.39** | **One app / one campaign** | 25 testers | Best price/buffer ratio among providers with a substantial public footprint. The promotional inversion (25 testers cheaper than 20) may disappear. |
| [ClosedTest.app](https://www.closedtest.app/) | USD 19 / 29 / 39 | **One app / one 14-day campaign** at each tier | 12 / 16 / 20 testers | Clear no-approval-guarantee wording, dashboard, report and refund for provider non-delivery. Founded in 2026; 37 runs and network figures are self-reported, with no mature independent review record found. |
| [onTest](https://ontest.app/) | USD 19.99 | **One app / one 15-day campaign** | 12 testers | Dashboard, screenshots, three-day refund and rerun promise look good on paper. Its Play app showed only 10+ downloads and no rating; too new for a reliability recommendation. |
| [TestMyApps](https://testmyapps.app/pricing) | USD 15; USD 29 | **1 credit = one app campaign**; USD 29 buys **two app campaigns** | 14 testers for 16 days per credit | Excellent disclosed unit and small buffer. Testimonials are hosted by the provider; no meaningful independent service history was found. |
| [TestForPay](https://www.testforpay.com/) | EUR 28 / 48 / 78 | **One app/job/campaign** | 12 / 15 / 25 testers for 14 days | Paid-tester profiles and missions are more transparent than a shared group. Thin public history; a stated 15% platform fee and replacement wording are not consistently explained. Confirm checkout total first. |
| [12Testers.org (no hyphen)](https://12testers.org/) | USD 20 / 35 / 50 | **One app / one campaign**; tier also depends on app size and report depth | 12 testers for 14 days | Public phone/email, but no independent track record found and “100% approval” is not a promise the vendor can control. Low confidence. |
| [12Testers14Days.pro](https://12testers14days.pro/services) | USD 39 / 69 | **One app / one 14-day order** | 12 / 20 testers | Refund/retest pages and physical-device claims exist, but the business is new in 2026 and independent evidence is thin. |
| [MavenHandle](https://mavenhandle.com/android-testers) | USD 50 | **One app / one 14-day campaign**; no subscription or per-tester fee | 12+ testers | Named broader app-launch business and correctly disclaims control over Google approval. No service-specific external review history found. |
| [12RealTesters](https://12realtesters.com/) | **USD 69** | **One app / one complete 14-day campaign** | 14 assigned testers; up to 196 daily screenshots | The specialist site is new, but operator Keshav Infotech has a long-lived, high-volume Fiverr agency profile. No upfront payment; invoice becomes due after the count appears in Play Console. Only two spare testers and materially dearer. |
| [ClosedTest by MeritLedger](https://closedtest.meritledger.org/) | USD 59 | **One app / one 14-day “single service”** | 12+ testers | No Console login required and service/refund language is sensible. No independent history found for this exact offer. |
| [Play 12 Testers](https://www.play12testers.com/) | USD 249 | **One app / one managed 14-day program** | 12 tester seats plus QA reporting | Stronger QA positioning but no buffer and roughly 8–17 times the sensible specialist price. Poor fit for a simple eligibility run. |
| [12-testers.org (hyphen)](https://12-testers.org/pricing) | Paid price not public | Its in-app **12 Testers Pack covers one app campaign**; “Cheese” is platform credit | 12 accounts for 14 days | Free reciprocal community is usable, but paid localized price appears only inside the app/checkout. Not price-transparent enough for a recommendation. |
| [12testers.com](https://12testers.com/) | USD 11.99 / 15.99 for one app; USD 34.99 / 64.99 for 5 / 10 apps | **One app campaign** at the two small tiers; **bundle of 5 / 10 campaigns** at the bulk tiers (about USD 7.00 / 6.50 per app) | 12 testers and 14 days per app | Extremely low effective price, but the offer includes Play rating/review activity and higher tiers add unnecessary remote access. Those are potentially policy-problematic; avoid despite the apparent bargain. |

The price for 12RealTesters changed from USD 59 during the first research pass
to USD 69 on its live page; USD 69 is the current figure used above. Any
provider page can change just as quickly, so recheck checkout immediately before
buying.

### Marketplace listings: cheap, but seller-specific

| Listing | Advertised base price and unit | Coverage | Evidence / concern |
| --- | --- | --- | --- |
| [Naina K on Upwork](https://www.upwork.com/services/product/development-it-test-an-android-app-to-reach-20-testers-limit-for-14-days-1742503681529192448) | **USD 15 per Project Catalog order = one app/campaign** | 12 testers, 14 days; individual emails and evidence | Government-ID-verified seller, 100% Job Success, 4.9/5 across about 30 reviews and several exact closed-test reviews. Exactly 12 has no buffer; “100% approval” wording overreaches. **Best marketplace fallback.** |
| [Elijah A on Upwork](https://www.upwork.com/services/product/development-it-closed-testing-20-testers-12-testers-mobile-app-testing-12-testing-2043774420204236261) | **USD 15 per order / one app** | 12 testers, 14 days | The listing simultaneously shows four-day delivery for a 14-day test. Treat that contradiction as low confidence. |
| [Ferry9020 on Fiverr](https://www.fiverr.com/ferry9020/do-computer-networking-task-using-cisco-packet-tracer-ensp) | About **USD 10 / EUR 9.07 per gig = one app/campaign** | 12 testers, 14+ days | About 22 exact-gig reviews and 100 completed orders, but the URL is a repurposed networking-service slug and recent purchases shown in reviews often cost more than the headline tier. |
| [Farhan955 on Fiverr](https://www.fiverr.com/farhan955/provide-20-testers-for-playstore-for-14-days-a8fe) | **USD 10 per gig / one app** | 12 testers, 14 days | Mature seller-level activity (4.9, 180+ reviews, 700+ orders), but verify how much belongs to this exact gig and why delivery is listed as 21 days. |
| [Muhammad Junaid on Fiverr](https://www.fiverr.com/junaidiqbal_59/test-your-mobile-app-for-14-days-on-12-real-devices-for-internal-qa) | **USD 10 / 15 / 25 per app campaign** | 12 / 20 / 25 testers | Clear tier-to-app unit, but only one exact-gig review was visible. Low evidence. |
| [Thomaswalker282 on Fiverr](https://www.fiverr.com/thomaswalker282/provide-12-testers-for-14-days-closed-testing-for-your-android-app-on-googleplay) | **USD 15 / 25 / 50 per app campaign** | 12 / 15 / 20 testers; top tier adds report | Clear offer, but no meaningful public order/review history was visible. Low evidence. |
| [Appexsoul on Fiverr](https://www.fiverr.com/appexsoul/provide-real-12-testers-for-google-play-console-as-android-app-close-testing) | **USD 40 per app campaign** | 12 testers, 14 days, feedback/screenshots/report | 4.9/5, 41 reviews and 364 seller orders were visible. More service-specific evidence than most Fiverr offers, but no safety buffer and expensive relative to PrimeTestLab. |
| [Microprogrammer on Fiverr](https://www.fiverr.com/microprogrammer/test-your-app-for-google-play-close-testing-with-12-active-testers) | USD 10 buys only six testers; qualifying tier is **USD 15 per app** | 12 testers at Standard; 20 at USD 20 Premium | The search headline can make the non-qualifying USD 10 tier look sufficient. Only one exact-gig review was visible. |
| Beststudio1 on Fiverr | **USD 10 per app campaign** | 12 testers, 14 days | Hundreds of reviews appear attractive, but the listing URL was repurposed from a logo-animation gig. Review count is therefore not reliable evidence for this testing service; avoid. |

Fiverr and Upwork hold payment and provide a dispute path, but that protects the
transaction, not Google approval. Ask the seller to state in the order itself:
the exact app/package, tester count, consecutive dates, individual-email or
group method, replacement terms, report/evidence deliverable and refund trigger.

### Reciprocal communities and general beta platforms

| Option | Price unit | What it actually buys | Fit for this request |
| --- | --- | --- | --- |
| Testers Community free exchange | USD 0; **credits earned by testing other developers' apps** | One campaign after sufficient reciprocal work | Cash-cheapest, time-expensive. Requires repeated participation and coordination, contrary to “minimum friction.” |
| 12-testers.org free exchange | USD 0; **Cheese credits / reciprocal tests** | One app campaign after earning enough platform credit | Same trade-off; attrition still needs monitoring. |
| Reddit / Google Groups exchanges | USD 0; no billing unit | Informal one-for-one testing | Highest coordination and continuity risk; not recommended when time is scarce. |
| [Beta Family](https://wifi-signal-strength-test-app.betafamily.com/pricing) | USD 0/month for 1 app; USD 49/month for 3 apps; USD 399/month for 10 apps | **Monthly platform subscription**; rewards to testers are extra | Real, long-running panel, but the free plan uses own/unrated testers and paid plans do not include tester incentives or guarantee 14-day retained opt-in. More setup, not turnkey. |
| [BetaTesting](https://work.betatesting.com/pricing) | One-time credits roughly USD 23–39 each; service states an average **USD 22 per tester** | **Per tester/test task**; a simple 12-person session averages about USD 264, while a 14-day longitudinal test costs more | Strongest genuine longitudinal-research option found and can collect tester emails, but an order must be designed for Play retention. High quality, far above the budget category. |
| [Lyssna](https://help.lyssna.com/en/articles/4953377-plan-and-pricing-overview) | Free platform plus **USD 1 per test-minute per panel response**; USD 199/month Growth | **Per response/session**, not per app; e.g. 12 people × 10 minutes = USD 120 | Useful for one-time UX evidence, not continuous Play opt-in. Repeated 14-day sessions quickly become expensive and still require custom coordination. |
| [Userlytics](https://www.userlytics.com/user-experience-research/platform-capabilities/quantitative/) | From USD 12/respondent session on Enterprise or USD 15 on custom plans | **Per respondent/session**; 12 one-off sessions start around USD 144–180 plus plan constraints | Established UX research, not a packaged Play closed test; pricing/retention needs a quote. |
| [Testbirds](https://www.testbirds.com/en/why-testbirds/platform-pricing/) | EUR 28 per BirdCoin; credits consumed **per tester/device/service scope** | Credit package; exact 14-day app study requires an individual offer | Established managed crowdtesting, but price is not inferable without a quote and will not compete with specialist services. |
| [Test IO Now](https://now.test.io/) | EUR 749 for one credit; EUR 6,741 for ten | **One credit = one test up to 12 hours**, not one app for 14 days | Reputable QA category but explicitly the wrong duration/unit. Enterprise custom is needed for longitudinal work. |
| [Test IO](https://get.test.io/pricing/) | **Quote only** | Custom crowdtesting package | No public small-developer price and no turnkey 12/14 offer. |
| [Ubertesters](https://ubertesters.com/faq-crowd-testing/) | **Quote only** | Pilot project or ongoing retainer | Real managed QA; a small minimum purchase applies. Likely overkill and requires sales contact. |
| [Applause](https://www.applause.com/pricing-inquiry/) | **Quote only** | Pilot, annual or multi-year managed engagement | Very strong enterprise counterparty, but explicitly custom/enterprise rather than a cheap one-app gate. |
| [UserTesting](https://www.usertesting.com/plans) | **Quote-only subscription**, consumed in Session Units | Standard 20-minute panel session uses 10 units per participant | Good for product insight, not 14-day opt-in; no public dollar price for the required capacity. |

The established research platforms are “more reliable companies” but not more
reliable ways to satisfy this exact Google gate unless they contractually agree
to keep the same named participants opted in for the full period. A batch of 12
excellent one-hour usability sessions is still not the required 14-day cohort.

### Shortlist

| Option | Price observed | What is included | Public reliability evidence | Main drawbacks | Verdict |
| --- | ---: | --- | --- | --- | --- |
| [Testers Community Starter](https://www.testerscommunity.com/android-app-testing-service) | EUR 14 on its regional reviews page; USD 15 on its service page | 15 testers, 14 days, standard feedback report, email support and a rejection refund or free retry | Its [Google Play app](https://play.google.com/store/apps/details?id=com.testerscommunity) showed 50K+ downloads, a 4.8 rating and about 1.7K reviews; [Trustpilot](https://www.trustpilot.com/review/testerscommunity.com) showed 1,303 reviews and a 5.0 score | Uses a provider-controlled shared Google Group; its terms disclaim testing thoroughness despite the separate refund promise; one recent Trustpilot complaint reported dashboard activity but no registrations in the customer's own backend | **Cheapest established option**, acceptable when the app has no sensitive data and the developer verifies feedback rather than trusting the dashboard alone |
| [Testers Community Pro](https://www.testerscommunity.com/android-app-testing-service) | EUR 24 / USD 25 | 25 testers, 14 days, the same refund promise, priority support and an ASO report | Same public footprint as Starter | Same shared-group and evidence caveats; the added ASO report is not material to Google's test gate | Better buffer than Starter for only about EUR 10 more, but PrimeTestLab has a more auditable enrolment option at a similar price |
| [PrimeTestLab Enterprise](https://primetestlab.com/pricing-plan) | USD 27.99 plus a stated 5% service fee | 25 testers, 14 days, live dashboard, comprehensive report, support, questionnaire guidance, free retesting and a refund promise | [Trustpilot](https://www.trustpilot.com/review/primetestlab.com) showed 721 reviews and a 4.9 score; the site exposes a US contact address and Stripe checkout | Site volume claims exceed the count visible on Trustpilot and remain self-reported; the 25-tester price was promotional and oddly lower than its 20-tester plan; international testers may require wide closed-track country availability | **Best value and recommendation**: a large safety margin and app-specific report for about USD 30 |
| [12RealTesters](https://12realtesters.com/) | USD 69 | 14 assigned testers, one screenshot per tester per day, monitoring and one free repeat for an engagement-related rejection | Payment is not due until the required count is visible in Play Console; operator [Keshav Infotech has a long-lived Fiverr agency profile](https://www.fiverr.com/agencies/keshavinfotech) with 1,623 reviews, including an Android closed-testing review | The dedicated service itself is new; payment becomes normally non-refundable once the tester-count milestone is reached; only two spare testers; more than twice the recommended option's price | Best counterparty/evidence posture if screenshots and an established operator justify the premium, but not the cheapest sensible choice |
| [Appexsoul on Fiverr](https://www.fiverr.com/appexsoul/provide-real-12-testers-for-google-play-console-as-android-app-close-testing) | USD 40 before Fiverr fees/tax | 12 testers, daily use, feedback, screenshots, summary and questionnaire document | The listing showed 4.9/5 from 41 reviews and 364 seller orders; Fiverr adds marketplace payment/dispute handling | Exactly 12 gives no safety buffer; quality depends on one seller; questionnaire text must be adapted truthfully, not copied | Reasonable fallback for buyers who value marketplace recourse over price |

### Lower-confidence or poor-fit options

- [onTest](https://ontest.app/) has attractive paper terms: USD 19.99 for 12
  testers over 15 days, daily screenshots, a dashboard, automatic replacement,
  a three-day unconditional refund and a free re-run before its approval refund.
  However, its [Google Play
  app](https://play.google.com/store/apps/details?id=app.ontest.testers12.days14)
  showed only 10+ downloads and no visible rating. It is too new to call reliable,
  and exactly 12 testers leaves no immediate buffer.
- [TestForPay](https://www.testforpay.com/) is a transparent paid-tester
  marketplace: EUR 28 for 12 testers or EUR 48 for 15, with real-device profiles,
  daily missions, feedback and a tester-related refund. Its public history is
  still thin, the Starter plan has no spare testers, and its page is inconsistent
  about whether automatic replacement applies to Starter or only higher plans.
- The free [Testers Community
  app](https://play.google.com/store/apps/details?id=com.testerscommunity),
  [12 Testers](https://12-testers.org/pricing) and Reddit/test-for-test groups can
  reach zero cash cost. They require testing other developers' apps, daily
  coordination and chasing attrition. That directly conflicts with the stated
  low-time, low-friction requirement, and public reviews report pack dropouts.
- [Play 12 Testers](https://www.play12testers.com/) charges USD 249 for 12 seats
  and QA-grade reporting. It may fit a funded product needing structured QA, but
  it is poor value for this narrow eligibility problem and still provides no
  spare testers or Google guarantee.
- Generic bargain listings and sites offering ratings, reviews, automated
  installs or “guaranteed Google approval” without app-specific evidence should
  be avoided. An observed example advertised “Feedback & Rate on google play,”
  which conflicts with Google's statement that test users cannot leave public
  reviews and is not useful evidence for production access.

## Recommendation

For the lowest practical risk without doing recruitment work, buy the current
**PrimeTestLab 25-tester plan** at about USD 29.39 before tax. Prefer its
downloadable individual-email CSV over its shared Google Group so the eligible
cohort remains visible and controlled in the developer's Play Console. The 13
extra participants reduce attrition risk, while the report provides real source
material for Google's feedback and readiness questions. Treat any supplied
questionnaire wording as a template and rewrite it from what actually occurred.

If absolute cash cost matters more, **Testers Community Starter** at EUR 14/USD
15 is the cheapest option with a substantial public footprint. Its 15 testers
give a small buffer. Because of the shared-group model and the recent activity
complaint, require app-specific feedback, retain the report and verify any
observable usage rather than relying solely on its dashboard. Use its published
[refund process](https://www.testerscommunity.com/refund-policy) within 14 days
of a Google rejection if needed.

The additional roughly USD 40 for 12RealTesters buys more daily evidence and a more
established operator, not a higher Google-guaranteed outcome. It is a reasonable
privacy/conservatism choice but unnecessary for a simple offline game.

## Minimum-friction, defensible execution

1. Use a stable closed-test build with a working feedback address. Give the
   provider a one-page feature checklist; do not ask for generic daily launches.
   For a small game this should cover first launch/tutorial, the normal play
   loop, failure/retry, result/replay, settings, background/resume and the
   privacy-policy link.
2. Give the service only what it needs: tester eligibility setup and the public
   Play opt-in link. Do **not** provide Play Console credentials, a service
   account, signing keys, source code or a standalone APK/AAB. If the app has
   login, use limited test accounts with no real user data.
3. Keep at least 15 opted-in people throughout the period. A replacement who
   joins late needs their own consecutive 14 days, so replacement is not an
   instant repair for a broken minimum.
4. Retain the tester list/group, opt-in dates, service invoice, feature script,
   feedback, screenshots/report, bug decisions and any changed build. Do not
   invent a change if the test found no material defect; explain truthfully what
   was verified and why the build is ready.
5. Apply only after Play Console shows the app eligible and at least 12 current
   testers have each completed the preceding 14 days. Keep the closed test live
   while Google reviews the application.
6. International panels often tell customers to enable every country. Google's
   setup documentation says country availability changes affect testing and
   production tracks. Do not enable jurisdictions the app cannot legally serve;
   instead require a provider whose testers are in allowed countries.

For this repository specifically, Route Forge's current release contract binds
the closed track to `polar-thread-qa@googlegroups.com` and explicitly excludes
recruiting or impersonating testers from the automation contract. Hiring a
provider is an owner decision, and changing to a provider group or email cohort
must be recorded as an intentional release-contract update before the release
tooling mutates Play state.

## Expanded dedicated-provider catalog

<!-- Expanded dedicated-provider catalog: start -->

Checked 2 September 2026. This catalog expands the market scan to every
dedicated service for which a current first-party service, pricing, or Play
Store page exposed enough detail to identify the product. Prices are the
provider's displayed prices, not converted estimates, unless the provider
itself displayed an estimate. “Per app” means one package name / one closed-test
campaign; it does not mean production access for every app in the developer
account. Provider claims about humans, devices, activity, approval rates, app
counts, and reports remain self-reported unless the external-footprint table
says otherwise.

### Price, billing unit, delivery, and remedy

| Provider | Displayed price and mandatory fees | What that price buys | Enrolment and evidence | Refund / re-test terms | Assessment and material caveats |
| --- | --- | --- | --- | --- | --- |
| [Testers Community](https://www.testerscommunity.com/pricing) | **USD 15 per app**, one time, 15 testers; **USD 25 per app**, one time, 25 testers. Current page says no hidden fees. Optional Deep Testing add-on is **USD 50 per submission**. | One app through one 14-day cycle. | Developer submits the closed-test opt-in link. Dashboard, tester-feedback report, and production-access answer template are included; Pro adds an ASO report. | If production access is rejected after the required test, choose a re-test or refund; [refund request must be made within 14 days of the rejection](https://www.testerscommunity.com/refund-policy). | Best-established low-price option in this scan. Starter has a three-tester buffer. A provider-controlled dashboard is not proof of the developer's own backend activity, so retain and check app-specific feedback. |
| [PrimeTestLab](https://primetestlab.com/pricing-plan) | Starter **USD 19.99 + 5% = USD 20.99 per app**; Enterprise **USD 27.99 + 5% = USD 29.39 per app** for 25 testers; Professional **USD 29.99 + 5% = USD 31.49 per app** for 20 testers. One-time prices. | One app through one 14-day cycle. The current promotion unusually makes 25 testers cheaper than 20. | Developer can use the provider's Google Group or download its individual-email CSV. Dashboard, written bug report, and questionnaire template included; report depth varies by tier. | Free full re-test or full refund if Google does not grant production access after the test, according to the price/FAQ pages. | Strong buffer/value at 25 testers. Site claims of 2,200+ reviews and 7,400+ approvals are vendor claims and do not match the smaller directly visible Trustpilot count below. |
| [onTest](https://ontest.app/) | **USD 19.99 one time** for the Production Pass; optional Expert Analysis Report **USD 29.99**. Paddle may add/remit VAT, GST, or sales tax at checkout. | One app/package for 12 devices/testers and 15 days (14 plus one advertised bonus day); no subscription. | Its current Play listing says to add the provider tester group. Live dashboard, daily screenshots, install proof, CSV export, and bug/crash reports are included. | Unconditional refund in the first three days; thereafter a free re-run following non-approval, then a full refund under its [terms](https://ontest.app/terms). | Clear terms and evidence, but exactly 12 leaves no independently enrolled day-one buffer. The service and Play app are new. |
| [BySho²](https://bysho2.com/en/google-play-closed-test) | **JPY 3,500 including tax** for 12 testers (provider displayed about USD 23.33); no direct-checkout service fee. Optional issue report **JPY 2,000** and application-support materials **JPY 1,000**. A custom 1–11 tester order starts at a displayed **JPY 500+**, with the exact total at checkout. | One paid order for one package name, 12 testers, 14 days; or a selected partial tester count. | Individual tester emails must be added to the developer's Play email list. Base package includes a completion report, but no daily report, issue report, detailed logs, or application material unless the relevant add-on is bought. | No customer-requested cancellation/refund after payment. Missing work is re-performed; if provider-caused non-delivery cannot be re-performed, the unprovided portion is refunded. Qualifying tester-count/continuity follow-up is unlimited for 90 days. See the unusually specific [package terms](https://bysho2.com/en/google-play-closed-test/terms). | Best contractual disclosure found. The useful application-material configuration costs **JPY 4,500**; adding the issue report makes it **JPY 6,500**. No meaningful external service footprint was found. Android 13+ is required. |
| [TestForPay](https://www.testforpay.com/) | Promotional Starter **EUR 28**, Growth **EUR 48**, Pro **EUR 78**. Each app is a separately billed testing job. [Terms](https://www.testforpay.com/terms) define the developer payment as tester compensation plus a mandatory **15% platform fee**, but the page does not clearly say whether the displayed plan price is before or after that fee; confirm the checkout total. | Respectively 12, 15, or 25 testers for 14 days. | Developer receives individual emails in the dashboard, approves applicants, pastes the emails into Play Console, and returns the opt-in link. Dashboard, daily missions, screenshots, and feedback are offered. | Full refund for a rejection specifically attributable to tester compliance; pro-rata refund for undelivered slots. Completed tester compensation is final. See [refund policy](https://www.testforpay.com/refund). | Transparent marketplace mechanics, but the current page contradicts itself: the pricing introduction says every plan includes automatic replacement, while the FAQ says Starter replacements cost extra and only Growth/Pro include them. Treat the checkout and replacement policy as unresolved. |
| [TestFi](https://www.testfi.app/google-play-12-testers) | **USD 39.99 flat per app**, one campaign, no subscription. Partial-seat pricing is quote-only by email. | 16 testers for 14 days, with four day-one spare seats. Every additional app requires another USD 39.99 campaign. | Individual Gmail addresses appear as testers join and are added by the developer. Install screenshot, two check-ins, tester/date activity, written feedback, and a downloadable compliance report are included. | If fewer than 12 testers complete the window, the campaign is repeated at no charge; no cash-refund promise is stated on the campaign page. | Most explicit unit, buffer, and evidence description. However, its claim that an uninstall restarts opt-in continuity is not Google's published wording, and the external footprint remains small. |
| [12RealTesters](https://12realtesters.com/pricing) | **USD 69 per app**, one 14-day campaign. **USD 0 upfront**; payment becomes due after the tester milestone is visible in the developer's Play Console. This supersedes the USD 59 price recorded earlier in this document. | 14 assigned testers (12+2) for 14 days. | Developer adds the supplied tester accounts. One screenshot per tester per day, up to 196 screenshots, is included; no separate consolidated bug report is promised in the price. | No charge if cancelled before the milestone. Normally non-refundable after the milestone/payment; one additional eligible testing round under its re-test policy. | Strongest pay-after-visible-milestone structure and extensive evidence, but expensive and only a two-person buffer. |
| [Play 12 Testers](https://www.play12testers.com/) | **USD 249** for one “Play Store 12 Testers Program.” The site presents one program but does not expressly say “per app”; obtain that scope in the pre-payment fit check. | One managed 12-tester, 14-day workflow appears intended. | Enrolment mechanism is not disclosed. Daily progress updates, reproducible bug/UX report, device/scenario evidence, and launch-readiness summary are included. | Proportional refund for undelivered scope; one additional support cycle for a rejection directly related to testing scope. It expressly does not guarantee Google approval. | The only genuinely QA-heavy package in the catalog, but about 10–17 times the price of the inexpensive gate-focused services and still has no spare testers. Poor value for a simple offline game. |
| [MavenHandle](https://mavenhandle.com/android-testers) | **USD 50 one time**, no subscription or per-tester charge. The page calls this the whole service but does not expressly define multi-app use; treat it as one app/order. | 12+ testers for one 14-day window. | Testers opt in through the app's link. No dashboard, screenshots, feedback report, or questionnaire evidence is promised on this product page. | Its site-wide [refund policy](https://mavenhandle.com/refund) says all paid services are non-refundable except mandatory consumer-law rights. | Clear price and established broader service site, but thin deliverables and the least buyer-friendly refund policy among the mid-priced vendors. |
| [ClosedTest by MeritLedger](https://closedtest.meritledger.org/) | **USD 59**, one-time “single service” order; no subscription or credit system. | One order with 12+ testers and 14 days of testing support. | Requires app name, package name, contact email, and testing link; no Console password. Order-status tracking and email support are shown, but no tester-level report or screenshots are promised. | “Service support or refund” if it cannot deliver the described coordination; no detailed refund timetable or approval guarantee. | Clear unit and no-login posture, but sparse evidence, no visible tester buffer beyond “12+,” and no meaningful external footprint found. |
| [App Testing Community](https://www.apptestingcommunity.com/) | Starter **INR 499 per app**; Pro Pack **INR 1,199 for 3 apps** (INR 399.67/app); Agency **INR 2,899 for 10 apps** (INR 289.90/app). Each price is one-time and each app gets its own cycle. | 12 testers per app for 14 continuous days. | Accepts a closed-track link or tester-group email list. Daily monitoring is included. The general feature list promises written feedback, but the plan table adds written feedback only at Pro and above; confirm Starter's report before paying. | Full refund only if it cannot supply 12 testers. Once testers opt in and a cycle starts, the fee is non-refundable. | Lowest clearly stated multi-app bundle, but all reputation numbers are self-published and the report entitlement is internally inconsistent. |
| [TestersNetwork / TesterBee](https://testersnetwork.com/) | Promotional **USD 14.99 per app** for 12, **USD 18.74 per app** for 15, **USD 31.23 per app** for 25; one-time, no hidden fees claimed. Checkout and login move to a different disclosed operator domain, TesterBee. | One app, 16-day window (14+2), at the selected tester count. | Developer shares the opt-in link; eligibility-list mechanics are not clearly stated. Dashboard, written bug/feedback report, and questionnaire answers are promised. | Free re-test or refund after non-approval, according to the FAQ. | Attractive paper value. The split marketing/checkout domains and lack of an independent footprint justify treating it as new/unverified until a small purchase is proven. |
| [12Testers.io](https://www.12testers.io/) | Current home page: Starter **USD 14.99/app** up to 50 MB; Professional **USD 32/app** up to 120 MB; Game Testing **from USD 50**. Taxes are said to apply where relevant. | One app, 12 devices, 14 days; Game scope varies. | Individual tester-email list, daily use, detailed engagement/custom reports; Professional adds questionnaire help. | Free restart for insufficient testing; refund if the provider cannot fulfil. Current [refund page](https://www.12testers.io/refund-policy) differs from the cancellation language in its terms. | **Do not buy without written confirmation:** its January terms still list Starter USD 32, Professional USD 52, and Game USD 70, contradicting the current home page; the refund page and terms also describe different refund windows. |
| [12-Testers.com](https://12-testers.com/) | **USD 45 per app** for the full 14-day service. | 12 testers for 14 days. | Sends an individual tester email list; promises daily launches, crash-detection reporting, questionnaire guide, and policy check. | Only a generic “satisfaction guarantee” is visible; detailed terms timed out during review. | Current, simple offer, but no independently verifiable footprint or precise remedy. Not competitive at USD 45 without stronger evidence. |
| [TesterCommunity.com](https://testercommunity.com/) (singular) | Basic **USD 19 one time**, Standard **USD 32**, Premium **USD 99**. The page does not expressly say “per app”; one app/order is implied and must be confirmed. | 12, 18, or 25 testers respectively, each for 14 days. | Submit app details and “Google Play Console email”; report and support are promised. It does not state whether that email is merely contact identity or whether any Console role is requested. | FAQ headings mention refunds, but no precise, fetchable refund rule was found. | Easy to confuse with the established plural-domain Testers Community. No direct external footprint was found; do not disclose Console access and confirm the billing unit/refund in writing. |
| [12Testers14Days.pro](https://12testers14days.pro/services) | **USD 39 flat** for 12 testers; **USD 69 flat** for 20. One app/order is implied but not explicitly defined on the price page. | 12 or 20 testers for 14 days. | Individual emails plus opt-in link; daily use and feedback report. | Free 14-day re-test for insufficient-testing rejection. The home page uses “money-back” language, while the visible FAQ specifically promises a free re-test; confirm whether cash refund is actually available. | Current but unverified. The site repeats the same testimonials many times and publishes claims such as “uninstalls do not happen”; those are credibility warnings. |
| [12 Testers Community](https://www.12testerscommunity.com/) | Starter **USD 14.99**, Professional **USD 24.98**, Enterprise **USD 31.23**, one time. Terms say a service fee is added at checkout despite the home page saying “no hidden fees.” One app/order is implied; multi-app discounts are quote-only. | 12, 20, or 25 testers for 14 days. | Individual tester list, live dashboard, daily progress, and PDF report. | Free re-test or full refund claimed. | **Not recommended without counterparty verification.** It duplicates PrimeTestLab's unusual 7,400-app/99.9%/2,200-review claims and even references the same COSTERA CRM sample report, while its displayed prices/fees conflict. No matching independent review footprint was found. |
| [ClosedTestHelp / BOLT UIX](https://www.closedtesthelp.com/) | The same first-party site conflicts between **INR 299 one time**, “plans start at INR 599,” and **INR 599 / USD 6.50** for the named service. Billing appears to be one app upload/request; exact checkout unit is not documented. | 12 testers for 14 days; a free reciprocal Reddit route is also promoted. | Provider Google Group, progress tracker, production-answer help, and QA report are advertised. | Money-back guarantee plus extensions/free testing if requirements are not met, but no detailed legal refund page was found. | Has a real Play Store footprint, but **price cannot be trusted before checkout**. Its site claims 26K+ downloads whereas Play currently displays 10K+, and the site alternates INR 299 and INR 599 on the same product pages. |
| [Test Pilot Pro](https://play.google.com/store/apps/details?id=in.factictionary.test_pilot_pro) | Play listing advertises **INR 299 / USD 3.99 one time** for Premium; free trial is 3 testers for 7 days. The listing does not explicitly state whether Premium covers only one submitted app, so confirm before purchase. | Advertised 12 testers for 14 days. | Google Group integration, dashboard, automated install/usage verification, screenshots, and reports. | No refund or re-test term is disclosed in the Play listing. | Very cheap but very new (50+ downloads in the visible store page). The same listing incorrectly says Google requires 20+ testers before later advertising 12; not reliable enough to recommend. |

### Offers rejected on policy or account-safety grounds

- [12testers.com](https://12testers.com/) displays **USD 11.99/app**,
  **USD 15.99/app**, **USD 34.99/5 apps**, and **USD 64.99/10 apps**, each
  with 12 devices for 14 days. It supplies individual emails and video proof,
  but every tier advertises “Feedback & Rate on google play,” and higher tiers
  add unnecessary AnyDesk access. Closed-test users cannot leave public reviews;
  buying ratings is outside the legitimate QA purpose. Reject despite the low
  sticker price.
- [IconikAI](https://www.iconikai.com/services/android-app-publishing)
  advertises **USD 50 one time** for 12 testers/14 days, a report, questionnaire
  answers, releases, and production-access submission. It asks the developer to
  grant its account a Play Console tester-manager role and asserts that Google
  expects at least three releases during the period, which is not in Google's
  published minimum. The access requested is unnecessary for recruiting
  testers; reject unless the service is separately security-reviewed and its
  Console permissions are narrowed.

### External footprint, kept separate from provider claims

Only directly visible Google Play, Trustpilot, or marketplace pages were used
for this column; testimonials embedded on a vendor's own site are not external
evidence.

| Provider | Direct external footprint observed | What it establishes — and what it does not |
| --- | --- | --- |
| Testers Community | [Google Play](https://play.google.com/store/apps/details?id=com.testerscommunity): 50K+ downloads, 4.8 stars, about 1.85K reviews. [Trustpilot](https://www.trustpilot.com/review/testerscommunity.com): 1,303 reviews, 5.0 TrustScore at review time. | Strongest independent volume in the category. It establishes that many people used/reviewed the service or community app, not that every paid tester genuinely exercised every customer's app. The Play reviews include both a positive paid-plan report and complaints about weak reciprocal-pack participation. |
| PrimeTestLab | [Trustpilot](https://www.trustpilot.com/review/primetestlab.com): 719 reviews and 4.9 TrustScore. | Substantial service-specific footprint, though materially below the vendor's “2,200+ reviews” marketing claim. |
| 12RealTesters / Keshav Infotech | [Fiverr agency](https://www.fiverr.com/agencies/keshavinfotech): 1,623 agency reviews, 5.0, established 2008; its [specific closed-testing gig](https://www.fiverr.com/keshavdeveloper/provide-12-testers-for-google-play-console-android-app-closed-testing) showed 27 reviews and 5.0. | Strong operator history and some exact-service history. Most agency reviews concern other development services, so the 27 gig reviews are the more relevant number. |
| TestFi | [Trustpilot](https://www.trustpilot.com/review/testfi.app): 7 reviews and 3.7 TrustScore. | Confirms a real, young crowdtesting marketplace, but sample size is too small to establish reliable 14-day closed-test delivery. One negative review concerns tester payout rather than a developer campaign. |
| ClosedTestHelp | [Google Play](https://play.google.com/store/apps/details?id=com.boltuix.w3): 10K+ downloads, 4.4 stars, about 230 reviews. | Meaningful live-app presence, but it directly contradicts the vendor site's 26K+ download claim and does not resolve the INR 299/599 price conflict. |
| onTest | [Google Play](https://play.google.com/store/apps/details?id=app.ontest.testers12.days14): live first-party app with matching developer/site identity. | Confirms a real store presence, but the page showed no meaningful rating/download history yet. |
| Test Pilot Pro | [Google Play](https://play.google.com/store/apps/details?id=in.factictionary.test_pilot_pro): 50+ downloads and no visible rating. | Confirms the app exists; too new to support a reliability conclusion. |

For every other catalog entry, the constrained check found no direct,
service-specific Play Store, Trustpilot, Fiverr, or Upwork history that was both
clearly attributable and useful. That is not proof that none exists; it means
the provider's own testimonials and volume claims should not be used as
reliability evidence.

### Revised buying interpretation

The broader scan changes the price picture, but not by making the very cheapest
pages trustworthy:

1. **Lowest price with meaningful public history:** Testers Community Starter,
   **USD 15 per app**. It includes 15 testers rather than 12, has the largest
   directly visible external footprint, and states the billing unit clearly.
2. **Best low-cost buffer and developer-controlled enrolment:** PrimeTestLab
   Enterprise, **USD 29.39 per app including its mandatory 5% fee**, for 25
   testers. Use its CSV rather than its shared group. Its marketing numbers are
   inflated relative to the directly visible review count, but 719 reviews are
   still substantial for this niche.
3. **Best contract wording:** BySho², **JPY 3,500 per app** at base or **JPY
   4,500** with application-support material. Its disclosure is much better
   than most competitors, but the base tier omits app-specific issue feedback
   and there is no meaningful external service history.
4. **Best payment milestone/evidence, at a premium:** 12RealTesters, now **USD
   69 per app**, due only after tester progress is visible, with up to 196 daily
   screenshots. It is no longer a USD 59 option.
5. **Promising but not yet proven:** onTest at **USD 19.99 per app** and TestFi
   at **USD 39.99 per app** have unusually clear product detail, but each has a
   small external footprint. They are reasonable second-choice trials only if
   paid through a dispute-capable processor and the developer verifies tester
   activity independently.

The INR 299–599 offers are cheaper in cash, but their price/terms inconsistencies
make them worse “minimum friction” purchases: a failed or disputed cycle costs
another 14 days. Do not choose a vendor solely because its page says
“guaranteed approval”; Google retains the decision.

### Providers found but excluded from the priced catalog

- [12 Testers](https://12-testers.org/pricing) has a free reciprocal path and
  in-app “Cheese” packs, including a hands-off 12-tester pack, but does not
  expose the exact pack prices on the public web page. It cannot be compared
  honestly on current cash cost without installing the app and opening its
  regional Play Billing screen.
- Testers Plus, Pro Testing, SwapTest, 12 Tester Hive, TheClosedTest, 12 Testers
  GT, and similar Play apps were live, but their public listings either offered
  only reciprocal/community testing or did not disclose an exact managed-service
  price and billing unit. They may be free in money, but they do not meet the
  stated low-time requirement and are not substitutes for a priced managed
  campaign.
- Generic Fiverr/Upwork listings were not duplicated in this dedicated-provider
  table. Marketplace totals can add service fees and tax at checkout, and the
  relevant comparison is the exact seller package, not an advertised search
  result. The existing shortlist's Appexsoul option remains a marketplace
  fallback rather than a dedicated service.

<!-- Expanded dedicated-provider catalog: end -->
