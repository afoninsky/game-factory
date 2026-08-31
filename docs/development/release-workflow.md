# Game delivery and release workflow

The Obsidian note
`Work/GamesFactory/05 Game release execution runbook template.md` (version 3) is
an adaptable coordination and outcome checklist. It is not a source of truth
for code, commands, policy facts, or workflow ordering and does not dictate
framework-specific ordering. This repository chooses the cheapest evidence path
that preserves its useful safety, human-authority, and release-quality outcomes.

## Current state

The framework/toolchain scaffold and Kubernetes execution path are complete;
the host-side Google/1Password command interface is scaffolded but its referenced
Google credential item has not been provisioned. The Polar Thread Play account
is recorded as verified and its Cloud project exists; no Play apps exist yet.
Google authentication is unnecessary for the debug prototype. The next game
gate remains owner approval of the decision-changing core mechanic in the game
brief. A permanent name/package, Play app, upload key, and monetization SDKs are
deliberately unnecessary for the debug prototype.

The Endless Blocks 0.1.0 runbook instance is a coordination work log and
checklist. Git remains authoritative for code, configuration, tests,
implementation decisions, and reproducible commands. When the generic template
conflicts with verified framework behavior or creates avoidable work, record the
adaptation and preserve the intended outcome rather than mechanically following
its step number.

## Optimized phases

| Phase | Exit evidence |
| --- | --- |
| 0. Toolchain | Pinned CLI/tool versions; checks and Android/web/Linux builds; bounded runtime smoke; no IDE or paid service required |
| 1. Design gate | Owner-approved original mechanic, player promise, prototype scope, non-goals, and behavioral success/kill criteria in the game brief |
| 2. Debug prototype | Deterministic rules; playable launch→result→replay loop; lifecycle/save checks; debug device evidence; behavioral GO/PIVOT/KILL decision |
| 3. Production commitment | Permanent name/package; account/testing path; upload/app-signing direction; signed AAB; artifact and 16 KB runtime evidence |
| 4. Production MVP | Approved UX/visual/audio/accessibility implementation, persistence, representative-device/soak evidence, and scope freeze |
| 5. Product capabilities | Only approved consent, monetization, observability, and remote-safety adapters with fake/failure-path tests |
| 6. Play qualification | Play-delivered APK evidence, truthful store/compliance material, closed-test path, immutable RC identity, and independent review |
| 7. Publish and operate | Exact owner authorization, conservative first-release scope, public smoke, monitoring, and stop/mitigation/hotfix readiness |

This intentionally moves permanent identity, signing, and external configuration
after behavioral validation. It avoids spending owner time or creating durable
Play state for a prototype that may be killed. Static API 36, ARM64, and 16 KB
compatibility can still be checked on debug artifacts early; release and runtime
proof occur at production commitment.

## Fail-closed release interface

```bash
./tool/gf release-check endless-blocks
./tool/gf build endless-blocks android-bundle
./tool/gf inspect-bundle endless-blocks path/to/artifact.aab --release
```

`release-check` and `android-bundle` intentionally fail today, before compilation
or Google API work, because the isolated signer is not implemented before
production commitment. This is not a request for a local key file: do not create
`android/key.properties` or send signing material to the normal runner. Release
builds never fall back to debug signing.

After G1 GO and permanent identity approval, implement the unsigned-compile and
short-lived signer stages in
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md).
The upload keystore and passwords then remain in the approved secret store;
only non-secret package/configuration identifiers and verified certificate
references belong in the repository or release evidence.

## Execution and evidence

- Revalidate time-sensitive Play/Android requirements from current official
  sources when production commitment begins and again at submission. Do not
  hard-code tester, policy, or rollout facts into the CLI.
- Extend `release-check` into a publishing-material dry run only when the first
  listing schema and assets exist; do not scaffold empty release machinery.
- Verify managed publishing and its actual scope before relying on it. A
  version-one plan uses stop/mitigation/hotfix controls and never assumes a prior
  production binary can be restored.
- Record exact commit, version/build number, artifact SHA-256, device/API,
  configuration date, and meaningful logs/screenshots for the applicable gate.
- Keep Git source, agent orchestration, formatting, physical-device ADB, and
  cheap preflights on the NAS. Run dependency resolution, analysis, tests,
  `check`, and all compilation on the Kubernetes runner. Never fall back to NAS
  compilation implicitly; `GF_EXECUTION=local` is a deliberate diagnostic
  exception only.
- Human decisions and external waits are explicit, but agents continue every
  independent in-scope task. Agents do not mutate Play, AdMob, Firebase, product,
  price, declarations, or production state without exact authorization.
