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

`config/google-publishing.conf` is the machine-readable source for these
values and for the non-secret 1Password reference. There are currently no Play
apps. Keep the prototype package out of Play.

Current readiness: the host retrieves the Google credential from 1Password,
exchanges it for a short-lived OAuth token, verifies the credential project ID
and service-account email against repository configuration, and verifies that
the Google Play Developer API is enabled and readable for the configured
project ID through Service Usage. The canonical number returned by that API must
match the configured project number. The least-privilege check intentionally
does not claim a project lifecycle state. With no permanent Play app, the
app-scoped Play permission probe remains deferred.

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
`OP_SERVICE_ACCOUNT_TOKEN`. The dedicated host identity currently has read and
write item access only to `Polar Thread`; it must not receive share,
vault-creation, or unrelated-vault access. Its host-local `.envrc` is mode 600,
Git-ignored, explicitly blocked from Kubernetes source transfer, and approved
through direnv. `tool/gf-google` loads it through direnv when the caller has not
already inherited the variable. The token is still a credential in its own
right: keep a recovery copy in a vault the service account cannot access, never
put it in Git, shell history, or a task message, and rotate it if the host or
file is exposed.

A static Google service-account key is accepted here because this headless
external NAS has no supported ambient Google identity or existing OIDC
provider. If such an identity becomes available, replace the key with Workload
Identity Federation. Review and rotate both bootstrap credentials periodically.

## One-time owner setup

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
explicit owner authorization. `./tool/gf google cloud enable` exists for an
authorized setup window, but requires Service Usage Admin and an exact
confirmation string; do not leave that role attached merely for convenience.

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
- Release to production, exclude devices, and use Play App Signing.

Do not grant Admin/manage-permissions, financial-data, order/subscription, or
Play Games permissions unless a later task specifically requires them.
Repository commands cannot compensate for a missing Play permission, and Play
permission changes can take time to propagate.

## Agent commands

All Google operations run on the NAS host:

```bash
./tool/gf google config
./tool/gf google auth
./tool/gf google doctor
./tool/gf google cloud doctor
./tool/gf google play doctor
./tool/gf google play status <game>
```

With no permanent app, `play doctor` proves OAuth only and explicitly defers
the Play permission probe. Once a game is publishing-eligible and its app
exists, `play status` opens a temporary edit, reads tracks, and deletes the
edit. That verifies package access without retaining a change.

The API cannot safely replace the initial Play Console **Create app** flow,
which includes durable product choices, declarations, and Play App Signing
terms. At production commitment, the agent prepares the approved public name,
permanent package, contact details, and choices; the owner performs or directly
authorizes that one Console flow. Subsequent listings, artifacts, testers,
tracks, and releases can use repository automation where the API supports them.

## Publishing gate

The publishing interface is scaffolded but cannot currently reach Google Play:
its release preflight stops before token acquisition or API mutation while the
isolated signer in
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md)
remains intentionally unimplemented. Do not create `android/key.properties` or
send signing credentials to the normal runner to bypass that boundary.

Always validate the exact AAB and edit before committing:

```bash
./tool/gf google play publish <game> internal completed --validate-only
```

Validation uploads the AAB into a temporary Play edit, validates the intended
track assignment, and deletes the edit. A persistent commit additionally needs
an explicit mode and exact identity confirmation:

```bash
./tool/gf google play publish <game> internal completed \
  --commit \
  --confirm publish:<package>:<version-code>:internal:completed
```

For a staged production release, the exact fraction is the final confirmation
component, for example `...:production:inProgress:0.05`.

An agent may pass that confirmation only when the owner has explicitly
authorized that game, artifact/version, track, and rollout intent. The command
also enforces `publishing_eligible`, rejects prototype packages, runs the
release preflight, re-inspects signing and bundle identity, and rejects an
immediate 100% production upload. Initial production changes must be staged
with `inProgress` and an explicit fraction.

Do not treat a successful API commit as proof that a release is public. Record
the response and then query or inspect the Play lifecycle state; review and
managed-publishing controls may still require a separate authorized action.

Official setup references, last checked 2026-08-31:

- [Google Play Developer API getting started](https://developers.google.com/android-publisher/getting_started)
- [Google Play edits and publishing resources](https://developers.google.com/android-publisher/api-ref/rest)
- [1Password service accounts](https://www.1password.dev/service-accounts/get-started)
- [Google service-account security guidance](https://docs.cloud.google.com/iam/docs/best-practices-service-accounts)
