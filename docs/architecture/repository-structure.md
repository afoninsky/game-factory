# Repository structure

Status: accepted and implemented. Flutter + Flame is selected in
[ADR 0001](decisions/0001-use-flutter-and-flame.md); the vertical slice has
passed its framework gate.

## Context

Games Factory is organized for multiple small Android games, reusable runtime
framework code, developer and publishing automation, Google Play material,
tests, documentation, and guidance for coding agents. Each game must remain a
genuinely distinct product even when it reuses infrastructure.

The repository began greenfield, without inherited language, engine,
build-system, or compatibility constraints.

## Decision

Use a product-oriented monorepo. The primary ownership boundary is a game rather than a technical layer: each `games/<slug>` directory is independently buildable, testable, versioned, and releasable. Shared production code belongs in `framework/`; development, generation, validation, and publishing automation belongs in `tools/`.

```text
games-factory/
├── README.md
├── AGENTS.md
├── config/
│   ├── google-publishing.conf
│   ├── release-automation.json
│   ├── runtime-16k.json
│   └── test-devices.yaml
├── tool/
│   ├── gf
│   ├── gf-google
│   ├── gf-k8s
│   ├── gf-knowledge
│   ├── gf-preview
│   ├── gf-release
│   ├── gf-runtime-16k
│   ├── gf-signer
│   └── gf-workflow
├── .agents/
│   └── skills/
│       ├── games-factory/
│       ├── games-factory-development/
│       ├── games-factory-preview/
│       ├── games-factory-knowledge/
│       └── games-factory-delivery/
├── games/
│   └── <game-slug>/
│       ├── game.yaml
│       ├── README.md
│       ├── AGENTS.md                 # only when local guidance is needed
│       ├── docs/
│       │   ├── design/                  # concise Obsidian locators
│       │   └── releases/<version>/
│       │       ├── release-state.json
│       │       └── evidence/             # typed, content-addressed receipts
│       ├── web/                         # Flutter-generated web wrapper
│       ├── <engine-native project>   # source, runtime assets, and code tests
│       └── publishing/
│           └── play/
│               ├── store.json
│               ├── graphics/
│               ├── data-safety.csv
│               ├── data-safety-declaration.json
│               ├── content-rating/
│               │   ├── questionnaires/
│               │   │   └── <raw-sha256>.json
│               │   └── results/
│               │       └── <raw-sha256>.json
│               ├── release-notes/
│               ├── products.yaml
│               └── privacy/
├── framework/
│   ├── core/
│   ├── capabilities/
│   │   ├── monetization/
│   │   ├── analytics/
│   │   ├── consent/
│   │   └── persistence/
│   ├── adapters/
│   │   └── android/
│   └── testkit/
├── tools/
│   ├── k8s/
│   ├── cli/
│   ├── generators/
│   ├── publishing/
│   └── validation/
├── templates/
│   └── game/
├── schemas/
│   ├── game.schema.json
│   ├── play-data-safety-declaration.schema.json
│   ├── play-content-rating-questionnaire.schema.json
│   ├── play-content-rating-result.schema.json
│   ├── play-store.schema.json
│   ├── publishing.schema.json
│   ├── device-review-handoff.schema.json
│   ├── play-app-bootstrap-evidence.schema.json
│   ├── release-decision-receipt.schema.json
│   ├── release-review-receipt.schema.json
│   ├── release-automation.schema.json
│   └── release-state.schema.json
├── docs/
│   ├── architecture/
│   │   └── decisions/
│   ├── development/
│   ├── publishing/
│   └── research/
└── .github/
    ├── workflows/
    └── actions/
```

The tree is a target topology, not a requirement to create every directory immediately. Empty placeholder directories should not be committed.

## Ownership

| Location | Owns | Must not own |
| --- | --- | --- |
| `games/<slug>` | Gameplay, progression, save schema, presentation, assets, tests, product configuration, store material, and release history | Another game's code or generic portfolio automation |
| `framework/core` | Stable lifecycle contracts and engine-facing foundations | Game rules, themes, levels, or vendor SDK calls |
| `framework/capabilities` | Reusable product behavior such as consent gating, rewarded-ad policy, ad removal, purchase restoration, analytics contracts, and persistence infrastructure | Store listings or game-specific progression |
| `framework/adapters` | Integrations with Android and third-party SDKs | Business rules that can be expressed behind framework contracts |
| `framework/testkit` | Shared fakes, contract tests, deterministic clocks and random sources, and reusable fixtures | A central home for individual game tests |
| `tools` | Code generation, repository validation, builds, publishing orchestration, and local developer commands | Code linked into a released game |
| `.agents/skills/games-factory*` | Outcome routing and repository-specific composition across development, preview, high-level knowledge, and closed-test delivery | Duplicated specialist craft methods or executable release state |
| `templates` | The smallest copied skeleton needed to start a game | Copied implementations of the shared runtime |
| `schemas` | Machine-readable contracts for repository-owned manifests | A duplicate catalog of games |
| `config/release-automation.json` | Non-secret portfolio defaults, capability profiles, and the maximum standing authority available through closed-test start | A game's active authorization, candidate identity, tester participation, or production approval |
| `config/runtime-16k.json` | Pinned emulator/tool archives, checksums, workload contract, and bounded semantic-smoke defaults | A candidate result, mutable cache state, ADB identity, or game-specific proof |
| `games/<slug>/docs/releases/<version>/release-state.json` | Canonical coordination state, standing contract, candidate identity, content-addressed decision/review pointers, human assistance, external waits, and timestamped last-verified Play state | Secrets, large logs, mutable artifacts, production authorization, or prose history |
| `games/<slug>/docs/design/*.md` | Stable locators and hashes for owner-reviewable Obsidian notes | A duplicate mutable design body |
| `docs` | Cross-game architecture, development, publishing, and research records | Owner-reviewable game-specific high-level knowledge |

## Dependency rules

The allowed production dependency direction is:

```text
game composition and gameplay
        │
        ▼
framework capabilities ──► framework core
        ▲
        │ implemented by
Android/vendor adapters
```

- Games may depend on framework contracts and capabilities.
- A game must not import another game.
- The framework must not depend on a game, repository tooling, or publishing metadata.
- Tooling may inspect game manifests and native project files, but shipped runtime code must not depend on tooling.
- Vendor SDK types should stop at adapter boundaries rather than leak into gameplay code.
- Do not create a generic `shared/`, `common/`, or `utils/` dumping ground.
- Known portfolio-wide requirements such as consent, ads, billing, and analytics can be designed as shared capabilities from the first vertical slice. Gameplay code should move into the framework only after at least two games demonstrate the same stable requirement.

## Per-game product capsule

Each game starts and remains under one stable `games/<slug>` path throughout its lifecycle. Its `game.yaml` records a lifecycle state such as `prototype`, `testing`, `released`, or `retired`; projects are not moved between separate prototype and production trees.

The manifest should remain small and schema-validated. It may identify the stable game ID, lifecycle state, engine and framework compatibility, native project location, Android application ID, supported markets or locales, and publishing eligibility. It must not become a second copy of native build configuration or store listing content.

Every application ID, version, build number, product ID, and localized store field must have exactly one authoritative source. If a value is declared in `game.yaml`, native project settings must consume or be validated against that value rather than silently duplicate it. Tooling discovers `games/*/game.yaml`; there is no manually maintained root game catalog.

Runtime assets and code tests use the selected framework's canonical locations inside the engine-native project; do not create duplicate sibling `assets/` or `tests/` trees. If editable source artwork or cross-framework test fixtures later need a separate home, give them an explicit name such as `source-assets/` or `test-fixtures/`, document the generated/consumed relationship, and retain one authoritative copy.

Publishing files remain beside the game that owns them. Central publishing tooling understands their layout, but a root `publishing/<game>` mirror is not introduced.

The private artifact catalogue is owned by the separate `catalogue` repository.
Games Factory retains source-bound outputs under
`.gf/artifacts/<game>/<source-sha256>`; the PATH-installed `game-catalogue`
client consumes exactly one such directory and pushes it through the catalogue
interface. Games Factory does not maintain a parallel catalogue index or
worktree registration. The supported producer is
`./tool/gf catalogue publish-candidate <game> --json`: one resumable,
game-scoped operation owns exact-source artifact reuse, missing-format builds,
local qualification, catalogue publication, and API readback. Product review,
Google Play access, and browser/device locks are outside that module.

Each release version has one schema-validated `release-state.json`. The active
contract explicitly names `HUMAN_DECISION`, `HUMAN_ASSIST`,
`AUTO_WITHIN_CONTRACT`, and `WAIT_EXTERNAL` boundaries through
`CLOSED_TEST_STARTED`; no checklist text or CLI confirmation may silently widen
it. Do not create an adjacent Markdown execution log. A pre-refactor log may
remain only when an immutable historical receipt references its bytes; it is
opaque evidence and never current workflow guidance.

Development artifacts remain content-addressed under `.gf/artifacts/`. A release
candidate is stricter: `release snapshot` accepts only a clean commit and retains
its source archive, manifest, signed build receipt, content-addressed AAB, exact
artifact plan, and evidence under ignored
`.gf/releases/<slug>/<versionCode>/`. Full 16-KB evidence is content-addressed by
signed AAB or Play-generated APK and committed execution-contract hashes under
`.gf/evidence/<game>/runtime-16k/`. Plan-bound Play-generated downloads and
receipts remain under `.gf/releases/<slug>/<versionCode>/evidence/play-generated/`.
An agent-operated Create App capture is immutable and content-addressed under
`.gf/releases/<slug>/<versionCode>/evidence/play-bootstrap/`; its redacted,
non-secret observation receipt is tracked beside the versioned release state
and binds the configured Play developer account as well as the exact app and
contract. The tracked state records non-secret hashes and provenance. A
dirty-worktree tar hash is useful build identity but never a reproducible
release candidate.

## Documentation and agent guidance

- Root `AGENTS.md` defines global commands, dependency rules, verification expectations, publishing safeguards, and secret-handling rules.
- A nested `AGENTS.md` adds only local game or package knowledge and never repeats the root guidance.
- A game's `README.md` describes its local implementation and command surface;
  owner-reviewable loop, player, mechanic, and visual decisions live in the
  Obsidian per-game folder and are found through the repository locator.
- `docs/architecture/decisions/` contains concise architecture decision records
  for durable technical choices. Research survives in the repository only when
  a current decision or immutable evidence still depends on it; it is never
  workflow authority.
- Portfolio guidance and owner-reviewable game knowledge live in the Obsidian
  `Work/GamesFactory` project. The repository records technical contracts and
  concise stable-ID/hash locators instead of a drifting Markdown duplicate.

## Development interface

The tooling exposes one consistent, non-interactive root interface regardless
of framework. AI agents—not users—own routine editing, analysis, tests, builds,
emulator or device control, and evidence capture. No required workflow may
depend on a person operating Android Studio or another IDE; a graphical tool
may be an optional agent-launched diagnostic only. The interface is `./tool/gf`:

```text
./tool/gf run <slug>
./tool/gf game create <slug> [--title <display-name>]
./tool/gf workflow status <slug> --json
./tool/gf knowledge verify <slug> --json
./tool/gf preview <slug>
./tool/gf preview status <slug> --json
./tool/gf browser <start|status|probe|access|restart|stop|with-session>
./tool/gf release init <slug>
./tool/gf tooling-test
./tool/gf check-game <slug>
./tool/gf check <slug>
./tool/gf verify <slug> --profile <prototype|candidate|closed-test>
./tool/gf build <slug> <platform>
./tool/gf release-check <slug>
./tool/gf release doctor <slug> --profile closed-test
./tool/gf release decision-record <slug> ...
./tool/gf release review-record <slug> ...
./tool/gf release play-bootstrap-record <slug> --evidence <absolute-json>
./tool/gf release validate-build-receipt <slug> ...
./tool/gf release snapshot <slug>
./tool/gf release status <slug>
./tool/gf release advance <slug> --until closed-testing
```

The generator creates only the engine composition root, game-owned Android and
Flutter web wrapper directories, a high-level-note locator, minimal
deterministic tests, and proposed identity/capability metadata under a
publishing-ineligible marker. It may reference a
reusable framework package only after that package actually exists; the current
capsule is self-contained and does not copy a killed game's source. The
separate, idempotent `release init` command materializes the complete inactive
schema-v2 state before the design decision. Neither command creates release
authority, credentials, or external configuration.

## Testing and continuous integration

- Framework core and gameplay rules should be testable without Android SDKs or graphical editor automation where practical.
- Game rules should use injectable clocks and random sources so agents can reproduce failures deterministically.
- Ad, billing, consent, analytics, and persistence adapters should satisfy shared contract tests.
- Every game receives a small Android build/install/launch smoke test on the
  always-on agent-managed Pixel before release. The exact current-source debug
  APK is receipt-bound and independently inspected before ADB installation.
- Publishing validation checks manifest schemas, identifier uniqueness, required locales, text limits, graphics, product identifiers, and release-note presence.
- Pull-request CI is path-aware: a game change tests that game, while a framework change fans out to every compatible game. Main or scheduled CI may run the complete portfolio matrix.

Games have independent versions and release tags, for example `<slug>/v1.2.3`.
Merging to the default branch never publishes the entire portfolio. Internal and
closed-test changes may proceed automatically only under a versioned release
contract and immutable plan. The current CLI rejects production. Any future
production workflow begins with a separate explicit human decision scoped to one
game, candidate, countries, status/rollout, and price posture, and remains
protected by validation plus exact confirmation.

## Version-control and secret policy

Never commit signing keystores, signing passwords, Google Play credentials, private API credentials, build outputs, APKs, AABs, dependency caches, or regenerable engine artifacts. CI or a secrets manager owns credentials.

Approved store graphics, screenshots, audio, and source art may be versioned deliberately. Git LFS should be introduced only when repository size or asset churn justifies it, not as part of the empty scaffold.

## Engine-specific mapping

The framework selection determines the physical contents represented by `<engine-native project>`. Flutter + Flame is the accepted mapping:

- Use a root Dart workspace, one Flutter application under each game capsule, and local shared Dart/Flutter packages under `framework/` only when reuse is proven. A game must remain buildable through its own application entry point rather than through a portfolio-wide shell.
- Keep deterministic game rules in plain Dart and the playable surface in Flame. Use Flutter widgets or Flame overlays for semantic product UI.
- Native Android/Kotlin was rejected as the portfolio framework because it
  cannot satisfy the cross-platform source-reuse requirement. Reconsidering
  Flutter or adopting a second engine now requires a new ADR backed by a
  demonstrated constraint; it is no longer an open vertical-slice gate.
- libGDX should use the same root Gradle conventions as native Android, with its platform-independent game logic kept separate from Android SDK adapters.
- A future Defold adoption would keep one `game.project` per game, consume shared
  Defold libraries from `framework/`, and use Bob for non-interactive builds and
  bundles. Any required native extensions would need a pinned, proven self-hosted
  Extender path so production builds do not depend on Defold's hosted service.
- Godot should keep one native project per game and consume shared addons or extensions from `framework/`.

The top-level ownership model remains the same. Engine-specific build infrastructure should be added only after the framework decision is recorded.

## Vertical-slice result and next seam

The first vertical slice now includes real gameplay, a killed prototype, an
accepted successor, permanent Play identity, isolated signing,
internal upload, and a prepared closed track. It proved the Flutter/Flame,
Kubernetes, physical-device, signing, and Android Publisher seams, while also
showing that copied release state and per-mutation human gates do not scale.

The repository implements the contract-bounded, reproducible delivery seam from
an accepted prototype to `CLOSED_TEST_STARTED`: one standing contract, a clean
immutable candidate, early portfolio readiness, one bounded owner device review,
parallel post-GO lanes, and Google Group tester automation. The first run used an
internal-track detour; the current implementation uses the smaller direct
`CANDIDATE_QUALIFIED` → Alpha/closed transaction. Internal testing remains
diagnostic only. Initial Console-only setup is executed through the
contract-bound authenticated browser route; `HUMAN_ASSIST` is reserved for an
actual authentication challenge. Do not extract a broad framework or add
production services merely to exercise this seam; reuse becomes production code
only after two games demonstrate a stable requirement.
