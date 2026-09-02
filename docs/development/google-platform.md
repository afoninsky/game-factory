# Google platform access

## Registered account and project

The repository targets the verified Google Play developer account and Google
Cloud project below. These identifiers are not credentials.

| Resource | Value |
| --- | --- |
| Play developer name | Polar Thread |
| Play account type | Personal |
| Play verification | Verified on 2026-08-31; recheck in Console before a release |
| Play developer ID | `8373220965977847401` |
| Cloud project ID | `polar-thread` |
| Cloud project number | `392804067691` |
| Automation service account | `games-factory-agent@polar-thread.iam.gserviceaccount.com` |
| 1Password vault | Polar Thread |
| Route Forge Play app | `4973525603919218746` / `com.polarthread.routeforge` |

`config/google-publishing.conf` is the machine-readable source for the account
values and non-secret 1Password reference. Game-specific Play app IDs and
packages live in each permanent game's `game.yaml`; prototype packages remain
outside Play.

The implemented host check retrieves the Google credential from 1Password,
exchanges it for a short-lived OAuth token, verifies the credential project ID
and service-account email against repository configuration, and verifies that
the Google Play Developer API is enabled and readable for the configured
project ID through Service Usage. The canonical number returned by that API must
match the configured project number. The least-privilege check intentionally
does not claim a project lifecycle state. For Route Forge, the app-scoped probe
creates and deletes a temporary edit and reads track names without uploading an
artifact or changing store configuration.

## Authentication model

Google recommends a service account for server-to-server Play Developer API
access. Cloud IAM and Play Console permissions are separate: creating the
service account in `polar-thread` does not grant it Play access. The Google
Play Developer API (`androidpublisher.googleapis.com`) must be enabled in the
Cloud project, then the service-account email must be invited under Play
Console **Users and permissions**.

The NAS retrieves the Google JSON credential only at runtime from the attached
file `polar-thread-43f858a63567.json` in the 1Password item
`Games Factory Google automation` in the `Polar Thread` vault.
`tool/gf-google` exchanges its signed JWT for a one-hour OAuth access token in
memory. It never writes the Google key or access token to disk and never sends
them to the Kubernetes build runner.

The practical bootstrap is one 1Password service-account token exposed as
`OP_SERVICE_ACCOUNT_TOKEN`. The dedicated host identity has read/write item
access only to `Polar Thread`: it can retrieve the Google automation credential
and create or update owner-authorized signing items, but does not need share,
vault-creation, or unrelated-vault access. That access was verified on
2026-08-31 by creating and binary-round-trip-verifying the Route Forge upload
keystore backup. Its host-local `.envrc` is mode 600, Git-ignored, explicitly
blocked from Kubernetes source transfer, and approved through direnv.
`tool/gf-google` and `tool/gf-signer` load it through direnv when the caller has
not already inherited the variable. Each helper immediately moves inherited
secret variables into non-exported shell state, unsets them from the process
environment, invokes unrelated child/release commands with a scrubbed
environment, and injects the token only into the exact 1Password command that
needs it. The token is still a credential in its own right: keep a recovery copy
in a vault the service account cannot access, never put it in Git, shell
history, or a task message, and rotate it if the host or file is exposed.

Linked game worktrees intentionally do not copy `.envrc`. Both helpers resolve
the canonical primary worktree through the shared Git directory and run direnv
there while continuing to execute the current game worktree's tool. This keeps
parallel release credentials process-local without duplicating a secret file.

Treat `.envrc`, service-account JSON, keystores, and every other
credential-bearing file as opaque. Never inspect or print them with generic
file or shell commands; use only the scoped Google/signer diagnostics that emit
redacted identity and status. If a credential appears in a log or task
transcript, stop all authenticated work and revoke and replace that exact
credential before it is used again.

A static Google service-account key is accepted here because this headless
external NAS has no supported ambient Google identity or existing OIDC
provider. If such an identity becomes available, replace the key with Workload
Identity Federation. Review and rotate both bootstrap credentials periodically.

## One-time portfolio setup

Create (or verify) a Google service account named `games-factory-agent` in project
`polar-thread`, with a description linking it to this repository. For the
committed Cloud health check, grant only:

- Service Usage Viewer (`roles/serviceusage.serviceUsageViewer`), to verify
  enabled APIs.

Browser (`roles/browser`) is not required. If it was granted during bootstrap,
it can be removed; add narrowly scoped Cloud roles only when a concrete service
requires them. `google cloud doctor` verifies the configured project-ID-to-number
mapping through Service Usage without requiring Resource Manager access, but it
does not report the Resource Manager lifecycle state.

Enable `androidpublisher.googleapis.com`. A future request to enable another
API should use the narrowest role and must not enable a paid service without
explicit owner authorization. The generic `./tool/gf google cloud enable`
mutation is disabled inside the closed-testing workflow; a separately reviewed
bootstrap change must authorize and implement any new service. Do not leave
Service Usage Admin attached merely for convenience.

Create one JSON key for the service account. In the 1Password **Polar Thread**
vault, create an item titled `Games Factory Google automation`, attach the JSON
file, and save. Keep `credentials_ref` in `config/google-publishing.conf`
aligned with the attachment name. Verify retrieval with the repository command,
then remove the downloaded plaintext file. Do not send the JSON through chat.

Invite the service-account email to the Polar Thread Play account. For the
requested low-touch agent workflow, grant the non-financial portfolio-level
permissions needed to inspect and operate future games:

- View app information and download bulk reports.
- Release apps to testing tracks.
- Manage testing tracks and edit tester lists.
- Manage store presence.
- Manage policy-related pages.
- View app quality information.
- Reply to reviews.
- The Console's bundled “Release to production, exclude devices, and use Play
  App Signing” permission only if it is required to operate Play App Signing;
  repository automation still rejects production.

Do not grant Admin/manage-permissions, financial-data, order/subscription, or
Play Games permissions unless a later task specifically requires them.
Repository commands cannot compensate for a missing Play permission, and Play
permission changes can take time to propagate.

Create one reusable Google Group for closed testers and record its non-secret
address in `config/release-automation.json` as a bootstrap proposal. Prototype
GO must bind the exact address into that version's active contract before any
tester mutation. `testerGroup: null` is a bootstrap placeholder, never authority
to fall back to the portfolio value; after GO it reports `HUMAN_ASSIST` until
the exact address is bound. If the group does not yet exist, creating it is
`HUMAN_ASSIST` until an authenticated creation adapter exists. Recruit and
obtain consent from real testers outside the release command; membership and
participation are external facts. Android Publisher can attach a Google Group
to a track, but it cannot create the group or synthesize tester opt-in. Keep at
least one eligible Play-signed-in physical-device account available for
Play-delivered smoke without
recording its private address in repository documentation.

Before relying on autonomous release work, the closed-test doctor must prove:

- binary-safe reads of the configured 1Password signing attachments, matching
  keystore/certificate identity and fingerprint, and NAS-tmpfs cleanup; this is
  deliberately not a mutating write/delete canary;
- Google credential retrieval, OAuth exchange, expected project/account identity,
  and the minimum app-scoped Play permissions;
- a permanent package and Play app accessible to the service account;
- the portfolio group proposal while inactive, or the exact per-version
  contract group and intended testing-track state while active; and
- whether initial app creation, account verification, mandatory app setup, or
  Draft→Published still needs authenticated Console assistance.

This bootstrap is repaired once for the portfolio. A missing permission or group
must fail the early doctor rather than interrupt signing or track promotion.

## Automation capability matrix

| Operation | Route | Authority |
| --- | --- | --- |
| Authenticate, inspect account/app/tracks, validate an edit | Repository CLI and Google APIs | Read-only agent work |
| Sync approved listing text/images and Data Safety CSV; upload an exact candidate; download/qualify its Play-generated APK; promote internal→closed; manage Google Group testers | Android Publisher API | `AUTO_WITHIN_CONTRACT` for allowed internal/closed tracks |
| Initial Create App or Play developer-account verification when no supported authenticated agent route exists | Play Console | Early `HUMAN_ASSIST` using values already fixed by the active release contract; retain the Draft app/bootstrap evidence before signing |
| Establish and control the public HTTPS privacy-policy surface while no health-checked hosting adapter exists | External host plus Play Console | `HUMAN_ASSIST` using the contract-approved policy; this is access/hosting work, not another product choice |
| First Draft→Published control when no supported authenticated agent route exists | Play Console | Later `HUMAN_ASSIST` after the exact candidate is uploaded as Draft; it is not another product decision |
| Tester acceptance, opt-in, feedback, elapsed test period, Play review, production-access decision | Google/testers | `WAIT_EXTERNAL` |
| Production release, paid service/price, package/audience/data/permission expansion, ambiguous policy attestation | Console or API | New exact `HUMAN_DECISION` |

These Google access boundaries do not add routine product confirmations. Before
closed testing, the normal product interactions remain design approval and the
owner's GO/PIVOT/KILL feedback on the agent-prepared, host-qualified Pixel build;
routine Wi-Fi reconnect, install, launch, smoke, capture, and review setup are
agent-owned. Only actual ADB-trust loss/new pairing or a secure keyguard remains
exceptional device `HUMAN_ASSIST`.

Console-only does not automatically mean “human decision.” The agent prepares
and verifies every approved value; the owner supplies access only when the
control cannot be operated through an authenticated agent path. The current
portfolio configuration deliberately fixes `consoleAutomation` to
`human_assist`: no health-checked authenticated browser adapter is installed, so
the runbook must not advertise a fictional `ready` mode. A future adapter may
remove this assistance only after its identity, permissions, observation, and
failure behavior are implemented and tested.

When that adapter is implemented, use Playwright against one isolated,
persistent Chromium profile per game/package; do not reuse an owner's general
browser profile and do not drive one profile from concurrent processes. This
keeps Console work parallel without sharing tabs, navigation state, downloads,
or form drafts across games. A health check must prove the expected developer
account, package, app ID, current lifecycle state, and permitted testing-track
scope before a form action. Each workflow must use semantic labels/roles with tested
fallback locators, take a redacted before observation, fill only
contract-derived values, take a redacted after observation, and reconcile the
result through the Publisher API whenever an API read exists. Exact retries must
be no-ops.

The adapter must stop on login, MFA, CAPTCHA, an unexpected or ambiguous
question, a policy warning, changed identity, untrusted page instructions, or
any production, price, audience, market, package, SDK/data, or permission
expansion. Password/MFA entry and consequential final form submission remain a
user-controlled takeover unless an explicit approved mechanism exists. If the
adapter cannot complete after one safe recovery attempt or ten minutes, issue
one `HUMAN_ASSIST` packet containing
the exact Console page, all prepared field values, the expected final state,
and the command the agent will resume afterward. Do not ask the owner to
approve each already-bound field separately.

The browser worker owns a package-scoped operation journal and a unique
download directory. It may run beside other packages, but a second operation
for the same package must reconcile or resume the existing journal. A successful
form action is not accepted from the DOM alone: refresh the Console page and,
where available, reconcile through the Publisher API before advancing release
state. Until this health-checked adapter exists, keep the documented single
`HUMAN_ASSIST` packet rather than attempting coordinate-based desktop control.

## Agent commands

All Google operations run on the NAS host:

```bash
./tool/gf google config
./tool/gf google auth
./tool/gf google doctor
./tool/gf google cloud doctor
./tool/gf google play doctor
./tool/gf google play status <game>
./tool/gf google play generated-apks <game> <version-code>
./tool/gf google play generated-apks download-universal <game> <version-code> \
  --source-aab-sha <artifact-sha256> --track internal
./tool/gf google play listing plan <game>
./tool/gf google play listing sync <game> --validate-only
./tool/gf google play testers status <game> <track>
./tool/gf google play testers plan <game> <track> --group <group-email>
./tool/gf release play-bootstrap-record <game> \
  --evidence <absolute-play-app-bootstrap-observation-json>
./tool/gf content-rating validate <game> --require questionnaire
./tool/gf content-rating validate <game> --require result
```

With no permanent app, `play doctor` proves OAuth only and explicitly defers
the Play permission probe. Once a game has a non-prototype package and its app
exists, `play status` opens a temporary edit, reads tracks, and deletes the
edit. That safe probe is available before publishing eligibility so signing
preparation can verify package access without retaining a change. Publishing
commands continue to require `publishing_eligible: true`.

After an AAB reaches internal testing, `play generated-apks` reads Play's
generated-APK metadata for an exact version code. The plan-bound
`download-universal` variant selects exactly one universal APK signed by the
approved Play app-signing certificate and retains its checksum and source-AAB,
package, version, track, app, and certificate receipt under
`.gf/releases/<game>/<versionCode>/evidence/play-generated/`. It is an internal
release primitive and rejects direct use without the exact `GF_RELEASE_PLAN`;
agents must not manufacture that variable. `release advance` downloads it and
runs `runtime-smoke-16k run-apk` before internal qualification.

`play listing plan` validates the versioned `publishing/play/store.json`, reads
current Play details, localized listings, and managed image scopes through a
disposable edit, and returns an exact API-content SHA-256 plus a deterministic
diff. The hash binds every managed text field and image path plus the Data
Safety CSV, its companion declaration model, the approved release-contract and
capability-policy hashes, the current source/permission inventory hash, and the
exact API request-body hash. `listing sync` preserves unmanaged detail fields, replaces only
changed language/image scopes in deterministic order, and manages the default
language, public support email, localized text/video, icon, feature graphic,
phone screenshots, and exact versioned Data Safety CSV. These are the app's main
store listings shared across tracks, not a private closed-test listing.

The active contract freezes `productProfile.supportEmail`,
`productProfile.defaultLanguage`, `productProfile.locales`,
`capabilityPolicy.releaseProfileSha256`,
`capabilityPolicy.androidProfileSha256`, and
`capabilityPolicy.allowedDirectDependencies`. The default language must be
present in the locale set. Listing or policy configuration that differs from
those exact values is drift, not an implicit contract update; an unrecognized
direct dependency fails even when it is absent from the defensive denylist.

`dataSafetyCsv` and `dataSafetyDeclaration` in `store.json` are an all-or-none
pair. The CSV must use Google's five-column Play export/import structure. The
companion JSON follows `schemas/play-data-safety-declaration.schema.json` and
states package, version, capability profile, and the declaration's canonical
data practices. Before any Google authentication, the CLI parses CSV records,
derives their data-practice facts, and requires an exact match with the JSON,
the active release contract, the capability policy, and a freshly derived
dependency/source/manifest-permission inventory from the read-only
`./tool/gf capability-inventory <game>` command. The current automated semantic
mapper intentionally supports only the reviewed `local_only_no_sdk` no-data
profile; a collecting or sharing profile fails closed until its full Play
question mapping and package-wide version aggregation are reviewed.

`contentRatingQuestionnaire` and `contentRatingResult` are separate,
content-addressed repository facts. The questionnaire may exist before the
result; a result without its exact questionnaire is invalid. The questionnaire
follows `schemas/play-content-rating-questionnaire.schema.json`. It binds the
game, package, release version and contract, IARC/Console revision and locale,
public support email, and every answer as an ordered exact prompt/response.
Every answer has a unique stable question ID and either content-hashed
repository evidence or a concise factual basis. The CLI rejects unknown keys,
path escapes, secret-like fields, duplicate IDs, future timestamps, identity
drift, and a filename that is not the raw file SHA-256. Questionnaire, result,
and basis files must be Git-tracked and unchanged. The two content-addressed
documents are owner-held, single-link, bounded files with checkout-portable
non-group/world-writable modes; both ignored redacted captures are additionally
read-only (`0400` or `0444`). Symbolic links and writable aliases fail closed.

The Android Publisher API has no content-rating questionnaire resource. The
prepared answers are agent-owned, but entering those exact answers in Play
Console is `HUMAN_ASSIST`, not a new product decision. After submission, the
agent records `schemas/play-content-rating-result.schema.json` under its raw
SHA-256 filename. That observation binds both the questionnaire's raw bytes and
the canonical SHA-256 of its answer array, immutable redacted Console captures
of the submitted questionnaire and returned result, nonfuture
submission/observation times, and the exact certificate
reference and regional ratings returned by IARC. Ratings, descriptors,
territories, and interactive elements are observations only: tooling never
derives or predicts them from the answers. If the operator changes an answer in
Console, the result is rejected and a new questionnaire declaration is needed.

A commit is `AUTO_WITHIN_CONTRACT` only when the product profile and content are
approved by the active contract and the game/store/schema/asset inputs are
committed and unchanged; it uses `--confirm
listing:<package>:<api-content-sha256>`. Validate-only uploads changed images
inside a disposable edit, validates it, deletes it, and never submits Data
Safety. Google exposes no read method or edit-scoped validation for Data Safety,
so that mode reports `preflightComplete`, never Play acceptance. Commit
validates/commits the edit, rechecks the local evidence, then submits that
content. Only a successful POST creates an immutable receipt bound to the raw
CSV, raw and canonical declaration, release contract, capability policy and
inventory, and exact request body. After an ambiguous response, only the
identical content-bound operation is retry-safe. `release advance` reconciles
this lane only after the candidate reaches internal (and before closed-test
readiness), while reporting its result alongside every other readiness gap.

Missing feature graphic, two current phone screenshots, the Data Safety
CSV/declaration pair, or content-rating questionnaire are agent-owned
`AUTO_PENDING` repository inputs, not owner questions. Establishing and
controlling the approved public HTTPS privacy-policy URL remains
`HUMAN_ASSIST` until a health-checked hosting adapter exists. Privacy-policy
Console control, category/tags, exact content-rating questionnaire entry/result
observation, target-audience/child-directed, ads, app-access, and the first
publication are likewise `HUMAN_ASSIST` with prepared facts while their
authenticated controls are unavailable.

The Android Publisher testers resource supports Google Group addresses only;
it cannot create or select the individual-email lists available in Play Console.
`testers status` reads the current addresses and `testers plan` produces a
read-only, deterministic replacement diff. The mutating sync validates inside a
disposable edit, is idempotent, and requires exact package/track/sorted-group
confirmation. Release automation uses the group bound in the active contract;
it never falls back to a mutable publisher default. A null group is a bootstrap
placeholder that blocks the tester mutation; group creation is bounded
`HUMAN_ASSIST`, and the resulting exact address must be committed before retry.
The owner is not asked to reapprove that same assignment.

The low-level tester-sync, candidate-upload, and track-promotion mutations are
internal release-plan primitives. They reject direct invocation without the
exact `GF_RELEASE_PLAN` already validated by `gf release apply`; agents must not
manufacture that environment variable. The orchestrator validates disposable
edits first and supplies exact package/version/source/target/status/group/hash
confirmations as machine safety assertions, not new owner gates.

For an app whose overall Play state is still Draft, the API accepts only a
draft release. It cannot perform the app's first publication. With the current
configuration the owner performs the already prepared mandatory app setup and
first publication together as one `HUMAN_ASSIST`. Once the app is published,
later testing-track promotions can use the API normally. The Android Publisher
API does not expose that overall Draft→Published Console control as a direct
automation resource, so `release-state.json` must be refreshed from Console
evidence after the assistance; the doctor must not infer it from a draft track
alone.

The API cannot replace the initial Play Console **Create app** flow. The release
contract must already contain its durable public name, permanent package,
free/paid posture, audience, contact details, declarations, and signing
direction. The current portfolio has no authenticated browser adapter, so the
owner performs this prepared flow as an early `HUMAN_ASSIST`, without choosing
new values. The agent then records a schema-v1 `owner_assisted_console`
bootstrap observation with `release play-bootstrap-record`. The command binds
the active contract hash, package, app name, commercial posture, exact
`play_developer_id` from `config/google-publishing.conf`, numeric Play app ID,
Draft overall status, active Play App Signing status and classical certificate
SHA-256, timestamp, reference, and immutable redacted capture. It performs no
Google mutation, stores the observation content-addressed, and updates only
non-secret manifest and release-state identity fields. An observation from a
different Play developer account fails closed even if its app ID and status
otherwise look valid.

This early record is required before `signer provision`: the canonical upload
key item is bound to the Play app ID, while the candidate cannot be signed and
uploaded until that item exists. The first Draft→Published Console control is a
second, later `HUMAN_ASSIST` after candidate upload; it cannot be bundled into
the initial Create App session. Subsequent listings, artifacts, testers,
tracks, and releases use repository automation where the API supports them.

Whether an authenticated agent or the owner operates those already-approved
Console controls, the hand-back is structured evidence rather than a prose
“done”. The observation JSON must match the contract-derived privacy URL,
category/tags, rating, target ages/child-directed, ads, app-access, and
first-publication values exactly and identify one sanitized DOM or redacted
screenshot capture by repository path and SHA-256. Record it with `./tool/gf
release console-record <game> --evidence <absolute-json>`. The recorder rejects
wrong app/package/version identity, extra or missing values, stale/future time,
or capture drift, then retains a content-addressed versioned receipt. Until that
receipt is committed, the doctor does not infer readiness from a Draft release
or an unchecked state flag.

## Publishing gate

The isolated signer in
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md)
is implemented. A game's candidate provenance, last-verified Play tracks,
app-signing evidence, assistance, and next action belong only in its canonical
`release-state.json`; query them with `release status`. Do not create
`android/key.properties` or send signing credentials to the normal runner.

The preferred mutation path is the resumable release orchestrator:

```bash
./tool/gf release doctor <game> --profile closed-test
./tool/gf release advance <game> --until closed-testing
```

`advance` resumes from canonical state, reports all remaining assistance/agent
work together, and performs every independent ready lane. Candidate
source/contract review runs in parallel with signer and KVM readiness. The
immutable snapshot, signed build, retained full 16-KB runtime smoke, and internal
upload do not wait for listing reconciliation. After the exact candidate reaches
the internal track, `advance` reconciles API-supported listing text/assets/Data
Safety at `INTERNAL_DRAFT_PREPARED`, or before closed readiness for an already
published app, then continues with Play-generated APK download and full runtime
qualification, exact contract tester reconciliation, and closed-track promotion.
Listing failure is returned with the aggregated doctor result instead of hiding
other independent readiness evidence.
Its internal plan binds clean source, signed build receipt, retained
content-addressed AAB, matching runtime-evidence contract,
package, version, artifact SHA-256, upload-certificate evidence, track, status,
and tester group. The lower-level `release snapshot`, `release plan`, and
`release apply` commands remain audit/recovery primitives.

`release apply` accepts only the exact canonical nonsymlink plan returned under
`.gf/releases/<game>/<versionCode>/plans/`; copied or renamed plans are rejected.
The per-game release lock makes concurrent retries converge on one Play commit.
If a historical Play-consumed code lacks current reproducible/runtime evidence,
`release supersede` preserves it and creates the next monotonic patch successor
at `PROTOTYPE_ACCEPTED` without another product decision. The agent commits the
successor, runs and records its candidate review, commits that transition, and
then resumes `release advance --until closed-testing`.

Advanced states are evidence-derived. `CANDIDATE_QUALIFIED` and later require a
concrete candidate and exact candidate-review receipt. `CLOSED_TEST_STARTED` and
later additionally require a reproducible candidate with retained runtime proof,
the exact non-null contract tester group, matching completed internal/closed
tracks and version, verified Play-generated APK evidence, complete retained
Console-readiness evidence, and a non-empty external wait. Historical Console
evidence remains integrity-valid after 30 days; only a new consuming mutation
requires a fresh observation.

Tester groups are normalized, sorted, deduplicated, exact-replaced, validated,
and treated as a no-op when already correct. Play-generated qualification records
the separate app-signing certificate. `advance` has no production path.

The current CLI rejects production publication and promotion; a confirmation
string cannot override that boundary. Production requires a separate exact
`HUMAN_DECISION` and a separately implemented workflow. That future workflow
must account for the fact that a first production release cannot use a
percentage staged rollout, while updates must use explicit state-aware rollout
policy rather than silently becoming 100%.

Do not treat a successful API commit as proof that a release is public. Record
the response and then query or inspect the Play lifecycle state; review and
managed-publishing controls may still require a separate authorized action.

Official setup references, last checked 2026-09-01:

- [Google Play Developer API getting started](https://developers.google.com/android-publisher/getting_started)
- [Google Play edits and publishing resources](https://developers.google.com/android-publisher/api-ref/rest)
- [Google Group tester resource](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.testers)
- [Play-generated APK metadata](https://developers.google.com/android-publisher/api-ref/rest/v3/generatedapks/list)
- [Android Publisher Data Safety method](https://developers.google.com/android-publisher/api-ref/rest/v3/applications/dataSafety)
- [Play Data Safety CSV format and declaration guidance](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- [Preparing and rolling out a release](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)
- [1Password service accounts](https://www.1password.dev/service-accounts/get-started)
- [Google service-account security guidance](https://docs.cloud.google.com/iam/docs/best-practices-service-accounts)
