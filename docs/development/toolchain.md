# Development toolchain

## Pinned baseline

| Tool | Version |
| --- | --- |
| Flutter | 3.47.2 stable |
| Dart | 3.13.2, bundled with Flutter |
| Flame | 1.38.2 |
| `flame_test` | 2.3.1 |
| Java | 21 |
| Android compile/target SDK | 36 |
| Android minimum SDK | 24 |
| Android NDK | 28.2.13676358 |
| Android Build Tools | 36.0.0 (AGP default) and 36.1.0 |
| Android CMake | 3.22.1 |
| `bundletool` | 1.18.3 |
| 16-KB emulator | API 35 `google_apis_ps16k` x86_64 revision 5; emulator 37.1.11; platform-tools 37.0.1 |
| Bundle/publishing inspection helpers | jq 1.7, Python 3 (standard-library CSV parser and review digests), GNU readelf 2.44, sha256sum 9.7, unzip 6.00, JDK keytool |

The current host installs Flutter under
`~/.local/share/flutter/3.47.2` and exposes `flutter` and `dart` through
`~/.local/bin`. The Android SDK is `/opt/android-sdk`. These paths are host
details; the committed version pins and repository commands are authoritative.
The official standalone `bundletool` JAR is installed on this host under
`~/.local/share/bundletool/1.18.3` and exposed through `~/.local/bin`. Its
release-asset SHA-256 is
`a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`.
Fresh hosts must install the version in `.bundletool-version` from Google's
official `google/bundletool` release before `doctor` will pass. The inspection
helpers in the table are ordinary host packages; `doctor` reports a precise
missing-command error rather than requiring an IDE.

## Agent workflow

```bash
./tool/gf runner status
./tool/gf doctor
./tool/gf game create <slug> --title "Game Name"
./tool/gf release init <slug>
./tool/gf deps
./tool/gf tooling-test
./tool/gf check-game <game>
./tool/gf check <game>
./tool/gf capability-inventory <slug>
./tool/gf verify <slug> --profile prototype \
  --review /absolute/path/to/independent-prototype-assessment.json
./tool/gf build <slug> android
./tool/gf device review <slug>
./tool/gf runtime-smoke-16k preflight
./tool/gf browser start
./tool/gf browser probe
./tool/gf release doctor <slug> --profile closed-test
./tool/gf release status <slug>
./tool/gf verify <slug> --profile candidate \
  --review /absolute/path/to/independent-candidate-assessment.json
./tool/gf release advance <slug> --until closed-testing
```

`check-game` is the focused source, manifest, dependency, formatting, analysis,
and game-test path used by prototype verification and routine iteration. It
does not run unrelated release, signer, Google, device, or runtime fixtures.
`check` is the canonical comprehensive exact-source check used once per release
candidate, not the accepted-game handoff by itself. It first runs every offline
shell/tooling suite on the NAS, including release, signer, Google, scaffold,
device, and runtime tests, then dispatches manifest/lockfile validation,
formatting, static analysis, and game tests to Kubernetes. `tooling-test` runs
only the first half for a focused tooling diagnostic. Android is the required
product and release target. Android or shared gameplay, rendering, framework,
and packaging changes also need the Android `build` command. A same-source web
build and private preview are required for early concept/feedback validation
when the interaction is browser-representable, but are not Android
release-qualification gates. Linux builds remain optional portability
diagnostics. A web-only failure blocks Android delivery only when it exposes a
shared-code defect or leaves a required preview outcome unproved.

The host Android debug-build command routes compilation through Kubernetes.
After the APK and checksum return, the NAS independently inspects them and writes
a content-bound host qualification. The record is attributed to
`gf-device-host`, not `gf-k8s`; physical-device commands revalidate that exact
APK and qualification before allowing ADB installation.

`game create` produces the smallest deterministic Flutter/Flame prototype
capsule for Android and web from one source and adds it to the Dart workspace.
It derives the proposed public name, publisher-prefix package, and capability
profile but keeps the game publishing-ineligible; those proposals grant no
external authority. It does not resolve dependencies, provision a credential,
contact an external service, or implement a game mechanic. Complete the brief,
run `release init` to create the inactive schema-v2 contract, and record the
core-design decision. Only an approved design receipt makes the proposal
implementation-ready. Then use `deps` and the prototype verification profile.

`verify` is a fail-closed, non-publishing readiness composition:

- `prototype` runs the selected game's manifest, dependency, formatting,
  analysis, and tests through `check-game`;
- `candidate` first requires a committed semantic runtime scenario, then runs
  the full canonical `check` and adds committed, snapshot-bound release authority, signer
  infrastructure plus configured-credential readability/identity, and the KVM
  preflight; and
- `closed-test` adds the complete release doctor for account, Play, tester, and
  factory readiness, but deliberately remains resumable when an immutable
  candidate is already on Play and unrelated source is dirty.

Each profile attempts every independent read-only check after its cheap input
prerequisites pass, reports all failures and relevant warnings together, then
exits nonzero if any required check failed.
This avoids serial fix-and-rerun discovery without turning readiness checks into
product mutations.

These profiles do not build, install, sign, upload, or prove artifact/device
behavior. Candidate qualification still needs the immutable build/inspection and
runtime evidence described below.

`deps`, analysis, tests, `check`, and builds execute on Kubernetes. `deps`
returns an updated workspace lockfile only when the source dependency manifests
did not change during the command. Formatting and cheap release preflights stay
on the NAS. The table above is the reproducible runner contract; see
`remote-execution.md` for source-transfer and cache behavior.

The Kubernetes Flutter SDK is mounted read-only. Platform builds use a
disposable workspace-local SDK view with a writable copy of only Flutter's
included Gradle plugin; recursive Flutter invocations still resolve to the
pinned immutable launcher. The Linux runtime overlay includes both GTK
development links and their versioned runtime targets. Do not make the SDK or
Android SDK writable to work around build failures.

Do not install standalone Dart: Flutter supplies the compatible SDK. Android
Studio is optional and must never become part of the required workflow.

## Accounts and credentials

Local development, tests, emulators, and debug builds need no Flutter, Flame,
Google, or paid-service account.

The owner has the verified personal Google Play developer account **Polar
Thread** and Google Cloud project `polar-thread`. Non-secret identifiers,
the 1Password boundary, one-time setup, supported API operations, and release
safeguards are recorded in [Google platform access](google-platform.md). Recheck
transient account and policy state through the closed-test release doctor and
again before production.
Account state does not block local framework work. A new scaffold proposes a
publisher-prefix application ID, public name, and smallest capability profile
but remains publishing-ineligible with an inactive contract. Across the two
planned `HUMAN_DECISION` interactions, the design and prototype-GO receipts bind
these non-secret facts before the first uploadable release:

1. permanent Android application ID and public game name;
2. audience/children path, free/paid posture, markets/locales, and the smallest
   truthful capability profile; and
3. autonomous authorization through `CLOSED_TEST_STARTED`, with explicit
   prohibitions on production and scope expansion.

After prototype GO, the agent creates the matching Play app and applicable
configuration under that standing contract through the authenticated browser
when the Publisher API lacks the operation. The owner supplies `HUMAN_ASSIST`
only for an actual authentication challenge; product values are not decided
again. AdMob, UMP, Firebase,
Billing, analytics, or another vendor service is created only when its capability
was explicitly approved—not as default release scaffolding.

If Play reports a new-personal-account device-verification task, the owner must
complete it in the Play Console mobile app on a non-rooted physical Android 10+
device. An emulator or remote desktop host does not satisfy that account step.
Whether the account also needs the current closed-test path is confirmed from
the Console by the release doctor, never inferred from this document. Device
verification is `HUMAN_ASSIST`; tester participation, elapsed requirements, and
Play review are `WAIT_EXTERNAL`.

Keep the upload keystore and passwords in 1Password beside the Google
automation credential—not Git, Obsidian, chat, or Kubernetes source snapshots.
The host-side `./tool/gf google` interface obtains short-lived OAuth tokens from
that credential and applies the documented least-privilege, release-contract,
and exact-candidate gates. Provider configuration files must still be reviewed
before commit; a file being downloadable from a console does not make it a
secret, but it also does not make every field safe to publish.

`./tool/gf signer credential-doctor <game>` reads the configured keystore,
password, alias, and certificate attachments into NAS tmpfs, verifies that the
keystore and public certificate match the committed fingerprint, and removes the
temporary files. It performs no credential mutation; the closed-test doctor runs
this proof before candidate work.

`./tool/gf signer provision <game>` is the idempotent agent-owned remediation
when that doctor reports signing as `AUTO_PENDING`. Under the active contract it
creates or reuses the one canonical 1Password item, verifies every attachment,
retains the public identity receipt, and atomically writes the matching
non-secret references, certificate fingerprint/expiry, and
`release_signing_configured: true` to `game.yaml`. The agent commits that coherent
update before independent candidate review; no owner transcribes references or
confirms the same signing choice again.

The generated publisher-prefix identity is only a local proposal: never upload
it while `publishing_eligible: false` or the release contract is inactive.
`release init` creates the complete inactive state before the design decision;
the integrated prototype is built under that same proposed package so the owner
does not review one identity and release another. Prototype GO approves and
activates the exact identity/profile before Play registration or signing, then
the agent proves the signed AAB and current Android artifact requirements.
Games declaring the `local_only_no_sdk` profile exclude AdMob, Billing,
Firebase, accounts, network services, and analytics from their approved
contract.

`./tool/gf release-check <game>` and
`./tool/gf build <game> android-bundle` are enabled only for a committed active
release contract and matching immutable snapshot. The latter compiles an
explicit unsigned release in the normal runner, creates an exact content-addressed
signing request, signs it in the isolated memory-only Job, and retains the
inspected signed AAB plus immutable signing/build receipts. The request is
validated before 1Password or Kubernetes access. Signing uses a private
request-hash-verified input copy; exact replay proves the fixed signer Job absent
before reusing the verified result without 1Password or a new workload. Both commands fail
closed while the worktree/contract is uncommitted or a game lacks complete
secret-store/public-certificate references. `android/key.properties` remains
unsupported.

[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md)
defines the two-stage unsigned compile and isolated signing job. Release
variants never fall back to the debug key. For a signed artifact,
`./tool/gf inspect-bundle <game> <aab-path>` verifies manifest identity/version,
ARM64 presence, bundle 16 KB configuration, ELF LOAD alignment, artifact
SHA-256, and upload-certificate identity without uploading.

After prototype GO commits the contract, run the doctor early. Once its reported
assistance and agent work are resolved, the preferred path resumes through one
orchestrated command:

```bash
./tool/gf release doctor <game> --profile closed-test
./tool/gf release advance <game> --until closed-testing
```

The explicit audit/recovery path exposes the same immutable boundaries:

```bash
./tool/gf release snapshot <game>
./tool/gf build <game> android-bundle
./tool/gf runtime-smoke-16k run <game> \
  --artifact /absolute/path/to/app-release.aab
./tool/gf release plan <game> --track closed \
  --artifact /absolute/path/to/app-release.aab
```

An unchanged owner-approved catalogue candidate uses the narrower execution
path instead:

```bash
./tool/gf catalogue publish-candidate <game> --json
```

It does not rerun the release doctor, candidate review, broad checks,
screenshots, or device/browser work. It validates catalogue access first, probes only
infrastructure required for missing artifacts, reuses content-addressed
outputs, and runs missing AAB/APK/web builds concurrently. It never calls
Google Play. Its retained journal reports reused/executed phases and timings;
catalogue readback must report `playEligible: true` and an enabled publication
action.

The doctor proves factory, account, tester, and KVM readiness early. The snapshot
requires clean committed source and retains its archive/manifest; full runtime
smoke binds retained PASS evidence to the exact AAB and runtime contract; the
plan binds those to the version, retained receipt with upload-certificate
evidence, release contract, track, and tester group. Routine Kubernetes builds
may still use a deterministic dirty Git-visible snapshot, but such a transient
snapshot is never an uploadable release candidate.

The direct closed plan is the required target interface and the implemented
normal path. Internal-track operations remain explicit diagnostics for a
concrete Play-delivery question; they are not a default prerequisite.

## Host notes

- The primary VM runs on a CPU-limited NAS. It owns source, agents, formatting,
  device ADB, and cheap inspections; it does not perform routine compilation or
  test execution.
- Linux graphical tests and builds use the cluster's Xvfb/GTK toolchain.
- Android emulator work remains a separate KVM-capable cluster workload; it is
  not embedded in the compilation runner. `runtime-smoke-16k preflight` proves
  KVM placement before image work; `bootstrap` verifies the rebuildable pinned
  cache, and `run` records exact candidate evidence.
- iOS/macOS artifacts require macOS with Xcode. Windows desktop artifacts
  require Windows.

## Remote compute

The configured Kubernetes cluster has three AMD64 Ryzen nodes with 12 CPU
threads and about 16 GB RAM each. A persistent, resource-bounded Games Factory
runner now performs the demanding repository commands. Source is streamed from
the current Git-visible NAS worktree, so an unborn branch or uncommitted change
is still represented exactly for development; the cluster does not require a
Git remote. Release candidates are different: `release snapshot` requires a
clean commit and retains immutable source evidence before an artifact can enter
a release plan.

Earlier runtime evidence used Google's official no-metrics Android 30
emulator container on that node. The cached image booted in about 30 seconds;
the prototype APK installed successfully, cold-launched in about two seconds,
rendered the expected screen, and produced no Android or Dart fatal markers.
It confirmed `minSdk=24`, `targetSdk=36`, and version `0.1.0`. The older image
did emit one non-fatal Impeller pipeline-link warning while still rendering
correctly, so it is a smoke surface, not API 36 or renderer certification.

The reusable 16-KB path begins with `./tool/gf runtime-smoke-16k preflight`,
which fails fast unless the selected ready Kubernetes node exposes functional
KVM. It is a readiness probe, not runtime evidence. `runtime-smoke-16k bootstrap`
populates and verifies the pinned cache. `runtime-smoke-16k run <game> --artifact
<absolute-aab>` validates the signed receipt and exact AAB, then records 16-KB
ZIP alignment, `PAGE_SIZE=16384`, install, foreground/semantic path, UI, launch,
and fatal-log evidence. Evidence is reusable only for the same AAB SHA-256 and
committed execution-contract SHA, which covers the runtime config, orchestrator,
and workload jobs/scripts.

After closed activation, `runtime-smoke-16k run-apk <game> --artifact
<play-generated-apk>` validates the plan-bound download receipt, source AAB,
package/version, Play app-signing certificate, APK signature/ABI/alignment, and
then repeats the same semantic runtime proof. This is delivery diagnostics, not
a gate before testers receive the release; generated-APK metadata alone is not
sufficient when the diagnostic is claimed as a runtime PASS.

Do not preserve ADB private keys in Kubernetes. Remote emulator jobs must use
ephemeral ADB identity and clean it up with the job. The configured physical
Android device is controlled only from the NAS. Future Apple builds belong on
the MacBook; Windows
desktop builds belong on the gaming PC. Neither remote host is needed for the
current Android development path. Same-source web compilation remains required
for browser-representable concept and early-feedback outcomes, while Linux
compilation is an optional diagnostic. Both run on Kubernetes when invoked.
