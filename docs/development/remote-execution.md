# Kubernetes execution

## Boundary

The NAS is the source and orchestration host. Kubernetes is the mandatory
execution host for dependency resolution, static analysis, tests, `check`, and
Android, web, and Linux compilation. Physical-device ADB remains on the NAS so
wireless-debugging credentials never enter the cluster.

`./tool/gf` performs the routing. There is no automatic local fallback: runner
failure is a command failure. `GF_EXECUTION=local` exists only for an explicit
diagnostic and must not be used as the normal workflow.

## Runner lifecycle

```bash
./tool/gf runner apply
./tool/gf runner status
```

The committed deployment uses one Ryzen-backed Pod and a hard-sized 30 GiB
Longhorn PVC for the pinned Flutter SDK plus Pub and Gradle caches. Source and
build output use a bounded 20 GiB disposable workspace; `/tmp` is bounded at
2 GiB. Commands are serialized around the shared cache. Scale-out is deferred
until queue contention is measured; a single warm runner keeps the initial
workflow predictable.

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

The command runs in a unique disposable directory. Build output is copied back
only after a checksum-verified transfer, under:

```text
.gf/artifacts/<game>/<source-sha>/<platform>/
```

`.gf/` is ignored by Git. `./tool/gf device install` consumes the exact returned
debug APK. Local run logs under `.gf/runs/` identify the Pod, invocation, and
source checksum when a remote command fails.

The cache is rebuildable Longhorn state rather than source or release data.
Source stays on the NAS and returned artifacts stay local; loss of the runner
or cache costs rebuild time, not repository or release history.

## Release-signing boundary

The normal runner never receives an upload keystore, password, signing
properties file, or Play credential; its source denylist and PVC boundary stay
in force. `./tool/gf release-check` and `./tool/gf build <game> android-bundle`
currently fail on the NAS before remote dispatch because the isolated signer is
intentionally not implemented before production commitment.

Do not create `android/key.properties` to bypass that gate. After permanent
identity approval, implement the explicit unsigned compilation and short-lived,
memory-only signer job specified in
[ADR 0002](../architecture/decisions/0002-isolate-android-release-signing.md).
