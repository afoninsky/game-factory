---
name: games-factory-preview
description: Same-source browser-proof worker for an already-scoped Games Factory game. Use only when selected by games-factory's nextAction, or to diagnose preview infrastructure; ordinary game and feedback requests enter through games-factory.
---

# Games Factory Preview

Expose the production Flutter/Flame game in a browser so design questions and
early feedback can be answered faster than an Android delivery loop. This
worker proves source-to-browser identity and hosting health; it does not prove
player response or Android/release behavior.

## Contract

Accept a game slug, stable Git-visible source, and the focused question the
preview should answer. Use the repository-managed runner and private Docker
host through:

```bash
./tool/gf preview <game>
```

The command owns build isolation, checksum verification, content-addressed
storage, safe extraction, managed-container replacement/rollback, private
binding, HTTP health, and headless Chromium initialization. A healthy artifact
with the same product-source fingerprint is reusable even when unrelated notes
or other games changed.

Playable web evidence must come from the same Flutter/Flame production source
as Android. Flutter bootstrap files may wrap it; gameplay, state, presentation,
and input stay in the shared game implementation. Static images can compare a
design direction but are not a playable proof.

## Evidence

Read current truth with:

```bash
./tool/gf preview status <game> --json
```

The receipt binds the accepted build archive, game-specific product-source
fingerprint, served artifact, container, URL, and observed runtime health.
Report the private URL and these identities to the parent workflow, then record
actual feedback with its browser provenance.

This evidence says which source ran and that Flutter initialized. It leaves
game comprehension, appeal, balance, replayability, accessibility, Android
lifecycle/performance, haptics, signing, and Play behavior to their appropriate
evidence. A web-only defect affects Android only when it exposes a shared defect;
it still blocks a requested browser-preview outcome.

The managed host binds only loopback or RFC1918 addresses, serves the extracted
artifact from its restricted container, and keeps repository and credentials
outside the container. Stop only this game's labeled preview with:

```bash
./tool/gf preview stop <game>
```

## Completion

For a running preview, completion requires `state: "running"`,
`health: "healthy"`, `sourceCurrent: true`, and
`artifact.health: "verified"` from current status, plus a URL ready for the
focused feedback question. For cleanup, current status must report stopped and
no managed container running. Return exact build, artifact, container, or
runtime failure evidence when those criteria cannot be met.
