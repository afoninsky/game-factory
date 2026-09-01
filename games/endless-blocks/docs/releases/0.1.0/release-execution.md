---
type: release-runbook
status: historical
template: false
runbook_version: 3
area: work
project: GamesFactory
game: endless-blocks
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

# Endless Blocks 0.1.0 release execution

> [!warning] Terminal historical record
> The owner recorded G1 KILL on 2026-08-31. This release is `STOPPED`; no owner,
> device, production, or publishing action remains. Unchecked S3-and-later
> clauses below preserve the old template and are not current instructions or
> authority. Use the repository workflow and canonical release state for future
> games.

> [!important] Repository release instance
> This is the game/version-specific coordination copy requested for Endless
> Blocks 0.1.0. Git remains authoritative for code, configuration, reproducible
> commands, implementation decisions, and repository evidence.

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

- Release state is authoritative for release coordination only. Do not use it
  to override repository state or current official requirements.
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

## Release state

Fill during S0 and update only when the current interaction changes.

| Field | Value |
|---|---|
| Instance | Endless Blocks 0.1.0 — repository coordination copy |
| Game / release | Endless Blocks / 0.1.0+1 prototype |
| Repository / instructions | [Root agent guide](../../../../../AGENTS.md), [release workflow](../../../../../docs/development/release-workflow.md), and [game README](../../../README.md) |
| Framework / prototype package | Flutter 3.47.2 + Flame 1.38.2 / `dev.gamesfactory.prototype.endless_blocks` |
| Permanent package | none until G1 GO; owner decision required during S3 |
| Status | STOPPED |
| Active step(s) | none |
| Last passed gate | G0 |
| Current goal(s) | none; release stopped at G1 |
| Next agent action(s) | none in this release; conduct the separately requested successor G0 design exercise |
| Next human action(s) | none in this release |
| External wait | none |
| Blocker | Terminal HUMAN G1 KILL: the differentiator does not materially change placement decisions. Sound/haptics evidence is retained for successor design. |
| Working build / commit | installed revised-guide source snapshot `7a33d76d19627d4890799b5d10775dd03d8d8a34c53876b3d0abd38e604cab9c`; debug APK SHA-256 `012c7f7bea3a5236c2c633776ca9afeaa828cb05050a127d8672f461550eeff7` |
| RC identity | none until G5: version code, commit/tag, AAB SHA-256, upload/app-signing certificate references, external-config verification date |
| Updated by / date | Codex / 2026-08-31 |

Allowed Release-state status values: READY, IN_PROGRESS, WAITING_HUMAN, WAITING_EXTERNAL, BLOCKED, STOPPED, FULLY_RELEASED.

## Stable release context

Do not copy implementation details here.

| Context | Value or link |
|---|---|
| Release brief | [Endless Blocks design brief](../../design/brief.md) |
| Player promise and differentiator | Signal Loom selected: clear lines through two marked contract cells within a two-hand window to advance a contract chain |
| MVP and non-goals | [Recommended prototype contract](../../design/brief.md#recommended-prototype-contract) |
| Audience / children path | G0 hypothesis: general casual puzzle players aged 13+, not child-directed; final Play audience decision remains S3 |
| Countries / languages | G0 hypothesis: English-only prototype with Netherlands-first recruitment; production countries/locales remain S3 |
| Supported form factors / orientation | G0 hypothesis: Android API 24+ phones and tablets in portrait; foldable outer/inner layouts included; web/Linux are development surfaces |
| Game monetization contract | Prototype contains no production SDKs. Post-G1 hypothesis: one optional rewarded continue or reroll, automatic interstitials packaged off, and one No Interrupting Ads entitlement; canonical choice remains due before S4 |
| Data / observability / permission contract | Prototype: no account, network, personal data, analytics, ads, or production permissions; only local best score, settings, and safe run snapshot. Production contract is due before S4 |
| External configuration references | None before G1; no external app, product, SDK, or credential state is authorized |
| Release stop / mitigation / hotfix thresholds | Not needed before G5; define before RC freeze, without assuming rollback for a first release |
| Play account / testing path | Polar Thread is documented as verified; live account type, creation date, Dashboard tasks, and testing path must be checked during S3 |
| Human owner | Андрей |
| Non-obvious constraints / accepted risks | No gameplay before G0; current package is disposable and publishing-ineligible; saturated genre requires rules-level and expressive originality |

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

No open items remain in this stopped release.

## Material history

Append only gate passes, invalidations, external decisions, and production incidents.

| Date | Event | Artifact / configuration | Decision or effect |
|---|---|---|---|
| 2026-08-31 | Owner selected prototype direction | [Design brief](../../design/brief.md#option-a--signal-loom-selected) | Signal Loom mechanic and attached visual/UX direction selected; remaining G0 contract approval stays open |
| 2026-08-31 | HUMAN G0 PASS | [Approved design brief](../../design/brief.md) | Signal Loom player/market, scope, validation, monetization, data, and IP hypotheses approved; gameplay implementation may begin |
| 2026-08-31 | Honor V5 outer-display smoke passed | Source snapshot `9fdef42063fe531bd01d0d95b1db156d6da6cfd9be9775f72b394199c43b59e1` | Debug APK installed and cold-launched on Android 16/API 36; foreground/process, semantic readiness, live state updates, narrow-layout rendering, and app-log checks passed. Inner-display evidence remains open. |
| 2026-08-31 | Owner reported first-run comprehension failure | Outer-display prototype observation | G1 remains open: the guide explained contract goals before controls, compact play had no persistent action cue, and rejected placements were silent. A revised onboarding build is required before further behavioral evaluation. |
| 2026-08-31 | Revised guide installed and inspected | Source snapshot `7a33d76d19627d4890799b5d10775dd03d8d8a34c53876b3d0abd38e604cab9c` | Honor V5 outer-display install/cold launch, foreground process, semantic guide copy, persistent play prompt, and visual layout passed. A benign Flutter frame-timestamp clamp caused a smoke-wrapper false positive; the exact classifier case was excluded while other fatal markers remain actionable. Owner comprehension retest is open. |
| 2026-08-31 | Owner observation met approved G1 KILL threshold | Installed revised-guide build on Honor V5 | The loop provides no perceived challenge, meaningful placement decision, or reward; the paired-knot differentiator does not alter play. Device evidence also shows haptic requests suppressed by system settings and system sound effects disabled. HUMAN G1 disposition remains to be explicitly recorded. |
| 2026-08-31 | HUMAN G1 KILL | [G1 observed result](../../design/brief.md#g1-observed-result) | Release stopped before production investment. Owner requested a separate G0 exercise researching at least ten challenge-first, replayable mechanics and presenting the strongest three. |

# S0 — Approve the design and prototype contract

**Goal:** Approve the smallest useful behavioral experiment without creating
durable publishing state before the game loop earns it.

**Inputs:** [[GamesFactory]], the selected-game research/brief, repository, framework, and [[01 Reusable monetization strategy]].

## Definition of done

- [x] This is a game/version-specific copy; Release state and every Stable release context field required for G0 contain no REQUIRED or TEMPLATE values.
- [x] Release brief states the player promise, target player, original differentiator, MVP, non-goals, success/kill criteria, supported devices, and intended countries/languages.
- [x] HUMAN approves the chosen game-design, UX, and visual direction after reviewing concise concept options and trade-offs; the approved direction and references are recorded in the release brief.
- [x] HUMAN approves the prototype scope, success/kill criteria, initial audience/country/monetization hypotheses, and IP/licence assumptions.
- [x] Any Play-account or long-lead-time facts discovered early are recorded, but permanent package/name, Play app creation, package registration, signing, tester recruitment, support/privacy hosting, and app-ads.txt are explicitly deferred until G1 GO.
- [x] No unresolved decision would change prototype architecture, behavioral scope, or validation criteria.
- [x] HUMAN G0 PASS — design and prototype contract are approved.

## Result

- Status: DONE
- Material changes: Opened this repository-owned runbook instance, expanded the game brief with three decision-changing mechanic/visual options and one recommended prototype contract, and recorded the owner's Signal Loom selection.
- Verification / evidence: Inspected the scaffold, game manifest, repository release workflow, and Obsidian sources `Work/GamesFactory/GamesFactory.md`, `02 Clone experiment - candidate ranking.md`, `01 Reusable monetization strategy.md`, and runbook template v3.
- Build or external configuration: S0 is design-only; no build or external mutation was needed. Inspected scaffold commit: `e09264407d61`.
- Decisions, blockers, or human action: Андрей approved Signal Loom and the complete proposed prototype contract and recorded G0 PASS on 2026-08-31. No S0 decision remains open.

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
- Material changes: Replaced the scaffold with plain-Dart deterministic rules and versioned snapshots behind a Flame/Flutter composition; updated the game README and player-facing debug metadata without adding a dependency.
- Verification / evidence: `./tool/gf check endless-blocks` passed formatting, fatal static analysis, and 14 tests. `doctor` verified Flutter 3.47.2, Dart 3.13.2, Android SDK 36.1.0, Linux tools, bundletool 1.18.3, and the healthy Kubernetes runner. The documented API 36/ARM64/16 KB-capable toolchain remains capability evidence only. `release-check` failed before dispatch with the expected isolated-signer guard.
- Build / commit: Source snapshot `7cba040693dca9a497ae32372d3d62930b24e12dc0a6df81f201ffaff1689f29` produced Android debug, web release, and Linux release artifacts. Debug APK SHA-256: `4ea0e65422e8124ac0fc257cd6a272bd371cbdeeb2fb61a27549c339eed968bf`; ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`. Changes remain uncommitted.
- Decisions, blockers, or human action: Chrome is absent from the runner, but the headless web release build succeeds and no browser runtime is required for S1. Production identity, signing, SDKs, and external configuration remain deliberately absent. No S1 blocker remains.

# S2 — Build and validate the playable prototype

**Goal:** Prove the game’s core replay loop before production polish and monetization.

**Inputs:** G0, S1 Result, release brief, and the game-specific validation criteria.

## Definition of done

- [x] Launch → understand objective → play → result → replay works without restarting the app.
- [x] Core rules/generation and reset behavior are reproducible and covered by meaningful automated checks.
- [x] Basic save, offline, pause, background/resume, and safe process-restart behavior do not corrupt a round or result.
- [ ] The identified build is smoke-tested on representative owned devices; the Result names the devices/build and only meaningful coverage gaps.
- [ ] Prototype is observed against the owner-approved comprehension/replay/originality criteria; sample and limitations are recorded.
- [x] HUMAN records GO, PIVOT, or KILL. PIVOT reopens affected work; KILL stops the runbook.
- [ ] HUMAN G1 PASS — the loop is technically sound and behaviorally worth continuing.

## Result

- Status: STOPPED
- Material changes: Implemented Signal Loom's 9×9 placement loop and overlays, then revised onboarding after owner feedback. The guide now demonstrates the two-tap control before line clears and the paired-knot bonus; play keeps a live choose/place prompt, rejected placements show an explicit retry cue, tap placement aligns with drag for odd-sized shapes, and the guide revision reappears once on older saves without discarding gameplay or settings.
- Verification / evidence: `./tool/gf check endless-blocks` passes formatting, fatal static analysis, and 17 tests. The red/green onboarding test renders the explicit control copy, selects a real hand shape through the Flame surface, observes the prompt transition, and places it on the board using bounded frames. Unit coverage verifies rejected-placement feedback and old-save guide migration. Prior deterministic rules, restoration, lifecycle, compact/wide, and replay coverage remains green.
- Build / commit: Revised-guide debug APK SHA-256 `a7900964a1e88fe235e393585840d1e418aecb76ca6b0b38de66f0a3bdbeb284` from source snapshot `10123a21d94e7a3763abeb4a5f2e1735af3530df4730c22a65d3433efbe44e82`; changes remain uncommitted.
- Player evidence and decision: The revised guide and controls are technically operable, but owner observation reports no challenge, meaningful decision, or satisfying reward: play is only clicking shapes onto open cells. The paired-knot differentiator therefore fails the approved decision-impact criterion and directly meets the approved KILL threshold. The feedback toggles are also misleading on this device: Signal Loom haptic requests appear in `dumpsys vibrator_manager` as `ignored_for_settings`, while Honor reports `haptic_feedback_enabled=0`; `sound_effects_enabled=0` suppresses the prototype's system click. HUMAN G1 KILL was confirmed on 2026-08-31; this release stops here and no S3 work is authorized.

# S3 — Commit to production and complete/freeze the production MVP

**Goal:** After prototype GO, make deliberate durable publishing decisions and
turn the validated loop into the smallest complete product.

**Inputs:** G1, release brief, prototype Result, and approved player feedback.

## Definition of done

- [ ] HUMAN confirms that G1 GO authorizes production commitment and durable publishing work; without that authorization this step does not begin.
- [ ] HUMAN approves the permanent public name/package, audience/children path, countries/languages, supported form factors/orientation, canonical monetization direction, price hypothesis, and IP/licence position.
- [ ] Current Play Console evidence records account type/creation date, identity/device verification tasks, package-registration state, applicable closed-testing/production-access path, and owners for long-lead-time work. Tester and public-site work starts when it can shorten the critical path.
- [ ] HUMAN explicitly authorizes or performs Play app and Play App Signing setup. The upload key and credentials are owned/backed up outside Git and Obsidian; only non-secret identifiers and certificate references enter evidence.
- [ ] A fresh checkout can produce a deliberately upload-key-signed release AAB for the permanent package, while release tooling still rejects prototype, unsigned, secret-embedded, or otherwise ineligible configuration.
- [ ] Current target API, 64-bit, and 16 KB requirements are revalidated. The release AAB is inspected, and required generated-APK alignment and 16 KB runtime evidence are captured on an applicable device/emulator rather than inferred from tool versions.
- [ ] Approved onboarding, result/replay flow, pause, settings, help, sound/haptics, and minimal progression are complete.
- [ ] Persistence/migrations, offline behavior, lifecycle, supported screens, accessibility basics, and repeated replay are production-safe.
- [ ] A representative soak/replay session shows no accumulating state, memory, input, heat, or generator problem.
- [ ] Every shipped asset is original or properly licensed; provenance/credits are recorded where needed.
- [ ] Event/data needs are defined at outcome level, and the linked data/observability/permission contract covers intended SDK behavior without unnecessary personal data.
- [ ] HUMAN reviews representative screenshots or a short capture from the actual production MVP and approves its player-facing visual and UX implementation before scope freeze.
- [ ] Independent review finds no placeholder, unapproved feature, or material mismatch with the release brief.
- [ ] G2 PASS — the build matches the approved MVP and its feature scope is frozen.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Build / commit:
- Decisions, blockers, or human action:

# S4 — Integrate monetization and observability

**Goal:** Implement only the formats in the canonical game monetization contract. The product/behavior rules in [[01 Reusable monetization strategy#Product contract]] are the baseline; its architecture/version suggestions are advisory unless adopted by the repository.

**Inputs:** G2, canonical game monetization contract, data/observability/permission contract, external-configuration references, and repository.

## Definition of done

- [ ] Consent controls ad eligibility; denied, unavailable, and offline paths retain complete gameplay.
- [ ] Every approved rewarded placement is optional, communicates the exact reward, fails without cost, and grants at most once; the Result records when no rewarded placement is approved.
- [ ] Approved permanent ad removal covers product unavailability, success, cancellation, pending state, acknowledgement, ownership/restoration, and revocation in local/fake tests; the Result records when the format is not approved.
- [ ] For approved ad removal, owned or unresolved entitlement suppresses every covered automatic/display ad; otherwise the Result records that no such entitlement is in the canonical contract.
- [ ] No ad format absent from the canonical game monetization contract is implemented. If an automatic format is approved, it ships disabled by default and obeys natural boundaries/caps.
- [ ] Analytics, crash reporting, and remote controls match the data/observability/permission contract, including collection/consent defaults and safe behavior when configuration or SDKs fail.
- [ ] Automated failure-path checks and legitimate test-mode smoke tests pass; no live ad is clicked.
- [ ] HUMAN creates or explicitly authorizes external configuration required by the approved formats and confirms it matches the canonical copy and price.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Build / commit and external-config date:
- Decisions, blockers, or human action:

# S5 — Qualify the Play-delivered internal build

**Goal:** Prove the signed game, monetization, and release configuration as delivered through Google Play.

**Inputs:** G2, S4 Result, Play app, signing plan, external-configuration references, and current official requirements.

## Definition of done

- [ ] HUMAN verifies Play App Signing configuration and secure ownership/backup of the upload key outside Git and Obsidian.
- [ ] The exact upload-key-signed AAB, identified by SHA-256, version code, and upload-certificate reference, is uploaded to the internal track. Play-generated APKs signed with the Play app-signing key are installed and complete offline launch, play, result, and replay on representative devices; the Result records both certificate references, track, artifact, and devices.
- [ ] Play-delivered consent and every approved ad/purchase format pass using legitimate test modes/accounts, including pending/acknowledgement, reinstall/restore, already-owned, second-device, and revocation cases where supported.
- [ ] Pre-launch report and release-only configuration are reviewed; no unexplained blocking issue, test ID, debug surface, placeholder, secret, or internal endpoint remains.
- [ ] Play Console technical, compatibility, and pre-review findings for this artifact are resolved; release-artifact requirement evidence from S3 is refreshed if no longer current.
- [ ] Independent reviewer checks critical consent/Billing/reward behavior and the actual SDK/data/permission inventory.
- [ ] G3 PASS — independently reviewed monetized internal build is qualified.

## Result

- Status:
- Material changes:
- Verification / evidence:
- Build / commit and Play configuration:
- Decisions, blockers, or human action:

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
