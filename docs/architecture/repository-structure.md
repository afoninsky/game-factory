# Repository structure

Status: accepted for the initial repository scaffold. Flutter + Flame is selected in [ADR 0001](decisions/0001-use-flutter-and-flame.md) and remains subject to its vertical-slice validation gate.

## Context

Games Factory will contain multiple small Android games, a reusable runtime framework, developer and publishing automation, Google Play material, tests, documentation, and guidance for coding agents. Each game must remain a genuinely distinct product even when it reuses infrastructure.

The repository is greenfield. There are no existing language, engine, build-system, or compatibility constraints.

## Decision

Use a product-oriented monorepo. The primary ownership boundary is a game rather than a technical layer: each `games/<slug>` directory is independently buildable, testable, versioned, and releasable. Shared production code belongs in `framework/`; development, generation, validation, and publishing automation belongs in `tools/`.

```text
games-factory/
├── README.md
├── AGENTS.md
├── config/
│   ├── google-publishing.conf
│   └── test-devices.yaml
├── tool/
│   ├── gf
│   ├── gf-google
│   └── gf-k8s
├── games/
│   └── <game-slug>/
│       ├── game.yaml
│       ├── README.md
│       ├── AGENTS.md                 # only when local guidance is needed
│       ├── <engine-native project>   # source, runtime assets, and code tests
│       └── publishing/
│           └── google-play/
│               ├── listings/<locale>/
│               ├── graphics/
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
│   └── publishing.schema.json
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
| `templates` | The smallest copied skeleton needed to start a game | Copied implementations of the shared runtime |
| `schemas` | Machine-readable contracts for repository-owned manifests | A duplicate catalog of games |
| `docs` | Cross-game architecture, development, publishing, and research records | Game-specific source-of-truth information that belongs with a game |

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

## Documentation and agent guidance

- Root `AGENTS.md` defines global commands, dependency rules, verification expectations, publishing safeguards, and secret-handling rules.
- A nested `AGENTS.md` adds only local game or package knowledge and never repeats the root guidance.
- A game's `README.md` describes its loop, controls, domain language, invariants, and local development workflow.
- `docs/architecture/decisions/` contains concise architecture decision records for the engine, monetization provider, publishing tooling, and other durable technical choices.
- Market research and portfolio strategy remain in the Obsidian `Work/GamesFactory` project. The repository records implementation-relevant conclusions and links back to the research instead of maintaining a drifting duplicate.

## Development interface

The tooling exposes one consistent, non-interactive root interface regardless
of framework. AI agents—not users—own routine editing, analysis, tests, builds,
emulator or device control, and evidence capture. No required workflow may
depend on a person operating Android Studio or another IDE; a graphical tool
may be an optional agent-launched diagnostic only. The interface is `./tool/gf`:

```text
./tool/gf run <slug>
./tool/gf check <slug>
./tool/gf build <slug> <platform>
./tool/gf release-check <slug>
```

The generator creates only the engine composition root, game-owned directories, minimal tests, and publishing skeleton. It references framework packages rather than copying them.

## Testing and continuous integration

- Framework core and gameplay rules should be testable without Android SDKs or graphical editor automation where practical.
- Game rules should use injectable clocks and random sources so agents can reproduce failures deterministically.
- Ad, billing, consent, analytics, and persistence adapters should satisfy shared contract tests.
- Every game receives a small Android build/install/launch smoke test before release.
- Publishing validation checks manifest schemas, identifier uniqueness, required locales, text limits, graphics, product identifiers, and release-note presence.
- Pull-request CI is path-aware: a game change tests that game, while a framework change fans out to every compatible game. Main or scheduled CI may run the complete portfolio matrix.

Games have independent versions and release tags, for example `<slug>/v1.2.3`. Merging to the default branch never publishes the entire portfolio. A production release is explicit, scoped to one game and track, and protected by a dry run and approval gate.

## Version-control and secret policy

Never commit signing keystores, signing passwords, Google Play credentials, private API credentials, build outputs, APKs, AABs, dependency caches, or regenerable engine artifacts. CI or a secrets manager owns credentials.

Approved store graphics, screenshots, audio, and source art may be versioned deliberately. Git LFS should be introduced only when repository size or asset churn justifies it, not as part of the empty scaffold.

## Engine-specific mapping

The framework selection determines the physical contents represented by `<engine-native project>`. Flutter + Flame is the accepted mapping:

- Use a root Dart workspace, one Flutter application under each game capsule, and local shared Dart/Flutter packages under `framework/` only when reuse is proven. A game must remain buildable through its own application entry point rather than through a portfolio-wide shell.
- Keep deterministic game rules in plain Dart and the playable surface in Flame. Use Flutter widgets or Flame overlays for semantic product UI.
- Native Android/Kotlin was rejected as the portfolio framework because it cannot satisfy the cross-platform source-reuse requirement. libGDX remains the fallback if the Flutter vertical slice reveals a material constraint.
- libGDX should use the same root Gradle conventions as native Android, with its platform-independent game logic kept separate from Android SDK adapters.
- Defold, if its conditional fallback gate passes, should keep one `game.project` per game, consume shared Defold libraries from `framework/`, and use Bob for non-interactive builds and bundles. Any required native extensions must use a pinned, proven self-hosted Extender path so production builds do not depend on Defold's hosted build service.
- Godot should keep one native project per game and consume shared addons or extensions from `framework/`.

The top-level ownership model remains the same. Engine-specific build infrastructure should be added only after the framework decision is recorded.

## Future vertical-slice stopping point

The current repository setup deliberately stops before gameplay implementation
and game-specific publishing material. The secret-safe Google control plane is
available, but remains dormant until a game earns production commitment and an
owner-approved permanent identity. The scaffold is complete when the selected
framework, host tools, command interface, independently buildable game capsule,
test/build smoke paths, and guarded platform access are ready for the first
implementation slice.

The later vertical slice is complete only when one real prototype can be built
on Linux, tested, and have its publishing material validated through the root
command interface. Do not create a broad component library, example catalog,
remote services, or a second demonstration game before that slice proves the
seams.
