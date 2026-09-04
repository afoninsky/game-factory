# Closed-test tester engagement analytics options

Status: research note, 2026-09-02. Sources are first-party product documentation,
official specifications, or official source repositories.

## Decision summary

Google Play's closed-testing group answers **who is allowed to install**, not who
generated an event. Play Console and its APIs do not expose per-tester play time,
gameplay choices, or a join from Google Group email to app activity. Per-tester
analysis therefore requires instrumentation in the app and a separate identity
link created by the developer.

For a small, adult, consented closed-test cohort, the ranked options are:

1. **Firebase Analytics + BigQuery export** — recommended for the first bounded
   experiment because it is the lowest-effort way to collect Flutter app events,
   foreground engagement, sessions, and raw user-level rows for analysis.
2. **PostHog product analytics** — best when built-in person views, funnels,
   paths, and cohorts or deployment control are worth another analytics stack.
3. **OpenTelemetry + the existing Victoria stack** — technically viable and
   strongest for operational diagnostics, but it is telemetry plumbing rather
   than a product-analytics system. It requires the most custom collection,
   identity, query, dashboard, and reliability work.

This ranking is conditional. Route Forge's approved production contract is
currently offline and account-free, with no analytics, network SDK, advertising,
billing, or app-originated transmission. It explicitly says any analytics event,
SDK, account, or network endpoint invalidates the contract and reopens S3/S4,
Families, privacy, Data Safety, and failure-path review
([local data contract](../../games/route-puzzle/docs/privacy/data-contract.md)).
Its declared audience includes children from age 6. Therefore **none of the
three options is currently authorized for Route Forge**. The immediate choice is
either:

- keep the approved no-data release and use structured tester interviews,
  diaries, and aggregate Play technical reports; or
- make a new owner decision for a narrowly scoped, adult-only, opt-in closed-test
  measurement build, then redo the affected contract and Play disclosures before
  collecting anything.

Do not install all three SDKs. Choose one product-event path. If OpenTelemetry is
already needed for crashes/performance, keep that path operational and aggregated
rather than duplicating identifiable gameplay events.

## What Google Play does and does not provide

Closed testing accepts individual email lists or Google Groups, and testers use a
Google Account to opt in, but that mechanism controls eligibility and private
feedback ([Play testing setup](https://support.google.com/googleplay/android-developer/answer/9845334)).
The Android Publisher API's tester resource exposes only the configured Google
Group addresses; it does not expose members, installs, opt-ins, or activity
([`edits.testers`](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.testers)).

Play Console statistics are aggregate time series sliced by dimensions such as
country, app version, and device; Google describes much developer-facing data as
aggregated or anonymized
([statistics](https://support.google.com/googleplay/android-developer/answer/139628),
[developer data access](https://support.google.com/googleplay/android-developer/answer/9959470)).
The Play Developer Reporting API covers vitals such as crashes and ANRs, not
identified gameplay engagement
([API reference](https://developers.google.com/play/developer/reporting/reference/rest)).

Consequences:

- A tester's Google Group email is not automatically available to the installed
  game.
- A Play opt-in is not app authentication.
- Play Console is useful for cohort-level acquisition/quality and private
  feedback, but is **not a candidate** for the requested per-email statistics.
- Instrumentation is not retroactive; it must be present and permitted before
  the sessions to be measured.

## Safe identity design

The result can be displayed next to an email without putting the email into the
analytics system:

1. Issue each invited adult tester a random, single-use activation code.
2. On first run, exchange the code for a random `tester_id` and a short-lived
   upload credential. Gameplay must still work if the tester declines.
3. Keep `email -> invitation -> tester_id -> consent/version/timestamp` in a
   restricted administrative mapping store with its own retention and deletion
   rules.
4. Send only the opaque `tester_id`, install ID, event ID, and session ID with
   events. Join to email only in an access-controlled report.

Do **not** transmit clear-text email, hashed email, Google Group address, or
another reversible contact identifier as a Firebase User-ID, PostHog property,
OpenTelemetry attribute, log field, or trace baggage. Google Analytics prohibits
sending data that identifies a person, including email, and says User-ID must not
contain information a third party could use to determine identity
([PII policy](https://support.google.com/analytics/answer/6366371),
[User-ID policy](https://support.google.com/analytics/answer/9213390)). A hash of
an email has a small, enumerable input space and is unnecessary when a random ID
works.

Google Sign-In or Firebase Authentication could establish identity if an account
is already a product requirement, but adding sign-in only for analytics expands
the account, privacy, support, and child-audience surface. Play Games Services'
player ID is a game-scoped platform identity, separate from an in-game account;
it does not provide the Google Group email join
([PGS authentication](https://developer.android.com/games/pgs/platform-authentication)).
For this bounded study, an invitation code is the smaller design.

## Option 1 — Firebase Analytics with BigQuery export

### Fit

Firebase has an official Flutter plugin and supports custom events and User-ID
([Firebase for Flutter](https://firebase.google.com/docs/flutter),
[set User-ID](https://firebase.google.com/docs/analytics/userid)). After the app
sets an opaque `tester_id`, subsequent events carry that value; earlier events
are not backfilled. Firebase also assigns a `user_pseudo_id`, so consent must
precede collection rather than trying to repair identity later.

Useful automatic measurements include `session_start`, `user_engagement`, screen
views, purchases, and `ad_reward` when Google Mobile Ads grants a reward
([automatic events](https://support.google.com/analytics/answer/9234069)). In a
single-Activity Flutter/Flame game, gameplay screens and runs still need explicit
events; Firebase documents manual screen reporting for views it cannot infer
([screen views](https://firebase.google.com/docs/analytics/screenviews)).

`engagement_time_msec` measures time the app screen is in the foreground/focus,
not time making decisions in the game. It may be absent for zero-engagement
events, is sent at lifecycle/event boundaries, and Android background activity
can overstate it
([engagement calculation](https://support.google.com/analytics/answer/11109416)).
Use gameplay checkpoints for active time rather than interpreting wall-clock
session length as play.

BigQuery export is the part that makes per-tester work practical. Raw event rows
include `user_id` and `user_pseudo_id`; daily tables may be updated for late
events for up to three days, while streaming is best-effort and has additional
cost
([export schema](https://support.google.com/analytics/answer/7029846),
[BigQuery export](https://support.google.com/analytics/answer/9358801)). Query
BigQuery for individual study reports; do not create a high-cardinality custom
dimension for tester ID, which Google advises against
([custom-dimension guidance](https://support.google.com/analytics/answer/12675187)).

Firebase DebugView is an implementation-validation tool, not a production tester
dashboard. It shows development events quickly and is intended to be filtered
out of normal reports
([DebugView](https://firebase.google.com/docs/analytics/debugview)).

### Pros

- Lowest implementation and operating burden of the three for Flutter.
- Automatic lifecycle/session/foreground engagement plus a small custom gameplay
  event set.
- Raw BigQuery export supports exact `tester_id` joins, custom reward analysis,
  and reproducible SQL outside the limited aggregate UI.
- Existing events for `ad_reward` and valid in-app purchases can reduce custom
  wiring if those capabilities are later separately approved.
- Collection can be disabled in the manifest by default and enabled at runtime
  after consent; Advertising ID collection can also be disabled
  ([collection controls](https://firebase.google.com/docs/analytics/android/configure-data-collection)).

### Cons

- Still cannot learn or validate the Play tester email; the separate mapping is
  mandatory.
- Sends data to Google and makes Google/Firebase an analytics processor; it is a
  direct reversal of the current local-only contract.
- BigQuery queries, access controls, retention, and deletion workflows are still
  developer responsibilities; streaming may cost money and is not an audit log.
- Foreground engagement is not exact active gameplay, and daily export is
  eventually consistent.
- High-cardinality per-person analysis is awkward in the standard Analytics UI.
- Automatic collection can exceed a strict minimum-data experiment unless it is
  disabled first and configured deliberately.

### Best use

A time-boxed adult closed-test study where low setup/operations effort matters
more than self-hosting. Use consent-first collection, opaque User-ID, a strict
custom event allowlist, disabled advertising identifiers/personalization, a short
retention period, and BigQuery for the final per-tester report.

## Option 2 — PostHog product analytics

### Fit

PostHog's official Flutter SDK provides event capture, identify/person profiles,
screen capture, funnels/experiments-related features, session replay, surveys,
and lifecycle events. Screen tracking requires a Flutter navigator observer
([Flutter SDK](https://posthog.com/docs/libraries/flutter)). Its product-oriented
UI makes tester timelines, funnels, cohorts, paths, and reward-flow comparisons
more direct than a general observability system.

Use the random `tester_id` as the PostHog distinct ID and avoid email person
properties. Turn off session replay and broad autocapture for this study. The SDK
has opt-out controls and a bounded durable queue, but delivery remains
best-effort: queued events can be dropped when the limit is reached. Also note
that Dart `beforeSend` filtering applies to custom/screen/exception events, not
native lifecycle or session-replay events, so collection must be designed at the
source rather than relying on a final redaction hook
([Flutter SDK configuration and offline behavior](https://posthog.com/docs/libraries/flutter)).

PostHog can be self-hosted, but its own current guidance warns that self-hosted
deployments have no support or guarantees and may lose data; some paid features
are Cloud-only, and the documented deployment requires materially more resources
than a small event collector. PostHog recommends Cloud for most teams
([self-hosting](https://posthog.com/docs/self-host)). EU Cloud may reduce
operations but adds another external processor.

### Pros

- Best ready-made product-analysis experience: event/person timelines, funnels,
  cohorts, paths, and experiments without building all dashboards in Grafana.
- Official Flutter SDK with local queueing and opt-out support.
- Can run in PostHog Cloud, including an EU deployment, or under developer
  control when the self-hosting cost is acceptable.
- A strict custom schema can answer gameplay and reward questions with less SQL
  than Firebase/BigQuery.

### Cons

- Adds a separate data platform rather than reusing Victoria; self-hosting is a
  significant operational commitment and explicitly unsupported by PostHog.
- Cloud introduces a new processor; self-hosting introduces upgrades, storage,
  backups, security, and data-loss risk.
- No Play-email linkage; identity and consent still require the separate mapping
  and activation flow.
- Lifecycle events do not by themselves prove active gameplay. Heartbeats,
  bounded intervals, and game-state events remain necessary.
- Session replay, broad autocapture, IP/device properties, or email person fields
  would be disproportionate for this question and especially risky for a mixed
  child/adult title.

### Best use

Choose PostHog when product managers need interactive funnels/cohorts frequently,
data-location/deployment choice is a first-order requirement, and the team accepts
either Cloud processing or the ongoing self-hosting burden. It is more capability
than this single closed-test study needs, so configure it as an explicit allowlist
collector, not its broad default experience-capture product.

## Option 3 — OpenTelemetry to VictoriaLogs/Metrics/Traces

### Fit

OpenTelemetry is an instrumentation and transport framework, not an observability
backend or product-analytics application
([OTel overview](https://opentelemetry.io/docs/what-is-opentelemetry/)). The
official Android distribution can instrument sessions, Activity/Fragment
lifecycle, crashes, ANRs, network calls, and slow frames, and offers batching,
sampling, redaction, and an offline disk buffer
([OTel Android](https://opentelemetry.io/docs/platforms/client-apps/android/)).
Those Android signals do not understand Flame runs, decisions, retries, or
rewards; custom Dart instrumentation and likely a Flutter/platform adapter are
still required.

Maturity is a material concern. Dart does not appear among OTel's documented
official language implementations
([language APIs/SDKs](https://opentelemetry.io/docs/languages/)), and current OTel
Android releases still contain multiple `-alpha` artifacts and breaking-change
notes
([official releases](https://github.com/open-telemetry/opentelemetry-android/releases)).
OTel's general session semantic conventions are themselves marked Development
([session conventions](https://opentelemetry.io/docs/specs/semconv/general/session/)).

The Victoria products accept OTLP: VictoriaMetrics for metrics, VictoriaLogs for
logs/events, and VictoriaTraces for traces
([Victoria OTel overview](https://docs.victoriametrics.com/opentelemetry/),
[metrics](https://docs.victoriametrics.com/victoriametrics/integrations/opentelemetry/),
[logs](https://docs.victoriametrics.com/victorialogs/data-ingestion/opentelemetry/),
[traces](https://docs.victoriametrics.com/victoriatraces/data-ingestion/opentelemetry/)).
Compatibility therefore is not the blocker; analytics semantics and safe
operation are.

Use this data shape if this option is selected:

- **VictoriaLogs:** authoritative, unsampled gameplay/reward events carrying
  opaque `tester_id`, session ID, and event ID. Restrict which resource
  attributes become stream fields.
- **VictoriaMetrics:** aggregate counters/histograms only, with bounded labels
  such as build, difficulty, outcome, and event type. Never put `tester_id`,
  session ID, install ID, or event ID in metric labels. Victoria explicitly uses
  `user_id` as an example of high-cardinality labels that increase resource use
  and degrade ingestion/query performance
  ([cardinality FAQ](https://docs.victoriametrics.com/victoriametrics/faq/),
  [metrics key concepts](https://docs.victoriametrics.com/victoriametrics/keyconcepts/)).
- **VictoriaTraces:** sampled diagnostics and correlation, not the authoritative
  per-tester event ledger. Sampling traces would bias small-cohort engagement
  totals.

Do not embed a permanent Victoria or Collector credential in the APK or expose
Victoria directly to arbitrary clients. Android warns that static API keys can
be extracted and replayed
([insecure API usage](https://developer.android.com/privacy-and-security/risks/insecure-api-usage)).
Use a public ingestion API/gateway to validate a short-lived tester credential,
rate-limit, enforce the schema, strip attributes, and forward to an OTel
Collector. A Collector gateway centralizes credentials, filtering, batching, and
sampling policy
([Collector gateway deployment](https://opentelemetry.io/docs/collector/deploy/gateway/),
[OTel security](https://opentelemetry.io/docs/security/)).

### Pros

- Keeps event data in infrastructure already operated by the team and avoids a
  product-analytics vendor.
- Open protocol and vendor-neutral application event schema.
- Can correlate a tester-visible problem with crashes, ANRs, network behavior,
  and traces when those diagnostics are approved.
- Full control over collection, storage, access, retention, and deletion.

### Cons

- Highest engineering cost: Flutter instrumentation, local durable outbox,
  identity service, public authenticated ingress, Collector policy, data model,
  queries, dashboards, cohorts, and funnels must all be built or maintained.
- OTel's Flutter/Dart path is not a mature official equivalent to its Android
  distribution; several Android components remain alpha.
- Victoria is an observability database suite, not a tester/person analytics UI.
- High-cardinality IDs are dangerous in metrics, while sampled traces are
  unsuitable for exact small-cohort totals.
- Mobile lifecycle ends and uploads are lossy: Android can kill the process, a
  device can remain offline, and exporters eventually drop bounded queues.
- A safe internet-facing ingest service is required; shipping backend secrets in
  the app is not safe.

### Best use

Choose this only when self-control of the telemetry plane is a hard requirement,
the team expects ongoing operational telemetry beyond this study, and it accepts
building product-analysis behavior on top. A small custom HTTPS event endpoint
that writes an event store may actually be simpler than introducing OTel traces
for gameplay; use OTel where its interoperability and diagnostics provide real
value.

## Minimum measurement contract

Whichever product-event option is selected, define the question before the SDK.
For this game, a minimal allowlist is:

- `session_started`, `active_checkpoint`, and lifecycle background/foreground;
- `tutorial_completed`;
- `run_started` and `run_ended` with difficulty, bounded duration, result, move
  count, undo/restart count, and generated-puzzle schema/version;
- `reward_offer_shown`, `reward_offer_accepted`, `reward_granted`, and
  `reward_consumed` only if a rewarded mechanic is separately approved; and
- a stable event ID for server-side deduplication.

Define **active time** as foreground time while the player is not idle. Emit a
checkpoint every 30–60 seconds and on background, cap each interval, and accept
that a force-stop may lose the tail. Do not calculate play time as the gap
between open and close. Do not collect raw touches, raw board snapshots, free
text, contacts, advertising IDs, session replay, location, or cross-app data.

Useful per-tester outputs are active minutes, sessions and active days, tutorial
completion, runs by difficulty, completion/retry/restart rates, time-to-complete,
reward acceptance, and behavior before versus after a granted reward. A small
closed cohort supports directional findings and individual follow-up, not strong
population inference or causal reward claims.

## If “spend” means money rather than time

Play's financial reports expose aggregate metrics such as average revenue per
paying user, not buyer email
([Play financial metrics](https://support.google.com/googleplay/android-developer/answer/6056620)).
The Publisher Orders API works from an order ID and returns order/product/payment
details, but it does not provide the purchaser's Google Account email
([Orders API](https://developers.google.com/android-publisher/api-ref/rest/v3/orders)).

For attributable purchases, pass the random internal tester/account ID as
Billing's `obfuscatedAccountId`; Google explicitly says not to use clear-text PII
there. Verify purchase tokens on a secure backend and join the opaque ID to the
restricted tester mapping
([BillingFlowParams](https://developer.android.com/reference/com/android/billingclient/api/BillingFlowParams.Builder),
[billing security](https://developer.android.com/google/play/billing/security)).
Closed/open-track testers make real purchases unless they are also configured as
license testers; license testers use test instruments
([billing test behavior](https://developer.android.com/google/play/billing/test)).
Firebase automatic `in_app_purchase` also excludes invalid or test activity, so
it must not be treated as the authoritative test-purchase ledger.

## Policy, privacy, and release gates

This is a technical recommendation, not legal advice. Before collection:

- Obtain the new owner decision required by the local S3/S4 contract. Update the
  privacy policy, capability inventory, release review, network/SDK permissions,
  retention/deletion process, and failure/offline behavior.
- Update Google Play Data Safety for every SDK and event category. The Data
  Safety form applies to apps on closed, open, or production tracks; only apps
  exclusively on internal testing are exempt
  ([Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469)).
- Provide an in-app and Play privacy policy and, where collection would not be
  reasonably expected, a prominent disclosure and consent before transmission
  ([Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311)).
- Document purpose, lawful basis, recipients, retention, access, and deletion.
  GDPR principles include transparency, purpose limitation, and data
  minimization, and require a lawful basis and notice
  ([GDPR, Articles 5, 6, and 13](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32016R0679)).
  Explicit opt-in is the safest operational posture for a named tester study;
  obtain jurisdiction-specific advice if needed.
- Because Route Forge is declared for a mixed 6+ audience, collection must not
  start at launch for children or users of unknown age. Google requires mixed-
  audience apps to prevent child/unknown-age transmission of restricted
  identifiers and to put APIs/SDKs not approved for child-directed use behind a
  neutral age screen or otherwise prevent child data collection
  ([Families requirements](https://support.google.com/googleplay/android-developer/answer/9893335),
  [Families data practices](https://support.google.com/googleplay/android-developer/answer/11043825)).
  Restrict this closed study to verified adults, do not require tracking to play,
  and do not silently carry identified analytics into the child-accessible
  production build.

## Recommendation

Keep Route Forge's current production candidate unchanged unless the owner
explicitly chooses to reopen its no-data contract. If individual evidence is
important enough to justify that change, run one short, adult-only closed-test
experiment with **Firebase Analytics + BigQuery**:

1. Disable Analytics collection by default and enable it only after an adult
   tester enters a single-use code and gives informed consent.
2. Set only a random opaque `tester_id`; store the email mapping separately and
   never send email or hashed email to Firebase.
3. Disable advertising identifiers and personalization, collect only the
   allowlisted gameplay/checkpoint events, and avoid DebugView as a reporting
   system.
4. Query the daily BigQuery export after its late-event window, produce the
   email-labelled report inside the restricted analysis boundary, then delete or
   de-identify raw study data on the declared schedule.
5. Remove or keep collection disabled before any child-accessible production
   rollout unless a separate, fully reviewed production analytics decision is
   made.

Use PostHog instead if product funnels/cohorts and deployment control justify the
extra platform. Use OTel/Victoria for aggregate operational telemetry and sampled
diagnostics, or as the sole event pipeline only when keeping data in the existing
stack is non-negotiable and the team accepts the substantially higher build and
analysis cost.
