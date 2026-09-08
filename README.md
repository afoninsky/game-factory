# Games Factory

Games Factory is a product-oriented monorepo for small, independently
publishable games built by AI agents. Flutter + Flame is the selected framework.
Each game is independently buildable under `games/<slug>`.

Generic strategy lives in the read-only Obsidian project `Work/GamesFactory`.
Owner-reviewable high-level game documents live under
`Work/GamesFactory/Games/<slug>`; this repository keeps their locators plus
source, tests, technical decisions, publishing material, machine evidence, and
the reproducible command-line workflow.

## Current entry points

```bash
./tool/gf runner status
./tool/gf doctor
./tool/gf game create <slug> --title "Game Name"
./tool/gf workflow status <slug> --json
./tool/gf knowledge verify <slug> --json
./tool/gf preview <slug>
./tool/gf release init <slug>
./tool/gf deps
./tool/gf tooling-test
./tool/gf verify route-puzzle --profile prototype \
  --review /absolute/path/to/independent-prototype-assessment.json
./tool/gf check route-puzzle
./tool/gf build route-puzzle android
./tool/gf device review route-puzzle
./tool/gf release doctor route-puzzle --profile closed-test
./tool/gf release status route-puzzle
./tool/gf verify route-puzzle --profile candidate \
  --review /absolute/path/to/independent-candidate-assessment.json
./tool/gf deliver route-puzzle 0.1.2
./tool/gf google config
./tool/gf google doctor
```

The NAS holds source and runs agents; dependency work, analysis, tests, and all
compilation run on the Kubernetes Ryzen runner. Verified artifacts return under
the ignored `.gf/` directory. The default physical Android target is the paired
Pixel 7a. The command interface does not require an IDE or manual installation.
The Pixel is an always-on, agent-managed Wi-Fi target. Debug installs require
the current-source runner artifact plus its host-issued qualification; the host
independently checks the APK checksum, package, version, and debug signing
certificate with pinned tools before ADB is allowed.
`check` first runs the offline release, scaffold, device, runtime, and other
shell-tooling tests on the NAS, then dispatches the selected game's Flutter
checks to Kubernetes.

The release interface creates an immutable source snapshot and binds the exact
signed artifact, pre-upload full 16-KB runtime evidence, version, closed track,
tester group, and standing authorization in a machine-readable plan. The normal
path delivers that candidate directly to Alpha/closed testing; internal testing
is an optional diagnostic, and Play-generated APK exercise happens after
activation without delaying testers. Contract-authorized delivery needs no new
owner confirmation for every mutation. It must not be unblocked with
`android/key.properties`; the implemented isolated signing path is defined by
[ADR 0002](docs/architecture/decisions/0002-isolate-android-release-signing.md).
`deliver <game> <version>` is the owner-facing client for a clean, accepted,
Console-ready version. It pins the exact version, implements the direct closed
transaction, reuses matching candidate and transaction evidence when it
resumes, and rejects preparation work before touching Play. `release advance`
remains the lower-level diagnostic and recovery interface.

New scaffolds use a publisher-prefix package/name/capability proposal while
remaining publishing-ineligible. `release init` creates the inactive schema-v2
state; immutable design/review/device receipts then carry the two owner
decisions into the autonomous workflow without hand-authored state or a
post-review package migration.

See [the toolchain guide](docs/development/toolchain.md),
[the outcome workflow](docs/development/game-workflow.md),
[game knowledge storage](docs/development/game-knowledge.md),
[remote execution](docs/development/remote-execution.md),
[physical test devices](docs/development/test-devices.md),
[Google platform access](docs/development/google-platform.md),
[the repository structure](docs/architecture/repository-structure.md),
[the release workflow](docs/development/release-workflow.md),
[ADR 0001](docs/architecture/decisions/0001-use-flutter-and-flame.md), and
[ADR 0004](docs/architecture/decisions/0004-compose-game-development-and-delivery-skills.md).

Route Forge is the first permanent game. Candidate provenance, last-verified
Play tracks, assistance, external waits, and the next release action are
volatile; read them from
`games/<slug>/docs/releases/<version>/release-state.json` through
`./tool/gf release status <slug>`, not from this overview. Mutations revalidate
the relevant live external state rather than trusting an old observation.
