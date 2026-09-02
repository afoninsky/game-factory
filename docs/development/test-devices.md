# Physical test devices

## Android device roles

The default automated game-test device is **Pixel 7a (Google lynx)** running
Android 16 / API 36. It is paired only with the NAS `codex` host for Wireless
debugging and is configured as an always-on, agent-managed target in
`config/test-devices.yaml`. ADB private keys remain host-local and ignored by
Git; they never enter Kubernetes.

Owner-facing prototype handoffs use the **Honor V5 (HONOR MBH-N49)** review
profile. It is an on-demand, agent-managed Wireless Debugging target: the owner
may need to enable Wireless Debugging, but the agent owns discovery, identity
verification, installation, launch, technical smoke, and retained review
evidence. `device install` and `device smoke` use the Pixel; `device review` and
all `device handoff` operations use the HONOR. A repository without a separate
review profile falls back to its default device for compatibility.

The endpoint is a discovery hint and may rotate when Wireless debugging restarts.
The CLI uses the retained identity, attempts mDNS and the configured endpoint,
then verifies the hardware serial, product device, manufacturer, model, and API
level before any ADB mutation. It holds an exclusive per-device lock across each
operation. There is no lease, session command, or owner confirmation. If both
reconnect paths fail, or an endpoint resolves to the wrong hardware, the command
reports a technical failure for the agent to diagnose. Routine endpoint rotation
and reconnect are automatic. If the phone has actually revoked ADB trust and
requires a fresh pairing code, that exceptional access restoration is one
bounded `HUMAN_ASSIST`, not a product decision. Caller-supplied serials,
endpoints, SDK roots, and artifact roots are not production escape hatches.

## Artifact and review commands

```bash
./tool/gf device status
./tool/gf device status review
./tool/gf device install route-puzzle
./tool/gf device smoke route-puzzle
./tool/gf device review route-puzzle
./tool/gf device review route-puzzle \
  --artifact /absolute/path/to/app-debug.apk
```

With no `--artifact`, the CLI builds on Kubernetes. An explicit APK must be the
exact artifact at `.gf/artifacts/<game>/<source-sha>/android/app-debug.apk` with
both its checksum sidecar and content-bound
`app-debug.apk.receipt.json`. That file is a NAS host qualification, written
after the Kubernetes build returns the APK and checksum; it is not represented
as a receipt emitted by `gf-k8s`. The qualification binds the source and
artifact SHA-256, game/package, version name/code, pinned debug certificate,
build-tool revision, and qualification time. Its source SHA must equal the
current deterministic Git-visible snapshot.

Before any ADB install, the NAS verifies the canonical non-symlink path and host
qualification, recomputes the artifact checksum, and independently inspects package,
version, signature validity, signer count, and certificate using the exact
`aapt2` and `apksigner` binaries pinned in `config/test-devices.yaml`. A wrong or
tampered artifact fails before an install, uninstall, or data clear. The
validated bytes are copied without reflinks into a private read-only temporary
snapshot and rehashed; ADB never reads the mutable build-cache path. An
incompatible installed signature also fails without the old automatic-uninstall
fallback, preserving app data.

`review` is the autonomous owner-handoff command; `run` is an alias. It uses
bounded commands to safely wake the phone and attempt to dismiss only a
non-secure keyguard, installs and
launches the verified candidate, then confirms the expected semantic marker,
foreground package, stable process, and fatal-log boundary. It never supplies a
PIN or changes lock settings. A secure keyguard that remains visible fails
closed; if a credential is required, unlocking it is exceptional
`HUMAN_ASSIST`, not a new product decision. Transient launcher/system chrome is collapsed or retried
within bounded checks rather than misclassified as an app crash. `smoke` runs
the same technical checks as a non-retaining diagnostic.

Android UiAutomator is the primary semantic-inspection path. Android 16 can
occasionally return `null root node` device-wide even while the foreground app
is healthy. Only for that exact empty-result condition, a debug build may fall
back to its Flutter VM service and request the traversal-order semantics tree.
The fallback accepts only a PID-scoped, loopback VM URL from bounded app logs,
validates the port, authentication path, and isolate identifier, limits each
local HTTP response to 1 MiB and five seconds, and removes its ephemeral ADB
forward before returning. Foreground-package, process-stability, exact-marker,
and fatal-log checks are unchanged. Retained review evidence records
`source="flutter-vm-service"` and only unique semantics node identifiers; all
semantic text, including the marker, is discarded.

Only after every technical check passes, `review` captures a screenshot, an
application-PID-scoped log bounded to 400 lines and 256 KiB, and the current UI
hierarchy. Visible and accessibility text attributes are redacted from the UI
XML before it leaves the private staging directory. Raw UI XML and the private
APK snapshot are deleted when the command exits. No evidence is written for an
untrusted artifact, mismatched device identity, missing semantic marker, wrong
foreground package, unstable process, invalid PNG, or fatal application log.

The retained files are non-symlink, read-only, content-addressed objects under:

```text
.gf/evidence/<game>/device-review/<artifact-sha>/
```

The command emits `handoff-manifest` and `handoff-manifest-sha256` only after it
has rehashed all three evidence files and stored and revalidated the immutable
schema-bound manifest at:

```text
.gf/evidence/<game>/device-review/<artifact-sha>/manifests/<manifest-sha>.json
```

That manifest binds the game and nonfuture capture time, the verified configured
device identity, exact debug artifact path/source/hash/package/version/signer,
the three evidence kinds/paths/hashes/media types, foreground package, semantic
marker, and `technicalSmokePassed: true`. A later GO/PIVOT/KILL receipt binds
this one manifest rather than asking the owner to repeat technical approvals.

Creating a handoff also installs a persistent active-review guard under
`.gf/device/`. Until the exact GO/PIVOT/KILL receipt and release-state change are
committed, every later install, smoke, or review fails closed. The first
`release decision-record` verifies the still-installed APK byte-for-byte and
retains that proof; after the agent's scoped local commit, an exact replay
consumes the guard without consulting mutable phone state. The only discard path
requires proving pre-decision installed-APK drift and retains an immutable
reason receipt. There is no force-clear escape.

The agent owns routine install, launch, device diagnostics, screenshots, and
technical evidence. The intended product interaction is one owner review of the
independently checked prototype ending in GO/PIVOT/KILL—not a separate approval
for device access, rebuilds, or commands.

## Coverage boundary

The configured Pixel reports a 1080×2400 display, 420 dpi, ARM64, and a 4 KiB
kernel page size. It provides physical input, media/haptic, lifecycle, offline,
installation, and ordinary phone-layout evidence. It cannot provide required
16-KB runtime proof. Check Kubernetes/KVM readiness early with:

```bash
./tool/gf runtime-smoke-16k preflight
```

That command proves only that a ready node with the pinned KVM label advertises
the configured device-plugin resource and that a restricted probe can consume
it read/write; it intentionally fails before any emulator image download when
KVM is unavailable. All three workers carry label
`games-factory.openai.com/kvm=true` and expose the resource. `serenity` is the
preferred worker, while `clarity` and `harmony` provide equivalent KVM failover.
No Games Factory worker taints or Job tolerations are used. The Jobs use host
KVM group `993` with strict supplemental-group merging and never mount the host
device directly. Populate/verify the rebuildable pinned runtime cache once,
then qualify the exact signed candidate:

```bash
./tool/gf runtime-smoke-16k bootstrap
./tool/gf runtime-smoke-16k run route-puzzle \
  --artifact /absolute/path/to/app-release.aab
```

`run` validates the AAB's checksum, signed-build receipt, strict bundle identity,
and committed runtime contract before deriving an ephemeral-install-key universal
APK. The KVM job verifies 16-KB ZIP alignment, `PAGE_SIZE=16384`, foreground
health, the configured semantic path, and fatal logs. It retains the receipt,
derived APK, UI XML/PNG, logs, launch metadata, and runtime result under
`.gf/evidence/<game>/runtime-16k/<aab-sha>/<execution-contract-sha>/`; a matching
PASS is reusable. The execution-contract hash covers the runtime config,
orchestrator, and Kubernetes jobs/scripts. Workload, AVD, and ADB home are
deleted. Only the verified SDK cache PVC persists, never an ADB key.

After closed activation, the release orchestrator may download the exact
Play-generated universal APK and run the same path as delivery diagnostics:

```bash
./tool/gf runtime-smoke-16k run-apk route-puzzle \
  --artifact /absolute/path/to/play-generated/universal.apk
```

That command additionally verifies the plan-bound delivery receipt, source AAB,
package/version, Play app-signing certificate, modern APK signature, x86_64
presence, and 16-KB ZIP alignment. Its distinct evidence lives under
`.gf/evidence/<game>/runtime-16k/play-apk/<apk-sha>/<execution-contract-sha>/`.
Local AAB-derived evidence qualifies the candidate before upload; only the
Play-delivered evidence supports a claimed post-activation diagnostic PASS. It
does not delay tester availability or create an internal-track prerequisite.
