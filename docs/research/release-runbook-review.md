# Release runbook review

Audit date: 2026-08-31
Reviewed source: Obsidian `Work/GamesFactory/05 Game release execution runbook template.md`, version 2; remediation verified in version 3
Repository target: Flutter 3.47.2 + Flame 1.38.2, Android phone/tablet publication

## Outcome

The runbook is a useful release checklist and appropriately keeps publication,
declarations, package choice, and serious risk acceptance with the owner. It is
not authoritative: its sequence mixes product prototyping with release
qualification and would force durable package/signing work before the game loop
has earned production investment. The optimized repository workflow moves that
work after behavioral validation while preserving the release evidence.

There is no framework or compute blocker. Kubernetes is now the default for
dependency work, checks, tests, and compilation, while the NAS retains Git and
physical-device ADB. Starting game-specific gameplay waits only on approval of
the original core mechanic. Permanent package/name, Play account details, and
signing become prerequisites at production commitment, not during the debug
prototype. They are human/external inputs, not compute blockers.

## Policy and technical audit

| Area | Current official position | Template/repository consequence |
| --- | --- | --- |
| Target API | From 31 August 2026, new phone/tablet apps and updates must target Android 16 / API 36. This value changes on Google's annual schedule. [Google Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) | S1's gate is correct. The current debug artifact targets API 36, matching `docs/development/toolchain.md`. Inspect the *release AAB* rather than accepting the configured value, and revalidate the policy for every submission. |
| 64-bit | Play apps must support 64-bit; native apps must include a corresponding 64-bit ABI for each shipped 32-bit ABI. [Android 64-bit requirement](https://developer.android.com/google/play/requirements/64-bit) | Keep this as a release-artifact gate. Flutter contains native libraries. The debug APK contains `arm64-v8a` and `x86_64`, but that is not evidence for the future release AAB or third-party SDKs. |
| 16 KB pages | The live Android guidance says apps targeting API 35+ must support 16 KB pages on 64-bit devices and currently names 1 February 2027 as the point after which incompatible updates cannot be released. AGP 8.5.1+ supplies correct zip packaging, NDK r28+ compiles 16 KB-aligned code by default, but prebuilts still require inspection and runtime testing. [Android 16 KB guidance](https://developer.android.com/guide/practices/page-sizes) | Replace “where applicable” with an explicit pass for this Flutter app: it targets API 36 and contains native libraries. AGP 9.1 and NDK r28 make the toolchain capable, not proven. Require `bundletool dump config` to report `PAGE_ALIGNMENT_16K`, ELF and `zipalign -c -P 16` checks, and a smoke test where `adb shell getconf PAGE_SIZE` is `16384`. The current API 30 Kubernetes smoke is not this evidence. Treat the enforcement date as volatile and revalidate it instead of copying it into durable workflow text. |
| New-personal-account testing | Personal developer accounts created after 13 November 2023 need at least 12 testers continuously opted into a closed test for the preceding 14 days, followed by an application for production access. The access decision is external, not automatic when day 14 ends. [Play testing requirement](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) | The template's conditional treatment is right, but “recorded once” is too weak. Record Console evidence at S0 and refresh it before production access. Recruit testers in S0 and start the qualifying closed test as soon as a qualified Play build and required app setup exist; run its elapsed wait in parallel with S6 where dependencies allow. Do not postpone discovery of this minimum two-week path until S7. |
| Account device verification | New personal accounts must use the Play Console mobile app on a non-rooted physical Android 10+ device before making an app available. This is an account-owner interaction. [Play device verification](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en) | Make this an explicit `HUMAN` prerequisite when the Dashboard shows it, not merely a recorded status. An emulator, Kubernetes, Windows PC, or Mac does not satisfy it. The HONOR MBH-N49 Android 16 phone is an available candidate, but the owner and Console must confirm that it satisfies the account task. |
| Package registration | Effective 30 September 2026, all Play packages must be registered to a verified developer. Google attempts to auto-register Play apps, but the Console must be checked and some packages require manual key proof. [Registering Play package names](https://support.google.com/googleplay/android-developer/answer/16984799?hl=en) | S0 correctly asks for package-registration status, but this source belongs in S0 rather than a generic “revalidate in S5/S6” footer. The current `dev.gamesfactory.prototype.endless_blocks` identifier must never be registered or uploaded. A permanent package and signing direction must be chosen first; release tooling must fail while `publishing_eligible: false` or a prototype identifier remains. |
| AAB and signing | A developer signs the uploaded AAB with the **upload key**. Play generates optimized APKs and signs those delivered APKs with the **app-signing key**. Play App Signing is configured by the account owner; the two certificate identities can differ. [Flutter Android release guide](https://docs.flutter.dev/deployment/android), [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en) | “Exact signed AAB is installed from the internal track” is technically misleading. Say: “the exact uploaded AAB is delivered through the internal track; Play-generated APKs are installed and verified.” Record AAB SHA-256/upload certificate plus the Play app-signing certificate reference. The repository now rejects missing release signing and never falls back to the debug key. |
| First production rollout | Percentage staged rollout is unavailable for the first production release; starting it publishes to all eligible users in the selected countries. [Prepare and roll out](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en), [staged rollouts](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en) | The runbook is correct on percentage rollout. Country scope is the main Play-side blast-radius control for version one. Record that country selection is based on the user's Play country, not physical location. |
| Managed publishing | Managed publishing cannot be used when an app is being published for the first time; Google recommends making it available on a closed track first when it will be used for a product launch. It also does not hold every kind of change. [Managed publishing](https://support.google.com/googleplay/android-developer/answer/9859654?hl=en) | The S9 narrative makes managed publishing sound unconditional. The runbook's earlier closed-track release should normally make it available, but S8 must record that it is actually enabled and which pending changes it covers. If the product has never been published to any track, do not promise this control. |
| First-release mitigation | A fully rolled-out release can sometimes be halted in favor of a prior version, but the first release on a track cannot be halted because no prior version exists. Unpublishing stops discovery by new users; it does not remove the installed app from existing users. [Halting a release](https://support.google.com/googleplay/android-developer/answer/16285429?hl=en), [unpublishing](https://support.google.com/googleplay/android-developer/answer/9859350?hl=en) | Rename version-one “rollback” expectations to **stop/mitigation/hotfix** expectations. Require conservative countries, remote-safe defaults, support readiness, and a hotfix path. Do not imply that Play can roll back the first production binary. |
| Device and Play-delivered testing | Pre-launch reports automatically crawl uploaded artifacts when capacity permits, but games may need a supplied game loop or custom test, purchases are not exercised, and Google does not guarantee all defects will be found. [Pre-launch report](https://support.google.com/googleplay/android-developer/answer/9842757?hl=en), [report limitations](https://support.google.com/googleplay/android-developer/answer/9844487?hl=en) | S2/S5 correctly require representative device testing in addition to Play reports. The HONOR MBH-N49 Android 16 scaffold smoke proves the agent-controlled physical-device path; its 4 KiB page size does not prove 16 KiB compatibility. Before G3/G5, cover the minimum supported API, a 16 KiB environment, and representative physical devices with a deterministic scripted game path. |

## Durable gates versus release-time facts

Keep these as durable gates: immutable package selection before first upload;
monotonic version code; upload/app-signing key separation; signed release AAB;
artifact hash and certificate identity; 64-bit and 16 KB artifact/runtime proof;
Play-delivered smoke; truthful SDK/data/permission inventory; representative
device evidence; explicit owner publication; and no secrets in Git or Obsidian.

Revalidate these against Play Console and the linked official source at the
step where they matter: target API number and deadline; 16 KB enforcement text;
account verification tasks; tester count/duration and production-access path;
package registration status; current declarations; review findings; managed
publishing availability; and rollout controls. The footer's blanket “revalidate
in S5/S6” should instead route sources to S0, S1, S5, S6, and S8/S9.

## Tooling and workflow disposition

1. **Done now:** `./tool/gf build <game> android` compiles on Kubernetes and
   checksum-returns the debug artifact; `release-check` and `android-bundle`
   stop at the intentionally unimplemented isolated-signer boundary. They do
   not accept `android/key.properties`, an upload key, or debug-signing fallback.
2. **Partly done now:** Google's `bundletool` 1.18.3 is pinned, and
   `inspect-bundle` emits package/version/SDK/ABI/hash/upload-certificate and
   bundle/ELF 16 KB evidence. Generated-APK ZIP alignment and 16 KB runtime
   proof remain production-commitment work after the permanent identity and
   upload key exist.
3. **Scaffold path done; extend with the real loop:** `./tool/gf device smoke`
   builds in Kubernetes, installs/launches on the default physical phone, and
   verifies semantic/fatal-log evidence. Add the bounded deterministic gameplay
   path and lifecycle assertions when the mechanic exists. The persistent
   runner handles dependency work, analysis, tests, and Android/web/Linux
   compilation; the NAS keeps source, formatting, cheap preflights, and ADB.
4. **Started now, complete in S6:** `release-check` is currently a terminal,
   non-mutating guard until the ADR 0002 isolated signer exists. At production
   commitment, extend it with permanent package/version checks and then into a
   publishing-material dry run when the first listing schema/assets exist. Keep
   the first Console release human-driven; add a least-privilege service account
   only after the workflow is proven and the owner explicitly authorizes
   uploads.
5. **Runbook clarification completed in v3:** the closed-test clock is an
   external wait that can overlap eligible store/compliance work. S6 and S7 may
   proceed concurrently after their actual prerequisites while retaining
   independent Results.
6. **Adopt at production commitment:** add a release-time policy snapshot containing source URL, retrieval date,
   applicable Console status, and conclusion. Do not turn volatile policy dates
   into hard-coded repository truth.

Defer production keystore generation, Play app creation, AdMob/Firebase/Billing
configuration, and upload automation until the permanent package, signing
direction, and release contract are approved.

## Owner answers needed before a Play release

1. Is the Play account **personal or organization**, when was it created, and
   which identity/device/testing tasks currently appear on its Dashboard?
2. Does the Play Console accept the available HONOR MBH-N49 Android 16 phone for
   any account-device-verification task, and is it confirmed non-rooted?
3. What permanent public game name and Android package should be reserved?
   Until chosen, Play app creation, package registration, production signing,
   and the signed release AAB remain intentionally gated.

## Template remediation completed

The owner authorized the Obsidian master update. Version 3 now:

- replaces “exact signed AAB is installed” with Play-generated APK delivery and
  record both upload- and app-signing certificate identities;
- distinguishes version-one stop/mitigation/hotfix thresholds from rollback,
  because the first release on a track has no prior binary to restore;
- makes managed publishing a verified S8 capability rather than an assumed
  version-one control;
- refreshes account/testing applicability before production instead of recording
  it only once, and allow the closed-test elapsed wait to overlap eligible S6
  work;
- distinguishes `BLOCKED` from `WAITING_HUMAN`/`WAITING_EXTERNAL` using the
  owner's compute-blocker terminology.
