---
type: release-runbook
status: historical
template: false
runbook_version: 3
area: work
project: GamesFactory
game: route-puzzle
release: 0.1.0
tags:
  - runbook
  - games-factory
  - android
  - release
  - checklist
created: 2026-08-31
updated: 2026-09-01
source: "[[04 Agentic game delivery runbook]] and current official Google Play/Android documentation"
repository_workflow: "/home/codex/projects/games-factory/docs/development/release-workflow.md"
---

# Route Forge 0.1.0 release execution

> [!important] Repository release instance
> This v3 checklist is the historical execution log for the first Route Forge
> run. [`release-state.json`](release-state.json) is the canonical current
> coordination state and authority contract. The legacy table, step statuses,
> and owner-action wording below explain what happened; do not operate from or
> update them as competing current state. Git remains authoritative for code,
> configuration, reproducible commands, implementation decisions, and evidence.

This is an adaptable outcome checklist, not a fixed implementation sequence.
The repository owns code and framework-specific workflow; current official
documentation and the Play Console own volatile requirements. The executing
agent chooses HOW and may reorder or parallelize work when dependencies and
gates remain satisfied, recording any material adaptation in the Result.

A copy may be opened early when it helps coordination, but is not required for
the debug prototype. Permanent identity, Play configuration, signing, and other
durable publishing investment begin only after G1 records prototype GO. When a
copy is opened later, import only verified earlier evidence and leave any gate
without an explicit pass open.

A release is complete when G7 passes and Release state is FULLY_RELEASED.

## How to run it

Tell an agent:

    Continue the current step from this release runbook.

Or target one step:

    Execute S4 only from this release runbook.

The agent reads Release state, Stable release context, the requested step,
linked deliverables, repository instructions, and relevant earlier Results. It
chooses the implementation and checks needed to satisfy the DoD, updates each
touched Result once, and continues every independent ready workstream. It stops
when the requested outcome passes or all remaining work is blocked, waiting for
the owner, or waiting for an external result.

## Operating rules

- The schema-validated `release-state.json` is authoritative for current
  release coordination. This Markdown copy is historical evidence only and
  cannot override repository state or current official requirements.
- Stable release context stores only facts a fresh agent cannot safely reconstruct from the repository. Its linked release brief and game monetization contract are canonical; Result blocks are historical evidence, not competing truth.
- The repository owns architecture, implementation details, file layout,
  ordinary commands, tests, and framework-specific workflow ordering.
- An unchecked box is unresolved. Check it only after the outcome occurred; failed items remain visible.
- Agents may check work they verified. Items marked HUMAN require the owner. WAIT requires real elapsed time or an external result.
- One Result block is the evidence and handoff for the whole step. Per-checkbox evidence IDs are unnecessary.
- Do not store secrets, keystores, credentials, recovery codes, or personal documents in Git or Obsidian.
- Agents draft Play declarations; the owner verifies their truth and submits them.
- Package, audience/children path, countries, pricing, product promise, gameplay/UX/visual direction, public store creatives, serious-risk acceptance, and production publication are human decisions.
- Never infer an external approval, tester duration, purchase result, Play status, or production observation.
- Publishing approval does not authorize an agent to publish unless the exact external action is explicitly requested.
- Agents may draft external configuration changes, but the owner must explicitly authorize or perform Play, AdMob, Firebase, product, price, declaration, and production mutations.
- Never click live production ads. Use legitimate test modes and organic production telemetry.
- If a material product, binary, SDK, permission, external configuration, listing, or declaration changes, reopen the earliest affected gate and every later gate. Keep the old Result in Material history.
- Any binary or monetization/configuration change after RC freeze reopens G5–G7.
- `BLOCKED` means in-scope work cannot run, or is materially impractical on
  available approved compute, after safe repository-provided alternatives have
  been exhausted. A required owner action is `WAITING_HUMAN`; elapsed time,
  review, or another external outcome is `WAITING_EXTERNAL`. These waits are
  not blockers.
- Result Status uses DONE, BLOCKED, WAITING_HUMAN, WAITING_EXTERNAL, or STOPPED. Release state remains authoritative for the current interaction.
- After G3, S6 and S7 may run concurrently when their actual prerequisites are
  met. An external testing/review wait never freezes independent listing,
  creative, compliance, or engineering work. Release status is WAITING only
  when no independent ready work remains; otherwise it is IN_PROGRESS.
- A step becomes DONE only when every applicable DoD item is checked and its Result is filled. Then set Release state to READY, advance Active step(s)/goal(s)/actions to the next ready work, and update Last passed gate only when this step’s gate box passed. A conditional item is checked only after the Result records why the canonical contract makes it inapplicable.

## Legacy release state (historical snapshot)

Preserved from the v3 run. Do not update it; use `release-state.json`.

| Field | Value |
|---|---|
| Instance | Route Forge 0.1.0 — repository coordination copy |
| Game / release | Route Forge / 0.1.0+1 production development |
| Repository / instructions | [Root agent guide](../../../../../AGENTS.md) and [release workflow](../../../../../docs/development/release-workflow.md) |
| Framework / current package | Flutter 3.47.2 + Flame 1.38.2 / `com.polarthread.routeforge` |
| Permanent package | `com.polarthread.routeforge`, owner-approved and registered to Play app `4973525603919218746`; version code 1 is on `internal:completed` and prepared on closed track `alpha:draft` |
| Status | WAITING_HUMAN |
| Active step(s) | S5 |
| Last passed gate | G2 |
| Current goal(s) | Complete mandatory app setup and the one-time Console publication of the prepared closed-test draft; then qualify Play-delivered behavior without skipping G3 |
| Next agent action(s) | none until the owner completes the Console-only first publication or authorizes a separate store/compliance preparation scope; do not change declarations, testers, or other tracks |
| Next human action(s) | Complete the Play Dashboard mandatory setup, configure closed testers/feedback, and publish the prepared `alpha` draft in Console; then confirm the resulting status |
| External wait | none; first publication of a draft app is a Console-only owner action after mandatory setup |
| Blocker | none |
| Working build / commit | source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`; upload-key-signed AAB SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`; version code 1 on `internal:completed` and `alpha:draft`, not yet installed through Play |
| RC identity | none until G5: version code, commit/tag, AAB SHA-256, upload/app-signing certificate references, external-config verification date |
| Updated by / date | Codex / 2026-08-31 |

Allowed Release-state status values: READY, IN_PROGRESS, WAITING_HUMAN, WAITING_EXTERNAL, BLOCKED, FULLY_RELEASED.

## Stable release context

Do not copy implementation details here.

| Context | Value or link |
|---|---|
| Release brief | [Route Puzzle G0 candidate brief](../../design/brief.md) |
| Player promise and differentiator | Route Forge: place and rotate a scarce rack of route pieces to connect required knots within a strict budget, then visibly send a pulse through the completed network |
| MVP and non-goals | [Approved production contract](../../design/brief.md#s3-approved-production-contract) |
| Audience / children path | S3 owner direction: maximize legitimate reach by designing and declaring for ages 6+ (Play groups 6–8, 9–12, 13–15, 16–17, and 18+). This is a mixed child/adult audience and requires full Families-policy, privacy, SDK/data, content, and applicable child-law compliance. Ages 5 and under remain excluded unless the product is specifically redesigned and validated for preschool users. |
| Countries / languages | S3 owner direction: launch in every Google Play-supported country/region where the exact app can legally and compliantly be distributed. English remains the default product/listing language until localization scope is approved; country-specific requirements and actual Console availability must be revalidated before release. |
| Supported form factors / orientation | Owner-approved: Android API 24+ portrait phones and foldable inner/outer displays. Android is the only product/release target; web/Linux builds are optional diagnostics, not gate evidence. |
| Game monetization contract | Owner-approved free v1 with no ads, billing, purchases, account, or network service. Any later monetization change reopens this contract and the mixed child/adult compliance review. |
| Data / observability / permission contract | [Production v1 contract](../../privacy/data-contract.md): owner-approved local-only v1 with no account, personal data, analytics, advertising identifier, ads, or network service; local settings and puzzle progress only. `VIBRATE` is the sole main-manifest permission. |
| External configuration references | [Play Console app `4973525603919218746`](https://play.google.com/console/u/0/developers/8373220965977847401/app/4973525603919218746/app-dashboard); public support email `play@afoninsky.xyz`; version code 1 on `internal:completed` and `alpha:draft`; Play App Signing active with quantum-ready hybrid signing; classical app-signing certificate SHA-256 `72:37:72:4A:19:0D:D1:30:2A:35:B5:07:60:CB:A2:04:F5:A8:A2:1E:75:DD:7F:6D:49:D2:C6:5A:DC:16:83:C4`; upload certificate `CA:D6:5A:6B:4B:05:0A:8F:EF:5E:63:B8:22:46:90:10:2E:01:3A:65:DF:D2:CE:F2:B4:FC:EE:05:72:B9:8C:A9` accepted for the first AAB; secrets remain outside Git/Obsidian |
| Release stop / mitigation / hotfix thresholds | Not needed before G5; define before RC freeze without assuming a prior production version |
| Play account / testing path | Polar Thread personal account is repository-verified. A 2026-08-29 registration-payment record places it after the 2023-11-13 threshold, so plan for at least 12 continuously opted-in closed testers for 14 days and production-access review. Play app `4973525603919218746` owns `com.polarthread.routeforge`, the Google service account can create/delete a temporary edit and read all tracks, and the owner confirmed the Console device-verification task complete on 2026-08-31. |
| Human owner | Андрей |
| Non-obvious constraints / accepted risks | The predecessor Signal Loom was killed at G1 for low challenge and reward. Route Forge passed G1 by explicit owner decision after owner-led testing; the planned 20-person representative sample was not run, so this is product-direction evidence rather than market proof. The owner performed Play app creation and package registration. The upload key is backed up, Play App Signing is verified, and the isolated signed-AAB path is proven; further Play configuration, paid services, uploads, and publication remain separately gated. Mixed child/adult targeting makes Families compliance mandatory. |

## Release deliverables

Link concise artifacts; do not mirror the repository.

| Deliverable | Link |
|---|---|
| Store / compliance worksheet |  |
| Internal / closed-test result |  |
| RC manifest / QA result |  |
| Production monitoring / closeout |  |

## Open items and decisions

Keep only facts that constrain a later agent and cannot be reconstructed from code.

| Type | Decision, blocker, human action, or external wait | Owner | Blocks | Status / link |
|---|---|---|---|---|

## Material history

Append only gate passes, invalidations, external decisions, and production incidents.

| Date | Event | Artifact / configuration | Decision or effect |
|---|---|---|---|
| 2026-08-31 | Predecessor HUMAN G1 KILL | [Signal Loom G1 result](../../../../endless-blocks/docs/design/brief.md#g1-observed-result) | Opened a separate successor G0; no prior mechanic approval or implementation evidence carries over |
| 2026-08-31 | Route Puzzle candidate research completed | [G0 candidate brief](../../design/brief.md) and [research note](../../../../../docs/research/replayable-mobile-puzzle-mechanics.md) | Twelve mechanics scored; Route Forge recommended; G0 awaits owner selection and contract approval |
| 2026-08-31 | HUMAN G0 PASS | [Approved Route Forge brief](../../design/brief.md) | Owner accepted the recommendation, selecting Route Forge and approving the proposed prototype contract; S1 may begin |
| 2026-08-31 | Route Forge S1 baseline completed | source snapshot `099f914e492fe20907bc60c973d68ed3fdb5d93b3d56658f17654f1b10cbb184` | Independent Flutter/Flame capsule, deterministic generator/solver, tests, and Android/web/Linux artifacts passed; S2 awaits authorized device access |
| 2026-08-31 | Physical-device smoke passed | source snapshot `6b9f9cc076d3f0d90499667da6b3ebe5cbf45a9df81c2f2b306582ab545d1bbe`; APK SHA-256 `ba15c24d5abb9519b92bbb7906e194dc0c9c892f463184664ac8cd18ad686b37` | Installed on the configured Honor V5 outer display; package stayed foreground with the expected semantic marker and no fatal application markers. G1 now waits only for player evidence and HUMAN disposition |
| 2026-08-31 | HUMAN G1 PIVOT — first observation | [Observed result](../../design/brief.md#g1-observed-result--pivot-1) | Keep the mechanic: challenge accepted and failure prompted retry. Reopen S2 for one bounded iteration covering pictorial tutorial, restart-generated labyrinth, equal unnumbered knots, elapsed timer, and haptics; solve payoff was only partially satisfying |
| 2026-08-31 | G1 pivot implementation passed repository checks | source snapshot `f0e0bc203e31df1f01431e9f787bf100fae74abd0522ed908e253454e31d9166`; APK SHA-256 `8c4bf48cda9107e63bd0d7a73f41d5646cfe9dbcf64f8c4d566adf99e1948b36` | All five requested changes implemented; 18 tests, fatal analysis, formatting, Android build, and APK permission inspection passed. Corrected device smoke remains required |
| 2026-08-31 | Corrected G1 build installed and technically smoke-tested | source snapshot `6c98e957c1b75ee7dd8b0f684d3112d50a9a5b00bab45627dab3c46e11b1db1b`; APK SHA-256 `acfadf0de99bb847d9de6264766ccc345082df734343dbf0a07abcc9918fecde` | Disposable Route Forge data was cleared for a fresh tutorial. The app remained healthy/foreground with its semantic marker, timer, equal knots, and no fatal logs; Android recorded native MEDIA haptics as finished. The CLI initially false-failed during a transient Honor launcher transition, so `tool/gf` now waits through launch transitions and still fails on a persistent foreground takeover |
| 2026-08-31 | HUMAN G1 PIVOT — second observation | [Observed result](../../design/brief.md#g1-observed-result--pivot-2) | Owner explicitly authorized a second presentation-only pivot: replace the completion copy with Done plus a Time/Difficulty/Correction table, remove seed/narrative copy, and rename difficulty labels Easy/Normal/Hard. This overrides the original one-pivot limit; G1 remains open |
| 2026-08-31 | Second G1 pivot implementation passed repository checks | source snapshot `3b61e2c363f7f059b6eb3a4fd154124490f00f16ade2e2a5d7ee82251914513a`; APK SHA-256 `0e73dfd5cc3120d05f2a2c36d0c0bf91766af06acc35307e452d934a11db9efc` | Exact Done/table and difficulty-label tests failed on the prior UI then passed; formatting, fatal analysis, 20 tests, Android build, shell syntax, and diff checks passed. Device install remains required |
| 2026-08-31 | Second-pivot build installed and technically smoke-tested | source snapshot `e32886c85138f6c09708073d208d10a9bdc5b48bb3de82a6d20fa9969ea7b5f8`; APK SHA-256 `b981463a3b61e074c7f7afe868fbf02fe176141d3bb113d0b99811891f6e7286` | Installed on Honor V5 outer display; app remained foreground/running, exposed the expected marker and fresh pictorial tutorial, and produced no fatal logs. An open notification shade initially hid semantics; smoke tooling now collapses transient system chrome before verification. Owner review remains open |
| 2026-08-31 | HUMAN G1 GO / PASS | [Owner decision](../../design/brief.md#g1-owner-decision--go); installed source snapshot `e32886c85138f6c09708073d208d10a9bdc5b48bb3de82a6d20fa9969ea7b5f8`; APK SHA-256 `b981463a3b61e074c7f7afe868fbf02fe176141d3bb113d0b99811891f6e7286` | Owner accepted the Route Forge loop and second-pivot presentation. S2 is DONE and S3 is waiting for the separate production-commitment/product-contract decision. The planned 20-person representative sample was not run; this limitation is accepted for the owner gate but remains a market-evidence gap. |
| 2026-08-31 | HUMAN S3 production contract approved | [Approved production contract](../../design/brief.md#s3-approved-production-contract) | Owner amended and accepted the recommendation: Route Forge / `com.polarthread.routeforge`, ages 6+, all compliant Play-supported countries/regions with English default, Android portrait phones/foldables, free ad-free v1, and original/licensed assets. Durable repository work is authorized; external Play/signing actions remain separately gated. |
| 2026-08-31 | Permanent package migration and pre-Play S3 checks passed | source snapshot `d889ce22e413269caa0d56aef2ec5bffc5b3133261740611adda63af5e70ed1a`; debug APK SHA-256 `58f70b16cde91d06553aa387819d46e29417505b856e29a6601f93fe4abd2710` | Active Android/Kotlin/Linux identity migrated to `com.polarthread.routeforge`; product labels now read Route Forge. Checks and Android build passed, identity/API/alignment were inspected, and release signing remains fail-closed. Authenticated account probes passed but no Play app exists; S3 is WAITING_HUMAN at initial Play app/App Signing and upload-key authorization. |
| 2026-08-31 | Play app created and package access verified | Play app `4973525603919218746`; package `com.polarthread.routeforge`; support email `play@afoninsky.xyz` | Owner created the English-default free game. The configured service account created and deleted a temporary edit and read production, beta, alpha, and internal tracks without uploading or changing store configuration. |
| 2026-08-31 | Isolated signer proof passed | [ADR 0002](../../../../../docs/architecture/decisions/0002-isolate-android-release-signing.md); `./tool/gf signer test` | A two-day throwaway RSA-3072 key signed and verified a test archive through a Restricted, default-deny, memory-only Job. Credentials were streamed with `kubectl exec`, never stored as Kubernetes Secrets, and cleanup left no Job, Pod, Secret, or persistent volume. Production key generation remains owner-gated. |
| 2026-08-31 | Device verification confirmed and production signing authorized | Owner instruction; `games/route-puzzle/game.yaml` | Owner confirmed the Play device-verification task complete and authorized Route Forge upload-key generation, encrypted backup in the Polar Thread 1Password vault, and isolated signing. Upload remains explicitly unauthorized. |
| 2026-08-31 | Production-key provisioning safely blocked by 1Password | `./tool/gf signer provision route-puzzle`; 1Password Permission 101 | A new RSA-4096 key was generated only on `/dev/shm`, but item creation was denied because the host service account lacks vault write access. The trap destroyed the tmpfs key and passwords; no signing item or host plaintext remains. Retry generates a new key only after access is fixed. |
| 2026-08-31 | 1Password write access and production upload-key backup verified | `./tool/gf signer provision route-puzzle`; `./tool/gf signer adopt route-puzzle psyrl3mypnml4jcgri6mvn7lmu` | The replacement service-account token has read/write item access to `Polar Thread`. A new RSA-4096 Route Forge upload key was generated on NAS tmpfs, encrypted in 1Password, retrieved by binary-safe round trip, and matched to its certificate and package metadata. Public certificate SHA-256 is `CA:D6:5A:6B:4B:05:0A:8F:EF:5E:63:B8:22:46:90:10:2E:01:3A:65:DF:D2:CE:F2:B4:FC:EE:05:72:B9:8C:A9`; expiry is 2054-01-16. No secret entered Git, logs, Kubernetes Secret, or persistent host storage. |
| 2026-08-31 | End-to-end isolated production signing passed | source snapshot `65f45e2c3d0d14ce91c37808f91aff01ef45d900a22ff597fdb9599bc7436baf`; AAB SHA-256 `d0c44a77eacbeef1d76a61805b4accfde0ab6302b805de5b875799cb5b007ca3` | The normal Kubernetes runner compiled an explicit unsigned AAB without credentials. The isolated memory-only signer returned a production upload-key-signed AAB whose package, version, certificate, ABI set, 16 KB bundle configuration, ELF alignment, and non-debuggable state passed strict inspection. Cleanup left no Job, Pod, Secret, PVC, tmpfs key, or unsigned artifact. Nothing was uploaded. |
| 2026-08-31 | 16 KB release runtime evidence passed | `.gf/evidence/route-puzzle/2026-08-31/release-16k/`; release-derived APK SHA-256 `86f62aa759cd55db2e04944c37d5d6251c6b10e732e1c60ea1d445ff6e9fbaf9` | `zipalign -c -P 16` passed. An ephemeral credential-free API 35 Google `google_apis_ps16k` x86_64 emulator on a bare-metal Kubernetes KVM node reported page size 16384. Route Forge cold-launched in 2.385 s, remained top-resumed, exposed its readiness semantics, rendered the guide and board, accepted input, completed the tutorial route, and produced zero fatal exception/signal or Flutter unhandled-exception markers. The privileged emulator Pod and all 4.6 GB temporary SDK/AVD state were deleted. |
| 2026-08-31 | HUMAN Console protection evidence received | Owner screenshots of Route Forge's Protected with Play overview | Automatic Protection is active (1 of 1) and overall Play protection reports 6 of 7 services. Play Integrity API is not integrated (0 of 7), consistent with the approved offline/no-backend v1 contract, so no integration is requested. The screenshots do not show Play App Signing status or certificate fingerprints; the S3 human signing check remains open. |
| 2026-08-31 | HUMAN Play App Signing evidence passed | Owner screenshots of Protected with Play → App signing | Google Play's app-signing key is active and quantum-ready hybrid signing is in use. The public classical app-signing certificate SHA-256 is `72:37:72:4A:19:0D:D1:30:2A:35:B5:07:60:CB:A2:04:F5:A8:A2:1E:75:DD:7F:6D:49:D2:C6:5A:DC:16:83:C4`. Play explicitly reports that upload-certificate fingerprints will appear after the first App Bundle, so the backed-up Route Forge upload key remains unregistered until an exact upload is separately authorized. No upload occurred. |
| 2026-08-31 | Production-MVP hardening and branded artifacts passed repository checks | source snapshot `a8d6dd7af120fe1f68791120700d5d7934abb35abcf71020215c53aa3cc8f65e`; signed AAB SHA-256 `89e3e19eae328cd003755efddb840a18987785afe72a521e62a7d82893c1520d` | Replaced Flutter placeholder branding with an original Route Forge launcher/splash mark and recorded provenance; documented the offline data/permission contract; fixed paused difficulty replacement and v1-save onboarding migration; added corrupt-save, compact enlarged-text, controls, replay, and 99-solve generator/state soak coverage. All 26 tests and fatal analysis pass; the branded Android debug APK and isolated upload-key-signed AAB build and inspect successfully. No upload occurred. Representative physical-device soak and visual evidence remain next. |
| 2026-08-31 | Hardened MVP physical smoke and bounded soak passed | installed source snapshot `916233b4b2eafcf8e1453a871a3a5151388b1d4606f58408b439e290502190cf`; debug APK SHA-256 `fca2086217186edb8beb5beba3240ac789db0c72622cde11f3efc591944c7656`; `.gf/evidence/route-puzzle/2026-08-31/production-mvp/` | Cold install/launch passed on the Honor V5. Route Forge remained alive through an outer-to-inner fold transition and correctly paused after system UI interruption. Ninety additional rack/rotate/place/undo/restart input cycles kept the same PID, produced no fatal markers, held battery temperature at 33.0 °C, and settled from 324,971 to 331,162 KiB PSS (+6,191 KiB) and 483,216 to 489,780 KiB RSS (+6,564 KiB). Combined with the 99-solve automated soak, no accumulating input, generator, state, memory, or heat problem appeared. The owner then instructed the agent to stop further device testing and assume remaining behavior works; no further device interaction was performed. |
| 2026-08-31 | HUMAN S3 visual/UX APPROVE | Installed hardened MVP and `.gf/evidence/route-puzzle/2026-08-31/production-mvp/` | Owner approved the player-facing implementation after the actual-MVP outer tutorial and inner tutorial/board/pause/settings evidence was presented. S3 advances to independent scope/placeholder review; this approval does not authorize upload or publication. |
| 2026-08-31 | Independent S3 review found four contract blockers | Approved brief versus current Android MVP | Review found portrait-only scope was not enforced, local-best progression was absent, the deterministic generator fallback bypassed solver certification, and the brief still described superseded candidate controls. S3 remained open for agent-owned remediation; no external state changed. |
| 2026-08-31 | S3 blockers fixed; independent re-review PASS | source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`; debug APK SHA-256 `2346b092c8087088b159968877f8684c3e750b44212642735e3f9524d8093c1b`; signed AAB SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec` | Enforced portrait Android game scope, persisted and displayed per-difficulty best time, solver-certified all fallback puzzles, aligned the brief with the owner-accepted controls, and added contextual rejected-placement prompts. Formatting, fatal analysis, all 28 tests, Android build, release guard, isolated signing, strict AAB inspection, and diff checks pass. Independent re-review found no remaining S3 mismatch. The prior visual approval is reopened only for the new Settings best line and contextual prompts before G2; nothing was installed or uploaded. |
| 2026-08-31 | HUMAN S3 visual re-APPROVE / G2 PASS | source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`; owner decision | Owner renewed visual/UX approval for the local-best Settings line and contextual rejected-placement prompts, then froze the approved Android MVP scope. S3 is DONE and S4 may begin. This does not authorize any Play upload, external configuration, or publication. |
| 2026-08-31 | S4 no-SDK capability contract completed | [Production v1 data contract](../../privacy/data-contract.md); source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd` | The approved free, ad-free, account-free, local-only v1 requires no consent, ad, billing, analytics, crash-reporting, remote-config, or network integration. Dependency/source/manifest inspection confirms those capabilities remain absent and the release manifest requests only `VIBRATE`; debug/profile `INTERNET` is development-only. Existing local failure-path tests and strict release inspection pass. No external product or SDK configuration is applicable. S4 is DONE; S5 waits for exact owner authorization before the first AAB upload. |
| 2026-08-31 | HUMAN authorized exact first internal upload; validation and commit passed | Route Forge `0.1.0+1`, version code 1; AAB SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`; `internal:completed` | Owner authorized only validate-only plus commit of the identified AAB to the internal track. Temporary-edit validation passed and was deleted; the subsequent exact-confirmation edit committed successfully. A fresh track query reports only internal release `0.1.0` / code 1 / completed. Play-generated APK metadata reports the expected app-signing certificate and protected/unprotected split sets. No tester, listing, declaration, pricing, other-track, or publication change occurred. |
| 2026-09-01 | Closed-track API promotion prepared; first-publication boundary reached | Route Forge version code 1; `internal:completed` → `alpha:draft` | Owner authorized promotion to closed testing. A new fail-closed existing-version promotion command verified the source release and attempted validate-only `alpha:completed`; Play rejected it with HTTP 400 because only draft releases may be created while the app itself is Draft. This proves permissions are sufficient and the blocker is app state, not access. Validate-only and exact-confirmation commit then succeeded for `alpha:draft`; a fresh query reports both internal completed and alpha draft. Google requires mandatory app setup and the first Draft→Published transition in Play Console. No tester, listing, declaration, pricing, production, or public release change occurred. |

# S0 — Approve the design and prototype contract

**Goal:** Approve the smallest useful behavioral experiment without creating
durable publishing state before the game loop earns it.

**Inputs:** [[GamesFactory]], the selected-game research/brief, repository, framework, and [[01 Reusable monetization strategy]].

## Definition of done

- [x] This is a game/version-specific copy; Release state and every Stable release context field required for G0 contain no REQUIRED or TEMPLATE values.
- [x] Release brief states the candidate player promises, target player, original differentiators, MVP, non-goals, success/kill criteria, supported devices, and intended countries/languages.
- [x] HUMAN approves the chosen game-design, UX, and visual direction after reviewing concise concept options and trade-offs; the approved direction and references are recorded in the release brief.
- [x] HUMAN approves the prototype scope, success/kill criteria, initial audience/country/monetization hypotheses, and IP/licence assumptions.
- [x] Any Play-account or long-lead-time facts discovered early are recorded, but permanent package/name, Play app creation, package registration, signing, tester recruitment, support/privacy hosting, and app-ads.txt are explicitly deferred until G1 GO.
- [x] No unresolved decision would change prototype architecture, behavioral scope, or validation criteria.
- [x] HUMAN G0 PASS — design and prototype contract are approved.

## Result

- Status: DONE
- Material changes: Opened this repository-owned Route Puzzle runbook instance after the predecessor G1 KILL; researched and scored twelve distinct mechanics and detailed the three strongest candidate contracts.
- Verification / evidence: Reviewed the read-only Obsidian GamesFactory constraints and candidate rankings, predecessor device/player evidence, repository workflow, and primary-source puzzle-motivation, procedural-design, and generator references linked from the research note.
- Build or external configuration: S0 is design-only. No successor scaffold, dependency, package, build, credential, or external state was created.
- Decisions, blockers, or human action: Андрей accepted the recommendation on 2026-08-31, selecting Route Forge and approving the complete proposed prototype contract. No G0 decision remains open.

# S1 — Establish a reproducible build baseline

**Goal:** Leave the repository in a state where a fresh agent can check, run,
and build the debug prototype without hidden local knowledge or an IDE.

**Inputs:** G0, release brief, repository instructions, and current framework/project.

## Definition of done

- [x] Fresh checkout can run the relevant formatter/static checks/tests and produce a launchable development build.
- [x] Release commands fail closed while the package is a prototype, publishing eligibility is false, or production signing is absent; no release AAB is required before G1.
- [x] Current Play artifact requirements are reviewed enough to show the selected toolchain can plausibly satisfy target API, 64-bit, and 16 KB compatibility. This is capability evidence, not proof for a future release artifact.
- [x] Game rules/state, persistence, randomness, and platform dependencies are testable enough for the prototype; the agent chooses the architecture.
- [x] Debug/test and production configuration cannot accidentally mix test ads, production secrets, or placeholder metadata.
- [x] Repository instructions are sufficient for the next agent to repeat the relevant commands.

## Result

- Status: DONE
- Material changes: Created the independent `games/route-puzzle` Flutter/Flame capsule with plain-Dart Route Forge rules, constructive maze-plus-loop generation, an independent route solver, three difficulty bands, versioned save/restore, responsive Flutter overlays, Flame rendering/input, and original generated Android game audio through `SoundPool`/`USAGE_GAME`.
- Verification / evidence: `./tool/gf check route-puzzle` passed formatting, fatal static analysis, and 14 tests. Tests cover deterministic generation across all difficulty bands, certified solvability/no shortcut, branch quality, rotation/placement/undo, save restore, tutorial comprehension cues, generated solve-to-next loop, compact/wide layouts, settings restoration, and lifecycle pause. `release-check` failed before compilation with the expected isolated-signer guard.
- Build / commit: Source snapshot `099f914e492fe20907bc60c973d68ed3fdb5d93b3d56658f17654f1b10cbb184` produced Android debug, web release, and Linux release artifacts. SHA-256: APK `5db4882c8308501582912c40eca99c0e837c9f9cb900b0e5b1f6e167df966fad`; web `647ac3479a946933db035077818bda640857bdd6fe88b09d4238082aa68d6a1e`; Linux `817a47a560fef7b115fa424a64b39630ad43a1869a4718ce48f55fe2ba3cee75`. The APK reports min API 24, target/compile API 36, ARM64 plus two development ABIs, 64 KiB ARM64 LOAD alignment, and all five bundled WAV effects.
- Decisions, blockers, or human action: The package remains the disposable `dev.gamesfactory.prototype.route_puzzle`, publishing-ineligible, with no production SDK, credential, or external state. The debug-only Internet permission comes from Flutter tooling; the production main manifest declares none. No S1 blocker remains.

# S2 — Build and validate the playable prototype

**Goal:** Prove the game’s core replay loop before production polish and monetization.

**Inputs:** G0, S1 Result, release brief, and the game-specific validation criteria.

## Definition of done

- [x] Launch → understand objective → play → result → replay works without restarting the app.
- [x] Core rules/generation and reset behavior are reproducible and covered by meaningful automated checks.
- [x] Basic save, offline, pause, background/resume, and safe process-restart behavior do not corrupt a round or result.
- [x] The identified build is smoke-tested on representative owned devices; the Result names the devices/build and only meaningful coverage gaps.
- [x] Prototype is observed against the owner-approved comprehension/replay/originality criteria; sample and limitations are recorded.
- [x] HUMAN records GO, PIVOT, or KILL. PIVOT reopens affected work; KILL stops the runbook.
- [x] HUMAN G1 PASS — the loop is technically sound and behaviorally worth continuing.

## Result

- Status: DONE
- Material changes: Implemented the complete grey-box Route Forge loop, including an interactive tutorial with one correct and one plausible wrong decision, explicit budget exhaustion, free undo/restart, solver-filtered generated boards, visible path completion, and immediate replay/next board. The first pivot added the pictorial tutorial, regenerated Restart, equal unnumbered knots, active timer, and native Android haptics. The second pivot reduces completion to one `Done` title and a Time/Difficulty/Correction table, removes the seed and narrative grading copy, and renames player-facing difficulty bands Easy/Normal/Hard without changing generation behavior.
- Verification / evidence: The original haptics symptom was reproduced on the Honor V5: Android recorded repeated Route Forge `performHapticFeedback` requests as `ignored_for_settings` while system touch intensity was OFF. The corrected adapter uses `VIBRATE` and media vibration attributes rather than touch haptics. First-pivot automated/device evidence remains valid for unchanged behavior. For pivot 2, widget/unit tests were first observed failing on the prior completion copy and Scout/Navigator/Cartographer labels; `./tool/gf check route-puzzle` now passes formatting, fatal analysis, and 20 tests, including exact absence of seed/narrative grading copy and exact presence of Done plus the requested three rows. Android debug build, `bash -n tool/gf`, and `git diff --check` pass. The latest APK installed on the configured Honor V5, Android 16/API 36 outer display, remained foreground/running with the expected marker and fresh pictorial tutorial, and produced no fatal logs. An open notification shade initially hid the semantic tree while the app remained resumed; after collapsing it the marker was present, and `tool/gf` now performs that safe normalization itself. On-device Done-popup content remains for owner observation after natural solve; no second owned form factor has been exercised.
- Build / commit: Installed second-pivot source snapshot `e32886c85138f6c09708073d208d10a9bdc5b48bb3de82a6d20fa9969ea7b5f8`; debug APK SHA-256 `b981463a3b61e074c7f7afe868fbf02fe176141d3bb113d0b99811891f6e7286`; package `dev.gamesfactory.prototype.route_puzzle` version `0.1.0+1`. Device evidence is `.gf/evidence/route-puzzle/2026-08-31/route-forge-pivot2-current.{png,xml}`.
- Player evidence and decision: On the first installed build, the owner understood the objective/controls, accepted the challenge, wanted to retry after failure, heard audio, and described solve payoff as only partially satisfying; haptics were not felt. The first pivot corrected those presentation/feedback items. After reviewing that build, the owner recorded a second presentation-only G1 PIVOT for a minimal Done popup and Easy/Normal/Hard naming, explicitly overriding the original one-pivot limit. On 2026-08-31 the owner reviewed the installed second-pivot build and recorded **G1 GO / PASS**. This was owner-led validation rather than the contract's planned 20-person representative-adult test: no aggregate percentages or market signal are claimed, and the missing sample remains an explicit evidence limitation accepted by the owner for this gate. G1 GO advances the runbook to the separate S3 production-commitment gate; it does not authorize permanent identity, signing, Play configuration, paid services, or publication.

# S3 — Commit to production and complete/freeze the production MVP

**Goal:** After prototype GO, make deliberate durable publishing decisions and
turn the validated loop into the smallest complete product.

**Inputs:** G1, release brief, prototype Result, and approved player feedback.

## Definition of done

- [x] HUMAN confirms that G1 GO authorizes production commitment and durable publishing work; without that authorization this step does not begin.
- [x] HUMAN approves the permanent public name/package, audience/children path, countries/languages, supported form factors/orientation, canonical monetization direction, price hypothesis, and IP/licence position.
- [x] Current Play Console evidence records account type/creation date, identity/device verification tasks, package-registration state, applicable closed-testing/production-access path, and owners for long-lead-time work. Tester and public-site work starts when it can shorten the critical path.
- [x] HUMAN explicitly authorizes or performs Play app and Play App Signing setup. The upload key and credentials are owned/backed up outside Git and Obsidian; only non-secret identifiers and certificate references enter evidence.
- [x] A fresh checkout can produce a deliberately upload-key-signed release AAB for the permanent package, while release tooling still rejects prototype, unsigned, secret-embedded, or otherwise ineligible configuration.
- [x] Current target API, 64-bit, and 16 KB requirements are revalidated. The release AAB is inspected, and required generated-APK alignment and 16 KB runtime evidence are captured on an applicable device/emulator rather than inferred from tool versions.
- [x] Approved onboarding, result/replay flow, pause, settings, help, sound/haptics, and minimal progression are complete.
- [x] Persistence/migrations, offline behavior, lifecycle, supported screens, accessibility basics, and repeated replay are production-safe.
- [x] A representative soak/replay session shows no accumulating state, memory, input, heat, or generator problem.
- [x] Every shipped asset is original or properly licensed; provenance/credits are recorded where needed.
- [x] Event/data needs are defined at outcome level, and the linked data/observability/permission contract covers intended SDK behavior without unnecessary personal data.
- [x] HUMAN reviews representative screenshots or a short capture from the actual production MVP and approves its player-facing visual and UX implementation before scope freeze. The owner renewed approval for the subsequently added local-best Settings line and contextual rejected-placement prompts.
- [x] Independent review finds no placeholder, unapproved feature, or material mismatch with the release brief.
- [x] G2 PASS — the build matches the approved MVP and its feature scope is frozen.

## Result

- Status: DONE
- Material changes: Recorded the owner-approved production contract and maximum compliant reach. Migrated the active lifecycle from prototype to testing, changed the permanent Android/Kotlin/Linux identity from `dev.gamesfactory.prototype.route_puzzle` to `com.polarthread.routeforge`, removed Prototype from product labels, and kept `publishing_eligible: false`. The owner created Play app `4973525603919218746`, registering the permanent package, so identity rollback is now forbidden. Implemented ADR 0002's isolated signer without Kubernetes Secrets. The owner confirmed device verification and authorized production upload-key generation, encrypted 1Password backup, and isolated signing without upload. The key backup, signed-AAB path, and 16 KB artifact/runtime checks pass. Production-MVP hardening added original launcher/splash branding, asset provenance and data contracts, save migration/corruption coverage, paused settings safety, compact enlarged-text support, and repeated replay/generator soak checks. Independent-review remediation enforces portrait Android game scope, persists and displays per-difficulty best time, solver-certifies every generated fallback, aligns the brief with the owner-accepted controls, and explains rejected placements contextually.
- Verification / evidence: `./tool/gf check route-puzzle` passes formatting, fatal analysis, and all 28 tests, including 99 generated/replayed solves across all difficulties, restoration, replay/next reset invariants, v1/v2 save migration, per-difficulty best-time persistence, corrupt-state fallback, rejected-placement guidance, lifecycle/settings behavior, and 320×568 UI at 1.4× text. The previously installed hardened APK passed the bounded Honor V5 smoke/soak described above; per owner direction, the post-review build was not installed or device-tested. Captures cover outer tutorial plus inner tutorial, board, pause, and settings at `.gf/evidence/route-puzzle/2026-08-31/production-mvp/`. `./tool/gf build route-puzzle android` rebuilt the debug APK. `./tool/gf build route-puzzle android-bundle` compiled an explicit unsigned release on Kubernetes, and isolated production signing produced AAB SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`. The release guard and strict inspection report package `com.polarthread.routeforge`, version `0.1.0+1`, min API 24, target/compile API 36, ARM64/ARMv7/x86_64, `PAGE_ALIGNMENT_16K`, 16 KB ELF LOAD alignment, `debuggable=false`, and the expected upload-certificate fingerprint. Earlier current-toolchain runtime evidence remains applicable: `zipalign -c -P 16` passed and a clean API 35 `google_apis_ps16k` emulator reported page size 16384, cold-launched the release-derived app, rendered the guide/board, accepted input, solved the tutorial route, and logged no app fatal markers. Independent re-review returned PASS with no remaining Android MVP placeholder, unapproved feature, or material brief mismatch. [`Asset provenance`](../../assets/provenance.md) and the [`data/permission contract`](../../privacy/data-contract.md) cover the current inventory. `git diff --check` passes. No signer workload or production credential remains on Kubernetes or host storage.
- Build / commit: Source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`; debug APK `.gf/artifacts/route-puzzle/86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd/android/app-debug.apk`, SHA-256 `2346b092c8087088b159968877f8684c3e750b44212642735e3f9524d8093c1b`; signed AAB `.gf/artifacts/route-puzzle/86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd/android-bundle/app-release.aab`, SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`. Later runbook-only evidence edits do not affect the binary. These artifacts remain local; none has been installed, uploaded, or assigned to a track.
- Decisions, blockers, or human action: The replacement 1Password token's least-privilege read/write access is verified and the former Permission 101 blocker is resolved. Owner screenshots confirm Automatic Protection active, Play Integrity API not integrated, and Play App Signing active with Google's quantum-ready hybrid key. The public classical app-signing certificate is recorded; Play reports that upload-certificate fingerprints will appear only after the first App Bundle. That first upload remains explicitly unauthorized, the backed-up upload key is not yet registered with Play, and `publishing_eligible` remains false. The owner explicitly stopped further device testing after the bounded physical soak and directed the agent to assume remaining behavior works. The first independent review found four fixable contract mismatches; all were repaired and independent re-review passed. The owner renewed visual/UX approval for the two player-facing remedies and recorded G2 PASS. The Route Forge 0.1.0 Android MVP scope is frozen. No upload, store-configuration mutation, or publication occurred.

# S4 — Integrate monetization and observability

**Goal:** Implement only the formats in the canonical game monetization contract. The product/behavior rules in [[01 Reusable monetization strategy#Product contract]] are the baseline; its architecture/version suggestions are advisory unless adopted by the repository.

**Inputs:** G2, canonical game monetization contract, data/observability/permission contract, external-configuration references, and repository.

## Definition of done

- [x] Consent controls ad eligibility; denied, unavailable, and offline paths retain complete gameplay.
- [x] Every approved rewarded placement is optional, communicates the exact reward, fails without cost, and grants at most once; the Result records when no rewarded placement is approved.
- [x] Approved permanent ad removal covers product unavailability, success, cancellation, pending state, acknowledgement, ownership/restoration, and revocation in local/fake tests; the Result records when the format is not approved.
- [x] For approved ad removal, owned or unresolved entitlement suppresses every covered automatic/display ad; otherwise the Result records that no such entitlement is in the canonical contract.
- [x] No ad format absent from the canonical game monetization contract is implemented. If an automatic format is approved, it ships disabled by default and obeys natural boundaries/caps.
- [x] Analytics, crash reporting, and remote controls match the data/observability/permission contract, including collection/consent defaults and safe behavior when configuration or SDKs fail.
- [x] Automated failure-path checks and legitimate test-mode smoke tests pass; no live ad is clicked.
- [x] HUMAN creates or explicitly authorizes external configuration required by the approved formats and confirms it matches the canonical copy and price.

## Result

- Status: DONE
- Material changes: No runtime capability or vendor dependency was added. The G2-frozen contract deliberately keeps Route Forge v1 free, ad-free, purchase-free, account-free, local-only, and fully playable offline.
- Verification / evidence: The production contract approves no rewarded placement, automatic/display ad, permanent ad-removal product, purchase, analytics, crash reporting, remote control, or network service. Consent and ad-eligibility handling are therefore inapplicable: there is no collection or ad request to gate, and complete gameplay is always the denied/unavailable/offline path. Reward, entitlement, purchase-state, and live/test-ad cases are likewise inapplicable because no such format exists. Source, `pubspec.yaml`, lockfile, and all Android manifests were inspected: runtime dependencies remain Flutter and Flame only; no advertising, billing, consent, Firebase, analytics, crash, attribution, account, or network integration is present. The main release manifest declares only `VIBRATE`; `INTERNET` exists only in Flutter's debug/profile manifests. The existing 28-test suite covers local corrupt/unsupported-state fallback, lifecycle, settings, progression, and replay; strict release inspection verifies the non-debuggable signed AAB and expected permission/configuration boundary. No live ad was present or clicked.
- Build / commit and external-config date: Frozen source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`; signed AAB SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`; contract verified 2026-08-31. No AdMob, Billing, consent, Firebase, analytics, crash, or remote configuration exists or is required.
- Decisions, blockers, or human action: The owner-approved S3 contract itself authorizes the no-monetization/no-observability choice. Because there are no approved external formats, products, copy, prices, identifiers, or SDK services to configure, the S4 human external-configuration condition is satisfied as explicitly inapplicable. Any future addition invalidates S3/S4 and requires renewed mixed child/adult Families, privacy, data-safety, and failure-path review. S5 is now the first upload boundary and requires exact owner authorization.

# S5 — Qualify the Play-delivered internal build

**Goal:** Prove the signed game, monetization, and release configuration as delivered through Google Play.

**Inputs:** G2, S4 Result, Play app, signing plan, external-configuration references, and current official requirements.

## Definition of done

- [x] HUMAN verifies Play App Signing configuration and secure ownership/backup of the upload key outside Git and Obsidian.
- [ ] The exact upload-key-signed AAB, identified by SHA-256, version code, and upload-certificate reference, is uploaded to the internal track. Play-generated APKs signed with the Play app-signing key are installed and complete offline launch, play, result, and replay on representative devices; the Result records both certificate references, track, artifact, and devices.
- [ ] Play-delivered consent and every approved ad/purchase format pass using legitimate test modes/accounts, including pending/acknowledgement, reinstall/restore, already-owned, second-device, and revocation cases where supported.
- [ ] Pre-launch report and release-only configuration are reviewed; no unexplained blocking issue, test ID, debug surface, placeholder, secret, or internal endpoint remains.
- [ ] Play Console technical, compatibility, and pre-review findings for this artifact are resolved; release-artifact requirement evidence from S3 is refreshed if no longer current.
- [ ] Independent reviewer checks critical consent/Billing/reward behavior and the actual SDK/data/permission inventory.
- [ ] G3 PASS — independently reviewed monetized internal build is qualified.

## Result

- Status: WAITING_HUMAN
- Material changes: Enabled Route Forge's permanent-package publishing guard after exact owner authorization, validated and committed only the G2-frozen AAB to `internal:completed`, marked the accepted upload key registered, and added a read-only `./tool/gf google play generated-apks` evidence command. No game binary, tester, listing, declaration, price, other track, or production state changed.
- Verification / evidence: Owner screenshots verify active quantum-ready hybrid Play App Signing and its classical app-signing certificate. The RSA-4096 upload key is encrypted in 1Password, its public certificate matches repository configuration, and isolated signing cleanup is proven. The exact artifact hash was rechecked and `release-check` passed before upload. Validate-only returned `validated: true`, `committed: false`, and `temporaryEditDeleted: true` for version code 1 / `internal:completed`. The separately confirmed commit returned `validated: true` and `committed: true`. A fresh track query reports internal release `0.1.0`, version code 1, status completed. Play's generated-APK API reports app-signing certificate SHA-256 `72:37:72:4A:19:0D:D1:30:2A:35:B5:07:60:CB:A2:04:F5:A8:A2:1E:75:DD:7F:6D:49:D2:C6:5A:DC:16:83:C4`, 13 protected split APKs, 12 unprotected split APKs, and a universal APK. Current Google guidance revalidation confirms internal testing has no account-setup prerequisite and is the recommended first delivery track; this personal account will later require a closed test with at least 12 continuously opted-in testers for 14 days before applying for production access. Closed `alpha:completed` validation returned the exact draft-app HTTP 400 boundary; `alpha:draft` then validated, committed, and appears alongside the unchanged internal release. Post-promotion repository source snapshot `4a916dd829723cd0bed0bfc53c76b587a653d464a6c062c71a89689881f69169` passes formatting, fatal analysis, and all 28 tests; shell syntax and `git diff --check` pass.
- Build / commit and Play configuration: Route Forge `0.1.0+1`, version code `1`, package `com.polarthread.routeforge`, source snapshot `86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd`, AAB `.gf/artifacts/route-puzzle/86e2e7376373b42cfe41c00455c5b313e672633299700a847312bc1b630200fd/android-bundle/app-release.aab`, SHA-256 `98122051b47d2ff85ba0a629e9ed6c448b0e5adbb2db9c94103eb82e16d990ec`, upload certificate SHA-256 `CA:D6:5A:6B:4B:05:0A:8F:EF:5E:63:B8:22:46:90:10:2E:01:3A:65:DF:D2:CE:F2:B4:FC:EE:05:72:B9:8C:A9`, committed to Play app `4973525603919218746` as `internal:completed`. No public release exists.
- Decisions, blockers, or human action: The owner's exact upload authorization was consumed without widening scope. S5 still requires an eligible Google Account on a test list and a Play Store opt-in/install before the delivered launch→play→result→replay proof. The repository and approved Obsidian GamesFactory context contain only the public support address and automation service account, neither of which can safely be inferred as the owner's signed-in Google tester identity. The current Play Developer API can assign Google Groups but does not support Console-style individual email lists. At the owner's request, version code 1 was also prepared on the default closed track: active `alpha:completed` validation failed because the app itself is still Draft, while `alpha:draft` validated and committed. Google does not permit the API to perform a draft app's first publication. The owner must complete mandatory app setup, configure testers/feedback, and publish the prepared closed release in Console. This early closed-track preparation does not satisfy G3 or start the 12-tester/14-day clock. Wireless debugging will be requested separately only immediately before agent-run device verification. Pre-launch/technical findings and independent delivered-build review remain pending.

# S6 — Complete store and compliance readiness

**Goal:** Make the public listing and owner declarations truthful for the exact intended build.

**Inputs:** G3, release brief, SDK/data/permission inventory, internal build, and current official requirements.

S6 and S7 may proceed concurrently after G3 when their real dependencies are
ready. A closed-test clock or production-access review does not pause independent
listing, creative, compliance, or engineering work.

## Definition of done

- [ ] Listing copy, icon, graphics, and screenshots show real shipped behavior and a distinct original identity.
- [ ] HUMAN approves the final public creative set—icon, feature graphic, screenshot selection/order, and store copy—for the exact intended build before submission.
- [ ] Support email, developer website, game-specific privacy policy, and root app-ads.txt are publicly reachable.
- [ ] Store/compliance worksheet maps the exact SDKs, permissions, data practices, ads, app access, audience/children path, rating, and any special declarations to the artifact.
- [ ] Intended countries, purchase availability, localized Play price, and ad content controls match the product contract.
- [ ] Current Play requirements are revalidated immediately before submission; applicable country/account tasks are clear.
- [ ] HUMAN verifies and submits factual declarations. No answer is copied from a template or inferred by an agent.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Build and declaration/configuration date:
- Decisions, blockers, or human action:

# S7 — Complete closed testing and production access

**Goal:** Satisfy the applicable Play-account gate and resolve release-blocking feedback.

**Inputs:** G3, the refreshed account/testing path from S3, the identified closed-test build, and only the minimum Console/listing prerequisites actually required to start that track.

## Definition of done

- [ ] Applicability of Google’s current tester/duration/production-access requirement is checked from current Console evidence during S3, refreshed when testing starts and before production-access submission. Required test elapsed and approval are real, or non-applicability is owner-confirmed.
- [ ] Representative tester feedback, device/build coverage, significant usage evidence, and changes made are summarized without treating a low sample as market proof.
- [ ] Startup/core loop, save, consent, ads, purchase/restoration/ad-removal, crash/ANR, and policy issues are dispositioned.
- [ ] Any changed build reran the affected checks and is clearly identified.
- [ ] Production access is approved or confirmed unnecessary; Play dashboard has no blocking setup/policy task.
- [ ] No release-blocking defect remains.
- [ ] G4 PASS — closed test and production-access evidence is complete.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Build / track / external result:
- Decisions, blockers, or human action:

# S8 — Freeze, verify, and approve the production RC

**Goal:** Produce one immutable artifact whose product behavior, external configuration, and store declarations have all been verified together.

**Inputs:** completed S6 Result, G4/S7 Result, release brief, store/compliance worksheet, release stop/mitigation/hotfix thresholds, and current repository.

## Definition of done

- [ ] RC identity records commit/tag, version name/code, upload-key-signed AAB SHA-256, upload-certificate and Play app-signing certificate references, symbols/mapping, and external-configuration verification date.
- [ ] The exact RC AAB passes artifact inspection, and Play-generated APKs derived from it pass clean install/update where applicable, lifecycle/offline, core/replay/soak, persistence, accessibility, and representative-device checks selected for this game’s risks.
- [ ] Exact RC passes consent, rewarded, permanent-purchase/restoration/ad-removal, telemetry, and remote-safety regression.
- [ ] Artifact, listing, SDK/data/permission inventory, declarations, countries, price/product, and public links agree.
- [ ] Predeclared stop/mitigation/hotfix thresholds define release severity; prior-version rollback is included only when one exists. No P0/P1 remains, and lesser accepted risks have an owner, impact, workaround, and human approval.
- [ ] Managed publishing availability and the exact changes it can hold are verified in the Console, or the Result records that it is unavailable/inapplicable and does not rely on it.
- [ ] Independent reviewer recommends release and identifies the exact RC.
- [ ] HUMAN approves the exact version/hash and first-release country blast radius.
- [ ] HUMAN G5 PASS — RC is approved. Any later binary or relevant external-config change reopens this gate.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Exact RC identity:
- Accepted risks / human approval:

# S9 — Publish and verify the public release

**Goal:** Publish only the approved RC and prove that the public Play-delivered product works.

**Inputs:** G5, exact RC identity, approved countries, listing, dashboards, support, and hotfix plan.

Google Play’s first production release does not support percentage staged rollout;
it reaches all eligible users in selected countries. Use managed publishing only
when the Console confirms it is available for this app and covers the intended
pending changes. When no prior production binary exists, halt-to-prior/rollback
is unavailable. Version-one controls are conservative selected countries,
safe/disabled-by-default remote behavior, supportable launch timing, monitoring,
unpublish awareness, and a ready hotfix path. Unpublishing does not remove the
app from existing installs.

## Definition of done

- [ ] Independent preflight confirms no gate is stale and Play shows the approved artifact, countries, listing, product/price, declarations, support configuration, and the verified availability/scope of any managed-publishing control being relied on.
- [ ] HUMAN explicitly publishes the exact approved production release; review/publication status and time are recorded.
- [ ] Ordinary eligible non-tester account can find the listing, install the intended version, and complete launch → play → result → replay.
- [ ] Public support/privacy links, product metadata, consent path, packaged ad defaults, and production telemetry behave as expected without a live-ad click.
- [ ] Any Play rejection or production discrepancy is resolved through the affected earlier gate rather than waived.
- [ ] HUMAN G6 PASS — approved RC is publicly live and smoke-tested.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Public version / countries / publication time:
- Incidents, blockers, or human action:

# S10 — Monitor and close the release

**Goal:** Confirm the live release is stable, supported, and operationally owned.

**Inputs:** G6, release stop/mitigation/hotfix thresholds, production monitoring, Play/AdMob/Billing/support data, and exact public version.

## Definition of done

- [ ] Launch is reviewed at approximately 2 hours, 24 hours, 72 hours, and 7 days; low volume is treated as uncertainty, not invented confidence.
- [ ] Startup/core loop, save, purchases/acknowledgements/entitlements, consent, ads/rewards, crashes/ANRs, reviews, and support cases show no release blocker.
- [ ] App-ads.txt is verified and public store/product/privacy/support configuration remains correct.
- [ ] Any incident, remote mitigation, unpublish action, or hotfix is recorded and affected gates were reopened/rerun.
- [ ] Exact public version still matches the approved RC, or all replacement-release checks are complete.
- [ ] Support, alerts, remote switches, hotfix process, signing/upload recovery, source tag, AAB, mapping, and symbols have named owners and safe locations.
- [ ] Predeclared release stop/mitigation/hotfix thresholds are evaluated, with prior-version rollback considered only when one exists; no crash/ANR, purchase/entitlement, save/data, consent/privacy, policy, or production-incident blocker remains.
- [ ] Independent reviewer confirms no material change or production finding has invalidated G0–G6; targeted evidence is repeated only where something changed.
- [ ] Every residual item is explicitly non-blocking, owned, and linked outside this closed release runbook.
- [ ] HUMAN G7 PASS — monitoring and closeout criteria are satisfied for the exact public version.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Public version and monitoring window:
- Non-blocking residual risk / follow-up with owner and link:

Released means the product is live and operationally stable in its intended countries. It does not mean profitable or passive; portfolio experiments and maintenance continue separately.

After HUMAN checks G7 PASS, atomically set Release state to Status FULLY_RELEASED, Last passed gate G7, Active step(s) none, and Next agent/human action(s) none; complete the S10 Result and link the closeout deliverable. A blocker keeps S10 open or reopens the earliest affected gate.

## Current official-source anchors

Revalidate each source in the step where it applies and record retrieval date,
applicable Console state, and conclusion. Prefer current Play Console
requirements and official documentation over copied facts: target API/16 KB in
S3 and S8; account verification/testing/package registration in S3 and S7;
signing/delivery in S3, S5, and S8; declarations in S6/S8; and managed
publishing/first-release controls in S8/S9.

- [Target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
- [16 KB page-size compatibility](https://developer.android.com/guide/practices/page-sizes)
- [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)
- [First release and staged updates](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en)
- [New personal-account testing](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Testing tracks](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)
- [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en)
- [Developer-account device verification](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en)
- [Package registration](https://support.google.com/googleplay/android-developer/answer/16984799?hl=en)
- [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- [Prepare app for review](https://support.google.com/googleplay/android-developer/answer/9859455?hl=en)
- [Billing testing](https://developer.android.com/google/play/billing/test)
- [Pre-launch report](https://support.google.com/googleplay/android-developer/answer/9842757?hl=en)
- [Managed publishing](https://support.google.com/googleplay/android-developer/answer/9859654?hl=en)
- [Halting a release](https://support.google.com/googleplay/android-developer/answer/16285429?hl=en)
- [Unpublishing an app](https://support.google.com/googleplay/android-developer/answer/9859350?hl=en)
- [Android vitals](https://developer.android.com/topic/performance/vitals)
- [AdMob app-ads.txt](https://support.google.com/admob/answer/9363762?hl=en)
