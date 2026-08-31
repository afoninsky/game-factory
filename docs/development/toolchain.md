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
| Bundle inspection helpers | jq 1.7, GNU readelf 2.44, sha256sum 9.7, unzip 6.00, JDK keytool |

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
./tool/gf deps
./tool/gf check
./tool/gf build endless-blocks android
./tool/gf device smoke endless-blocks
```

`check` verifies formatting, static analysis, and tests. Platform changes also
need the corresponding `build` command. Web and Linux builds prove source
portability; Android remains the first publication target.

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
transient account and policy state in the Console at production commitment.
Account state does not block local framework work. Before the first uploadable
release, the owner must make these non-secret decisions:

1. choose the permanent Android application ID and public game name, then
   record them in the game capsule and native manifests;
2. create a Play Console app entry matching that permanent application ID;
3. when their adapters are implemented, create the AdMob, UMP, and Firebase
   app configuration and record non-secret identifiers in repository-owned
   configuration.

If Play reports a new-personal-account device-verification task, the owner must
complete it in the Play Console mobile app on a non-rooted physical Android 10+
device. An emulator or remote desktop host does not satisfy that account step.
Whether the account also needs the current closed-test path is confirmed from
the Console at production commitment, never inferred from this document.

Keep the upload keystore and passwords in 1Password beside the Google
automation credential—not Git, Obsidian, chat, or Kubernetes source snapshots.
The host-side `./tool/gf google` interface obtains short-lived OAuth tokens from
that credential and applies the documented least-privilege and exact-release
gates. Provider configuration files must still be reviewed before commit; a
file being downloadable from a console does not make it a secret, but it also
does not make every field safe to publish.

The prototype identifier is deliberately temporary and publishing-ineligible.
Never upload it to Play. It is valid for the low-cost debug prototype. After the
behavioral gate passes, production commitment approves the permanent identity,
then proves the signed AAB and current Android artifact requirements. AdMob,
Billing, and Firebase remain post-MVP integrations and must not be added
speculatively.

`./tool/gf release-check endless-blocks` and
`./tool/gf build endless-blocks android-bundle` are expected to fail before
cluster dispatch during prototyping. The isolated signer is deliberately not
implemented before owner-approved production commitment and permanent identity;
`android/key.properties` is neither expected nor supported. Do not try to
unblock the commands by exposing signing material to Gradle or the normal
runner.

[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md)
defines the later two-stage unsigned compile and isolated signing job. Release
variants never fall back to the debug key. For a signed artifact,
`./tool/gf inspect-bundle <game> <aab-path>` verifies manifest identity/version,
ARM64 presence, bundle 16 KB configuration, ELF LOAD alignment, artifact
SHA-256, and upload-certificate identity without uploading.

## Host notes

- The primary VM runs on a CPU-limited NAS. It owns source, agents, formatting,
  device ADB, and cheap inspections; it does not perform routine compilation or
  test execution.
- Linux graphical tests and builds use the cluster's Xvfb/GTK toolchain.
- Android emulator work remains a separate KVM-capable cluster workload; it is
  not embedded in the compilation runner.
- iOS/macOS artifacts require macOS with Xcode. Windows desktop artifacts
  require Windows.

## Remote compute

The configured Kubernetes cluster has three AMD64 Ryzen nodes with 12 CPU
threads and about 16 GB RAM each. A persistent, resource-bounded Games Factory
runner now performs the demanding repository commands. Source is streamed from
the current Git-visible NAS worktree, so an unborn branch or uncommitted change
is still represented exactly; the cluster does not require a Git remote.

Earlier runtime evidence used Google's official no-metrics Android 30
emulator container on that node. The cached image booted in about 30 seconds;
the prototype APK installed successfully, cold-launched in about two seconds,
rendered the expected screen, and produced no Android or Dart fatal markers.
It confirmed `minSdk=24`, `targetSdk=36`, and version `0.1.0`. The older image
did emit one non-fatal Impeller pipeline-link warning while still rendering
correctly, so it is a smoke surface, not API 36 or renderer certification.

Do not preserve ADB private keys in Kubernetes. Remote emulator jobs must use
ephemeral ADB identity and clean it up with the job. The paired Honor V5 is
controlled only from the NAS. Future Apple builds belong on the MacBook; Windows
desktop builds belong on the gaming PC. Neither remote host is needed for the
current Android/web/Linux development path.
