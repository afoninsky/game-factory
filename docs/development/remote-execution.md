# Kubernetes execution

## Boundary

The NAS is the source and orchestration host. Kubernetes is the mandatory
execution host for dependency resolution, static analysis, tests, `check`, and
all invoked compilation. Android is the only required build and release target.
Web compilation from the same Flutter/Flame source is required for early
concept/feedback validation when the interaction is browser-representable, but
is not an Android release-qualification gate. Linux compilation remains an
optional diagnostic. Physical-device ADB remains on the NAS so wireless-
debugging credentials never enter the cluster.

`./tool/gf` performs the routing. There is no local override or automatic local
fallback: runner failure is a command failure. Cheap host-only manifest,
artifact-inspection, orchestration, and tooling diagnostics remain explicit
commands; dependency, analysis, test, `check`, and compilation paths cannot be
redirected to the NAS with an environment variable.

## Runner lifecycle

```bash
./tool/gf runner apply
./tool/gf runner status
```

The committed runner pool is a three-replica StatefulSet, spread one Pod per
Ryzen worker. Every Pod owns a 30 GiB RWO Longhorn volume containing its pinned
Flutter toolchain plus Pub and Gradle caches, a bounded 20 GiB disposable
workspace, and a bounded 2 GiB `/tmp`. The NAS leases one ready Pod per command
through a mutex stored under the repository's shared Git directory. Separate
worktrees therefore run simultaneously on separate Pods; commands queue only
when all three isolated workers are occupied. A process cannot see another
game's source, workspace, mutable home, dependency cache, or temporary files.
Cancellation releases only its Pod lease and cleans only its unique run.

Each bootstrap init container receives the established Android debug keystore
from the cluster-local `games-factory-runner-debug-keystore` Secret and copies
it into that runner's private cache. The normal runner container does not mount
the Secret. `runner apply` fails when the Secret is absent, and `runner status`
verifies every Pod's public certificate against `config/test-devices.yaml`.
This preserves device-install identity across runner-PVC replacement without
mixing the debug credential with production signing material.

Android emulator qualification is a separate Kubernetes/KVM workload, never a
NAS fallback. Before a closed-test candidate depends on it, run
`./tool/gf runtime-smoke-16k preflight`; the command requires a ready node with
the pinned KVM label and allocatable device-plugin resource, requests that
resource from a short-lived restricted probe workload, deletes the probe, and
fails before any emulator download when virtualization is unavailable. The
full candidate check uses `./tool/gf runtime-smoke-16k run <game> --artifact
<absolute-aab>` with the pinned 16-KB emulator profile and records `adb shell
getconf PAGE_SIZE` as `16384`. `runtime-smoke-16k bootstrap` populates and
checksum-verifies the rebuildable SDK/system-image PVC so downloads are not
repeated per game; emulator data and ADB identity remain ephemeral.
After closed activation, optional `runtime-smoke-16k run-apk <game> --artifact
<play-generated-apk>` diagnostics repeat the semantic path against the exact APK
delivered by Play and prove its distinct app-signing identity. This is not a
pre-activation gate or a reason to route the candidate through internal testing.

KVM probe/smoke containers run as UID/GID 10001, receive only the pinned
supplemental KVM device group `993` from `config/runtime-16k.json`, use strict
supplemental-group merging, drop every Linux capability, prohibit privilege
escalation, use RuntimeDefault seccomp and a read-only root, and explicitly set
`privileged: false`. Runtime Jobs request the pinned
`devices.kubevirt.io/kvm` extended resource in both requests and limits; the
policy validator rejects direct `/dev/kvm` hostPath mounts, and the namespace
enforces the Restricted Pod Security profile.

The cluster contract labels all three capable workers
`games-factory.openai.com/kvm=true` and exposes the same resource on each.
The KVM probe and smoke Jobs prefer `serenity`, while `clarity` and `harmony`
provide equivalent failover. The workers have no Games Factory taint and the
Jobs declare no tolerations. Cluster configuration in the Kubernetes
infrastructure repository deploys the maintained
`squat/generic-device-plugin` provider with an immutable amd64 digest and grants
the Jobs read/write device allocation via the device-plugin API. The archived
standalone KubeVirt KVM plugin is not used.
Preflight fails immediately when no labeled node reports the resource, or when
the non-privileged probe cannot open the allocated device, rather than
scheduling a broader, privileged, hostPath, or software-emulated fallback.

The runner downloads the official Flutter 3.47.2 archive and verifies its
SHA-256 before use. The public host image is pinned by amd64 digest; Android SDK,
NDK, CMake, Java, the complete GTK link/runtime closure, and bundletool are
verified during bootstrap. The main container runs as UID/GID 10001 with a
read-only root and toolchain, no Linux capabilities, no privilege escalation,
and no Kubernetes service-account token. Network policy denies ingress and
private-LAN egress while allowing cluster DNS and public HTTP/HTTPS required for
dependency resolution. It needs no registry, Google, Flutter, Flame, or
paid-service credential. The PVC contains only rebuildable toolchains and
caches.

Flutter's Android plugin is an included Gradle build and therefore requires a
writable build directory; platform backends can also invoke the Flutter
launcher recursively. For each platform build, `./tool/gf` creates a disposable
SDK view in the source workspace: almost everything is a symlink to the pinned
read-only SDK, while only `flutter_tools/gradle` is copied writable. The view is
removed when the build exits. This is a build-output seam, not a mutable SDK or
an alternate version.

## Source and artifacts

Each invocation creates a deterministic tar snapshot from Git-visible tracked,
modified, staged, and non-ignored untracked files. `.git`, ignored build output,
local credentials, and caches are excluded. A credential-like filename denylist
fails before upload. Both sides verify the source archive checksum.

That flexible snapshot is appropriate for development, not a releasable
candidate. `./tool/gf release snapshot <game>` refuses a dirty worktree, binds a
clean commit, and retains the content-addressed source archive and manifest under
`.gf/releases/<slug>/<versionCode>/`. Candidate planning then binds that source
to the runner's deterministic source hash and signed build receipt, retains the
exact AAB content-addressed beside the release evidence, and requires a retained
PASS from the same artifact SHA-256 and committed 16-KB execution-contract SHA. It
then binds version, upload-certificate evidence, contract, track, and tester
group. Release apply/advance revalidate the immutable plan and fail on source,
artifact, runtime evidence, contract, or external-state drift. Never upload a
candidate that can be reproduced only from a deleted Git-visible worktree
tarball.

Within its privately leased Pod, the command runs in a unique disposable
directory. Build output is copied back
only after a checksum-verified transfer, under:

```text
.gf/artifacts/<game>/<source-sha>/<platform>/
```

`.gf/` is ignored by Git. After `gf-k8s` transfers the debug APK and checksum,
NAS-side `tool/gf` independently inspects those bytes and writes an exact host
qualification binding source/artifact SHA-256, package, version, pinned debug
signer certificate, build-tool revision, and qualification time. The
qualification truthfully identifies `gf-device-host` as its producer; it does
not claim that `gf-k8s` emitted the JSON record.
`./tool/gf device install` accepts only that current-source canonical artifact
and independently re-inspects it with pinned NAS `aapt2`/`apksigner` before ADB.
Qualification drift, checksum drift, identity mismatch, symlinks, or custom-root escape
fail before a device mutation. Local run logs under `.gf/runs/` identify the Pod,
invocation, and source checksum when a remote command fails.

For a web preview, `./tool/gf preview <game>` accepts only the returned,
checksum-verified web archive, extracts its `build/web` tree into
content-addressed host storage, and serves that tree from the managed private
Docker adapter. The preview receipt binds both the runner archive and the
game-specific product-source fingerprint. It is required evidence for a
browser-representable preview/feedback outcome, not an alternate implementation
or an Android candidate-qualification result.

Each worker cache is rebuildable Longhorn state rather than source or release data.
Source stays on the NAS and returned artifacts stay local; loss of the runner
or cache costs rebuild time, not repository or release history. Immutable
release source/artifact manifests are NAS release evidence and must outlive the
disposable runner workspace.

The 16-KB runtime uses content/run-bound Job names and content-addressed program
ConfigMaps, so one worktree never deletes or replaces another's workload. Its
v2 Longhorn cache is RWX: bootstrap is the only idempotent cache mutation and
uses an advisory lock; completed smoke Jobs mount the verified cache read-only
and can spread across all three KVM workers. Full 16-KB receipts, the
ephemeral-install-key universal APK, UI captures,
launch metadata, runtime result, and reviewed logs are retained under
`.gf/evidence/<game>/runtime-16k/<aab-sha>/<execution-contract-sha>/`. The workload,
AVD, and ADB home are deleted after the run. Only checksum-verified rebuildable
SDK cache content remains on the PVC; no ADB private key persists there.
Equivalent Play-delivered evidence is separate under
`.gf/evidence/<game>/runtime-16k/play-apk/<apk-sha>/<execution-contract-sha>/`;
metadata or certificate inspection alone is not runtime qualification.

## Release-signing boundary

The normal runner never receives an upload keystore, password, signing
properties file, or Play credential; its source denylist and PVC boundary stay
in force. `./tool/gf release-check` and `./tool/gf build <game> android-bundle`
fail on the NAS before remote dispatch until the isolated signer passes, the
active release contract authorizes signing, and complete
secret-store/public-certificate references are present. For an authorized game,
only the unsigned compile runs in the normal runner; the host then streams the
artifact and tmpfs-only signing material into the isolated memory-only signer.
Before credentials or cluster access, a content-addressed request must match the
active contract, current immutable snapshot, exact runner AAB/checksum, package,
version, capability profile, and output path. A content-addressed signing receipt
and byte-for-byte non-signature payload comparison bind the result. The signer
copies the request-bound input into a private read-only staging directory and
hash-checks the original, copy, and Pod transfer around signing. Exact replay
does not access 1Password or start a signer workload; it contacts Kubernetes only
to delete and prove absence of the fixed signer Job before accepting retained
local evidence. The unsigned AAB and checksum are retained so the complete chain
can also skip a redundant normal-runner compile; partial evidence fails closed.
Signing an immutable internal/closed candidate is `AUTO_WITHIN_CONTRACT`; it does
not require a fresh confirmation after every build command.

Signer Jobs are named from the exact signing-request SHA and quota permits
different games to sign concurrently. Their host locks are game-scoped in the
shared Git coordination directory, so only duplicate work on the same package
waits; cleanup targets only the caller's Job. Do not create
`android/key.properties` to bypass that gate. Prepare and verify
the restricted signer namespace with `./tool/gf signer apply`; rerun its
throwaway-key proof with `./tool/gf signer test`, and prove the configured
1Password attachments non-mutatingly with
`./tool/gf signer credential-doctor <game>`. The NAS streams credentials directly
into the short-lived memory-only Pod, and no keystore or password is stored as a
Kubernetes Secret. Production credentials remain gated as specified in
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md).
