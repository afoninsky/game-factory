---
name: games-factory-preview
description: Build, expose, inspect, reuse, or stop an already-scoped Games Factory browser preview from the same Flutter/Flame source used for Android. Use when routed by games-factory or when the user explicitly asks to operate this repository's preview capability. Generic game creation, improvement, feedback, and release requests enter through games-factory. Never create a separate HTML game or treat web evidence as Android release qualification.
---

# Games Factory Preview

Expose the real game loop in a browser quickly, without forking the product into
a throwaway web implementation. This skill owns the boundary from a Git-visible
Flutter/Flame source snapshot to a verified, privately served browser preview.
It does not own game design, feedback interpretation, Android acceptance, release
qualification, or Google Play delivery.

## Inputs

- A game slug under `games/<slug>` with a Flutter `web/` wrapper.
- Git-visible source that is stable for the duration of the build.
- The host's Kubernetes runner, Docker daemon, and Chromium runtime.
- Optionally, an RFC1918 or loopback bind address and a high-port range through
  the documented `GF_PREVIEW_*` configuration.

Inspect repository instructions and the current game state before starting. Use
the enclosing development or improvement skill to decide what question the
preview should answer; avoid presenting an unbounded “try it and tell me what
you think” request when a focused feedback question is available.

## Start or Reuse a Preview

Run:

```bash
./tool/gf preview <game>
```

The command computes both the immutable repository archive identity and the
game-specific web product-source fingerprint first. A healthy preview with the
same product fingerprint, image, and bind address is reused without rebuilding;
an unrelated note or another game's edit does not force a rebuild. Otherwise it:

1. Builds `games/<game>` for web through the existing Kubernetes build path.
2. Accepts only the returned, checksum-verified, source-addressed web archive.
3. Safely extracts the `build/web` tree into content-addressed preview storage.
4. Replaces only the managed container for this game, retaining its stable port
   when configuration permits and rolling the previous container back if the
   replacement cannot start.
5. Serves only the extracted build from a digest-pinned, non-root, read-only
   Docker container with all capabilities dropped and no-new-privileges.
6. Refuses wildcard and public binds, then checks HTTP reachability and proves
   Flutter initialized in headless Chromium.

Return the URL and source/artifact hashes to the caller. Surface build, checksum,
container, reachability, and Flutter-runtime failures directly; do not fall back
to a locally compiled build or a handwritten HTML simulation.
If a safe same-game receipt is malformed or from an obsolete shape, start
retains it as content-addressed `invalid-receipt-<sha256>.json` diagnostic
evidence and replaces it only after a fresh verified build. Unsafe paths or an
unmanaged same-name container still fail closed.

## Inspect and Stop

For a durable machine-readable readback, run:

```bash
./tool/gf preview status <game> --json
```

Use the status rather than assuming a URL from an earlier task is still live.
It reports the game, state, URL, source SHA-256, artifact path and SHA-256,
product-source SHA-256, artifact health, container identity, current archive and
product-source comparisons, and observed health. `sourceCurrent` means the
game's product fingerprint is current; `archiveSourceCurrent` separately shows
whether the whole Git-visible archive is identical. Treat anything other than
`health: "healthy"` and `sourceCurrent: true` as needing repair or a rebuild
before asking for feedback.

Stop only this game's managed preview with:

```bash
./tool/gf preview stop <game>
```

Stopping removes the managed container and retains a stopped receipt plus the
content-addressed build, so status remains explainable and a later start can
reuse the stable port. Never remove a same-named container unless its management
labels bind it to the requested game.

## Receipt Semantics

The preview receipt is operational evidence, not a duplicate design document or
release state. `sourceSha256` binds the accepted build archive and
`productSourceSha256` binds the inputs that can affect this game's web product,
including the game, shared framework, root Flutter dependency/toolchain files,
and selected build tools. It proves which source and web artifact the URL served, that the artifact
checksum matched, and that the app initialized in a browser at the recorded
time. The same-source preview is required for browser-representable concept and
feedback conclusions, but it is not an Android release-qualification gate. It
does not prove that:

- the player understood or enjoyed the game;
- the game is balanced, appealing, accessible, or replayable;
- Android lifecycle, packaging, signing, or runtime behavior is correct;
- an owner approved a core mechanic or accepted the Android experience;
- a release candidate is qualified for Google Play.

Record actual user feedback and conclusions through the enclosing game workflow,
labeling browser feedback as browser feedback. A web-only failure blocks Android
only when it reveals a shared-code defect or the requested preview itself is the
current outcome.

## Boundaries

- Keep one game implementation. Wrapper files under `web/` may bootstrap Flutter
  but must not reimplement gameplay, state, presentation, or input in HTML/JS.
- Static comparison images are acceptable design evidence but are not a playable
  preview.
- Do not expose a preview publicly or change firewall, router, DNS, or TLS state.
- Do not mount the repository, credentials, or a writable project directory into
  the server container.
- Do not treat the preview as an Android artifact or run signing/Play work here.
- Multiple game slugs may run concurrently; each keeps one managed container and
  stable private URL.

## Output and Completion Criteria

Output a private URL plus exact source and artifact SHA-256 identities. This
skill is complete when `preview status <game> --json` reports `state: "running"`,
`health: "healthy"`, `sourceCurrent: true`, `artifact.health: "verified"`, and
the URL is ready for the focused browser feedback question. If the requested
outcome was cleanup, it is complete when status reports the preview stopped and
no managed container is running.
