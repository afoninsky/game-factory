# Games Factory

Games Factory is a product-oriented monorepo for small, independently
publishable games built by AI agents. Flutter + Flame is the selected framework;
the first implementation capsule is the endless block-placement prototype.

Generic strategy lives in the read-only Obsidian project `Work/GamesFactory`.
This repository contains the code, game-specific design, architecture decisions,
publishing material, and reproducible command-line workflow.

## Current entry points

```bash
./tool/gf runner status
./tool/gf doctor
./tool/gf deps
./tool/gf check
./tool/gf build endless-blocks android
./tool/gf device smoke endless-blocks
./tool/gf google config
./tool/gf google doctor
```

The NAS holds source and runs agents; dependency work, analysis, tests, and all
compilation run on the Kubernetes Ryzen runner. Verified artifacts return under
the ignored `.gf/` directory. The default physical Android target is the paired
Honor V5. The command interface does not require an IDE or manual installation.

The fail-closed release interface is documented but intentionally cannot pass
before production commitment: `./tool/gf release-check endless-blocks`. It must
not be unblocked with `android/key.properties`; the isolated signing path is
defined, but not yet implemented, by
[ADR 0002](docs/architecture/decisions/0002-isolate-android-release-signing.md).

See [the toolchain guide](docs/development/toolchain.md),
[remote execution](docs/development/remote-execution.md),
[physical test devices](docs/development/test-devices.md),
[Google platform access](docs/development/google-platform.md),
[the repository structure](docs/architecture/repository-structure.md),
[the release workflow](docs/development/release-workflow.md), and
[ADR 0001](docs/architecture/decisions/0001-use-flutter-and-flame.md).

This repository is implementation-ready, not release-ready. The owner-approved
core mechanic is the next game-design gate. A permanent application ID/name,
release signing, and publishing material wait until the debug prototype earns a
production commitment.
