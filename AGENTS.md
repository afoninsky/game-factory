# Games Factory agent guide

## Knowledge boundaries

- Generic portfolio, product, and monetization guidance lives in the Obsidian
  project `Work/GamesFactory`. Treat generic notes as read-only unless the owner
  explicitly authorizes a change. Obsolete delivery runbooks and release
  checklist templates have been removed; do not reconstruct or search for them.
- Owner-reviewable high-level material for a selected game lives under
  `Work/GamesFactory/Games/<slug>/`: briefs, player/experience and visual
  decisions, feedback, playtest conclusions, naming/commercial research,
  high-level reviews, and owner-facing game ADRs. Use
  `.agents/skills/games-factory-knowledge/SKILL.md`; use its per-game filesystem
  fallback only when the vault is unavailable.
- This repository owns source, tests, schemas, technical configuration and
  documentation, machine state, receipts, publishing material, binaries,
  generated web output, screenshots, logs, and implementation/infrastructure/
  security/signing/tooling ADRs. A concise repository pointer may locate a
  high-level note but must not duplicate its mutable body.
- Direct Obsidian edits are authoritative high-level input after their impact
  is classified. They never manufacture a product decision, release authority,
  player evidence, or lifecycle transition.

## Product purpose and game-design mandate

- The factory exists to discover and produce a portfolio of small Android games
  capable of generating durable hobby income. Game design must evaluate
  commercial fit alongside player experience, not treat monetization as an
  unrelated step added after implementation.
- The default product is a shiny, colorful, visually attractive, tactile mobile
  game. Apply this ambition even when a prompt only says "make a game", names a
  queue candidate, or asks for best efforts. Treat omitted visual/UX detail as
  agent-owned design work. Explicit user constraints still take precedence.
- Treat the whole mobile screen as the game composition. The game canvas/world
  fills the viewport, with HUD, buttons, tutorials, pause, help, settings, and
  results designed as parts of that same visual world. Avoid a small game board
  embedded in app cards, unused screen bands, or stock dialogs that break the
  scene. Keep controls readable, reachable, and clear of system insets; preserve
  the world's continuity through transitions. Full-screen art does not require
  stretching a board or obscuring gameplay with controls.
- Design the physical play experience with the mechanic: direct taps, drags,
  swipes, flicks, holds, or other gestures should express what the player does
  to the world. Maximize meaningful use of touch, not the number of gestures.
  Simple or one-thumb controls can be rich; cancellation alone is not a
  gameplay drag. Preserve accessible alternatives and comfortable targets.
- Prefer concepts that are inexpensive for a solo operator and agents to build,
  test, release, and maintain: learnable controls, compact deterministic rules,
  a small reusable art vocabulary, offline-first operation, and no backend
  or manually authored content treadmill unless evidence justifies the cost.
  Reduce feature count and content volume before reducing presentation quality.
  Low art burden does not mean placeholder geometry or a generic app dashboard.
- For new games, core changes, and broad experience redesigns, follow
  `docs/development/mobile-experience-quality.md`. Include a rendered visual
  target and a touch/feedback contract in the existing mechanic/prototype
  decision. Build one polished action–reward–retry slice before expanding.
  Review visual appeal, tactile feedback, and first-use UX separately from
  rules, accessibility, and build correctness before presenting it for feedback.
  Early diagnostic previews may be rough if labeled; they do not satisfy the
  experience review. These are agent execution requirements, not new human gates.
  Narrow fixes and unchanged approved publication reuse unaffected evidence.
- Design for short, complete sessions with an immediate reason to replay. Short
  sessions should create frequent natural result boundaries where an optional
  rewarded offer or a policy-compliant interstitial could fit; never interrupt
  active play, delay a promised action, or weaken the experience merely to
  increase ad impressions.
- Make every game highly replayable through consequential choices, rising
  mastery, generated or cheaply recombined situations, score or efficiency
  improvement, and satisfying feedback. Interpret "addictive" as voluntary
  replay pull, not coercive streak loss, artificial waiting, manipulative
  variable rewards, or deliberately frustrating monetization.
- Every proposed game brief must state the expected session length, immediate
  replay driver, long-term variation/content supply, implementation and
  maintenance cost, natural monetization boundaries, and why those boundaries
  do not damage retention or player trust. Reject or simplify a concept that
  cannot make these claims credibly.
- Prove the core loop and voluntary replay pull at the prototype gate before
  integrating monetization. Rewarded ads remain player-initiated; automatic ads
  remain disabled until retention evidence supports a bounded experiment.

## Architecture

- Use the pinned Flutter + Flame versions documented in
  `docs/development/toolchain.md`.
- Keep each game independently buildable under `games/<slug>`.
- Put deterministic rules and state transitions in plain Dart. Inject clocks
  and random sources; do not make gameplay correctness depend on a render loop.
- Use Flame components for the playable surface and temporal feedback. Prefer
  Flutter widgets/overlays for menus, settings, consent, purchases, and other
  semantic or accessibility-heavy UI. This is an implementation boundary, not a
  separate visual style: game-owned widgets must use the game's materials,
  typography, shapes, motion, and interaction feedback. Do not substitute stock
  app dialogs for designed game surfaces. Required OS/payment/authentication
  surfaces retain their native identity and return cleanly to the game.
- Keep vendor SDK types behind capability adapters. Extract shared production
  code only after at least two games demonstrate the same stable requirement.
- Interactive prototypes use the same Flutter/Flame production source compiled
  to web; never build a separate HTML game. Static comparison images remain
  acceptable design evidence.

## Working agreement

- Agents own routine coding, inspection, tests, builds, emulator control, and
  evidence capture. No required step may depend on the user operating an IDE.
- Give each active game its own persistent linked Git worktree and branch. Run
  `./tool/gf worktree bind <game>` immediately after creating it; game-scoped
  commands require an explicit slug and a linked worktree rejects another
  game's slug. Keep the worktree until its retained `.gf` release evidence has
  reached closed testing or has been deliberately archived.
- Use `./tool/gf` as the repository entry point. Catalogue deployment follows
  `.agents/skills/games-factory/references/catalogue-deployment.md` first;
  unchanged approved candidates skip broad workflow discovery. Start or resume
  other outcome work through `./tool/gf workflow status <game> --json`. During development
  iteration, run only the distinguishing game tests, analysis, and affected
  review needed by the current change; do not run signing, Play, or the full
  candidate suite. Use `./tool/gf preview <game>` for the early shared-source
  browser loop. Before a prototype handoff, run its scoped verification. Before
  freezing a release candidate, run one canonical `./tool/gf check <game>`; it
  runs the repository's offline shell/tooling suites on the NAS before
  dispatching manifest, dependency, formatting, analysis, and game tests to
  Kubernetes. Passing tooling suites are reusable across candidates when their
  exact scripts, fixture inputs, file membership/types, relevant host tools, and
  test environment still match the retained proof. In that case combine those
  results with `./tool/gf check-game <game>` instead of replaying the same
  tooling suites. After a tooling failure, rerun its repaired suite and any
  affected checks; retain a truthful composite result and independent native
  candidate review, not a claimed PASS for the failed original invocation.
  Add the Android build for Android or shared gameplay, rendering,
  framework, or packaging changes. Android remains the required product and
  release target; web is a required feedback surface where the core interaction
  is representable, but a web-only defect blocks Android only when it exposes a
  shared defect or the requested preview outcome fails. Linux remains optional.
- A new-build publication request is bound to its requested source in the shared
  workflow journal. Allocate a monotonic successor after verification; never
  substitute an older qualified candidate. Identical retries reuse that version
  and its valid artifacts. Web, APK, AAB, and Play must agree on the frozen source.
  An explicit owner waiver of repeated physical review for an in-contract update
  is recorded with `release supersede --closed-test-update ...
  --device-review-waiver '<exact owner text>'`; technical qualification remains
  required and current player experience remains unknown.
- Catalogue goals use `catalogue-published`; Google Play goals use
  `closed-test-delivered`. Refresh stale factory tooling in the intended game
  worktree with `worktree sync-tools`, preserving game source and `.gf` evidence.
  The publisher loads the primary worktree's approved direnv environment and
  skips upload when exact remote source/version/artifact readback already matches.
- The private game catalogue is an artifact target, not a product-review stage
  and not Google Play delivery. For an unchanged independently reviewed source
  with owner GO, run one operation:
  `./tool/gf catalogue publish-candidate <game> --json`. It reuses the exact
  approval, tests, artifacts, signing proof, and 16-KB evidence already present;
  creates only missing AAB/APK/web artifacts; qualifies a newly signed AAB once;
  publishes the exact content-addressed directory; and verifies API readback
  with `playEligible: true` and either an enabled publication action or an exact
  matching, already-completed Play publication.
  It must not invoke gameplay/UX review, screenshots, broad tests, a browser,
  a device, or any Google Play read/write. A changed source exits before
  infrastructure work and returns to the normal review/acceptance workflow.
  A consumed or non-monotonic local version exits with the exact successor step.
  Use `game-catalogue list/show` only for independent reads and
  `game-catalogue remove` only for an explicit exact removal. Never use
  hand-written catalogue HTTP or credentials in arguments or logs.
- The NAS-hosted VM owns Git source, agent orchestration, formatting, cheap
  manifest checks, artifact inspection, and physical-device ADB. Kubernetes is
  the mandatory default for dependency resolution, analysis, tests, `check`,
  and every invoked platform build. The CLI must fail closed when the runner is
  unavailable; it must never silently compile on the NAS. See
  `docs/development/remote-execution.md`.
- Different game worktrees run checks, builds, signer Jobs, runtime Jobs, and
  package-scoped Play operations concurrently. The NAS runner lease and shared
  Git coordination directory prevent cross-worktree collisions. Only the one
  configured physical device is globally serialized; same-game/package
  mutations serialize without blocking different games.
- The default physical Android test target is recorded in
  `config/test-devices.yaml`. The configured Pixel is an always-on,
  agent-managed Wi-Fi target: agents own reconnect, exclusive locking, install,
  launch, smoke, capture, and review setup without a lease or owner confirmation.
  Routine endpoint rotation or a transient offline state is an agent-owned
  technical failure. If Android has actually revoked ADB trust, requires a new
  pairing code, or presents a secure keyguard credential, fail closed and bundle
  the minimum unlock/re-pair action as `HUMAN_ASSIST`; it is not a product
  decision. Never pair the phone to Kubernetes.
- Before any physical-device APK install, accept only the canonical current-source
  debug artifact with its exact host qualification, then independently verify
  its checksum, package, version, and pinned debug signer using pinned Android tools.
  Reject symlinks, custom-root escapes, drift, or receipt mismatch before ADB.
  Never automatically uninstall or clear app data to recover an install. In the
  normal always-on path, the owner's only device-loop interaction is feedback on
  the ready prototype.
- Never use `pumpAndSettle` against a live Flame game loop. Advance widget and
  game tests by explicit bounded frames or durations.
- Keep changes scoped and update the relevant game README or ADR when behavior
  or a durable technical decision changes.
- Before game-specific gameplay starts, obtain owner approval for the exact core
  mechanic and prototype contract in the high-level game brief. Follow the
  `games-factory` skill router and `docs/development/release-workflow.md`; do not
  use historical release-execution Markdown as workflow instructions.
- Google account identity, authentication, permission boundaries, and supported
  commands are defined in `docs/development/google-platform.md` and
  `config/google-publishing.conf`. Use `./tool/gf google`; do not improvise
  credential files, print secrets, or send credentials to the build runner.
- Treat `.envrc` and every credential-bearing local file as opaque. Never read
  or print one with a generic file command; use the scoped `./tool/gf google`
  and signer diagnostics, which expose only redacted identity/status. If a
  credential reaches logs or a task transcript, stop authenticated work and
  require that exact credential to be revoked and replaced before reuse.

## Release authority and autonomy

- Use these four terms consistently in release plans and handoffs:
  `HUMAN_DECISION` selects product direction or accepts a material irreversible
  boundary; `HUMAN_ASSIST` supplies access such as MFA, a secure device
  unlock/re-pair, or Play account authentication without making a new product
  choice;
  `AUTO_WITHIN_CONTRACT` is agent-owned execution already authorized by the
  release contract; `WAIT_EXTERNAL` is real elapsed time or an outcome controlled
  by Play, reviewers, or testers.
- A new scaffold carries a publishing-ineligible publisher-prefix package/name/
  capability proposal, not a disposable package that must be migrated after
  device review. Initialize its inactive schema-validated release state before
  recording decisions; no Play app, signing material, or external authority is
  created at this point.
- Before game-specific gameplay starts, obtain one `HUMAN_DECISION` approving
  the core mechanic and prototype contract. Before autonomous release work,
  obtain one owner device-feedback disposition of the independently reviewed
  prototype: GO, PIVOT, or KILL. Because the reviewed APK already uses the
  proposed identity, GO can bind that exact package/name, audience, free/paid
  posture, capability profile, and authorization through closed testing without
  a migration or third review. Do not split those facts into repeated
  confirmations.
- Under `AUTO_WITHIN_CONTRACT`, agents own production hardening, independent
  review, release preflight, immutable source snapshot and candidate creation,
  upload-key provisioning and signing, direct closed-track mutations, optional
  internal-track diagnostics, approved
  tester-group assignment, API-supported listing/details/assets and Data Safety
  submission, evidence-derived declarations, authenticated Play Console UI
  operation, evidence capture, and final live-state readback. When the API
  cannot create the app or operate a required Console form, agents use the
  authenticated local browser; the owner assists only with sign-in, MFA, or
  account recovery and is never asked to fill the form or operate the control.
  Validate external
  mutations first and bind every commit to the contract plus exact candidate,
  package, version, track, status, tester group, and artifact SHA-256. A CLI
  confirmation string is a safety assertion by the agent, not a new human gate.
- Agents also own the small conventional local Git commits needed to make an
  approved design, review receipt, release-state transition, or candidate
  snapshot immutable. Do not ask the owner to stage or commit routine evidence.
  A remote push, PR/merge, history rewrite, or destructive Git operation is not
  implied by this standing authority.
- After prototype GO commits the contract, run the closed-test doctor early.
  Qualification remains a separate upstream workflow. Once its immutable signed
  AAB and retained metadata exist, use `./tool/gf deliver <game> <version>` as
  the resumable Play transport. `deliver` must not invoke qualification, builds,
  checks, reviews, tests, runtime smoke, signer provisioning, source snapshots,
  release advance, product/design work, or infrastructure repair.
  A draft Play app may require an initial Alpha-draft checkpoint followed by
  agent-operated Console submission; retries reconcile and reuse that exact
  upload and must not repeat completed mutations.
- The normal delivery path is `CANDIDATE_QUALIFIED` directly to
  `CLOSED_TEST_STARTED`: one pre-release full check, one signed AAB and runtime
  smoke, one Play edit for upload plus the completed Alpha/closed release and
  exact tester group, then live readback. Internal testing is not a state, stage,
  or prerequisite; use it only to investigate a concrete Play-delivery problem.
  Post-activation Play-generated-APK exercise is diagnostic and must not delay
  tester availability.
- The closed-testing contract never authorizes production publication, a paid
  service or free/paid change, a different package, wider audience or markets,
  a new SDK/data/permission capability, invented declaration facts, or recruiting
  or impersonating testers. Those are new `HUMAN_DECISION` or out-of-contract
  boundaries. Real tester participation, elapsed eligibility periods, Play
  review, and production-access decisions are `WAIT_EXTERNAL`, not blockers and
  not automatable evidence.
- Run independent spec, lifecycle, accessibility, placeholder, capability, and
  fallback-path review before presenting the prototype to the owner and again
  before freezing a release candidate. Build, sign, and upload only an immutable
  candidate tied to a clean commit and retained release evidence; never publish
  from an uncommitted Git-visible worktree snapshot.

## Safety

- Never commit signing keys, passwords, service-account files, tokens,
  `local.properties`, generated build outputs, or production credentials.
- Android release signing follows
  `docs/architecture/decisions/0002-isolate-android-release-signing.md`.
  Do not create `android/key.properties` or send an upload key to the normal
  runner. `release-check` and `android-bundle` remain fail-closed until the
  isolated signer is healthy and the game has complete approved release
  identity, secret-store references, certificate identity, and release contract.
- A prototype Android application ID is publishing-ineligible. Do not create a
  Play app or upload it until the approved design/release profile chooses and
  records the permanent identity.
- Never publish to production, enable paid services, change price, or broaden
  audience, SDK, data, permission, or package scope without a new exact
  `HUMAN_DECISION`.
- Direct closed Play mutations, and internal diagnostics when a concrete
  delivery problem justifies them, are authorized when the active release
  contract explicitly covers them. Run validate-only first and keep their
  exact machine confirmation and evidence fail-closed. The current CLI rejects
  production. Any future production workflow must begin with a separate exact
  owner decision for the candidate, countries, status/rollout, and price posture.
