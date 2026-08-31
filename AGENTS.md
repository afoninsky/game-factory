# Games Factory agent guide

## Knowledge boundaries

- Generic portfolio, product, monetization, and release guidance lives in the
  Obsidian project `Work/GamesFactory`. Treat it as read-only unless the owner
  explicitly authorizes a note change.
- Generic documents are context and checklist inputs, not authority over
  framework-specific implementation or workflow ordering.
- This repository owns implementation-specific decisions, selected-game
  designs, ADRs, publishing material, and technical operating instructions.
- When they overlap, avoid copying generic text; record the concrete project
  decision and any intentional adaptation here.

## Architecture

- Use the pinned Flutter + Flame versions documented in
  `docs/development/toolchain.md`.
- Keep each game independently buildable under `games/<slug>`.
- Put deterministic rules and state transitions in plain Dart. Inject clocks
  and random sources; do not make gameplay correctness depend on a render loop.
- Use Flame components for the playable surface and temporal feedback. Prefer
  Flutter widgets/overlays for menus, settings, consent, purchases, and other
  semantic or accessibility-heavy UI.
- Keep vendor SDK types behind capability adapters. Extract shared production
  code only after at least two games demonstrate the same stable requirement.

## Working agreement

- Agents own routine coding, inspection, tests, builds, emulator control, and
  evidence capture. No required step may depend on the user operating an IDE.
- Use `./tool/gf` as the repository entry point. Before handing off a change,
  run `./tool/gf check`; add the affected platform build for platform changes.
- The NAS-hosted VM owns Git source, agent orchestration, formatting, cheap
  manifest checks, artifact inspection, and physical-device ADB. Kubernetes is
  the mandatory default for dependency resolution, analysis, tests, `check`,
  and every platform build. The CLI must fail closed when the runner is
  unavailable; it must never silently compile on the NAS. See
  `docs/development/remote-execution.md`.
- The default physical Android test target is recorded in
  `config/test-devices.yaml`. Use `./tool/gf device smoke <game>`; do not ask the
  owner to run an IDE or manually install routine debug builds.
- Wireless debugging on the default phone is intentionally enabled only on
  request. Before every command that will install or launch an APK, ask the
  owner to enable Wireless debugging and wait for confirmation. Do not request
  a new pairing code unless the retained NAS pairing has actually been lost;
  never pair the phone to Kubernetes.
- Never use `pumpAndSettle` against a live Flame game loop. Advance widget and
  game tests by explicit bounded frames or durations.
- Keep changes scoped and update the relevant game README or ADR when behavior
  or a durable technical decision changes.
- Before game-specific gameplay starts, obtain owner approval for the core
  mechanic recorded in the game brief. Follow
  `docs/development/release-workflow.md`; use the read-only Obsidian release
  template as an advisory checklist and adapt its ordering when the repository
  workflow provides a faster or safer evidence path.
- Google account identity, authentication, permission boundaries, and supported
  commands are defined in `docs/development/google-platform.md` and
  `config/google-publishing.conf`. Use `./tool/gf google`; do not improvise
  credential files, print secrets, or send credentials to the build runner.

## Safety

- Never commit signing keys, passwords, service-account files, tokens,
  `local.properties`, generated build outputs, or production credentials.
- Android release signing follows
  `docs/architecture/decisions/0002-isolate-android-release-signing.md`.
  Do not create `android/key.properties` or send an upload key to the normal
  runner. `release-check` and `android-bundle` remain fail-closed until the
  isolated signer is implemented after owner-approved production commitment.
- The initial Android application ID is a prototype placeholder. Do not create
  a Play app or upload an artifact until the owner chooses the permanent ID.
- Never publish, modify store configuration, enable paid services, or perform
  another external release action without explicit owner authorization.
- Play commits require authorization for the exact game, artifact/version,
  track, and rollout intent. Run the validate-only publishing path first. A
  command-line confirmation is a safety assertion by the agent, not a
  substitute for owner authorization.
