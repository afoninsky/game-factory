# Shardsway

Status: owner-accepted prototype under an active contract authorized through
Google Play Alpha closed testing. Production publication remains prohibited.

## Core loop

Hold anywhere to grow a halo through the inward-moving shard field. Each shard
crossed by the halo fills one of four notches. Release to bank the captured set
for `10 × count²` points, then survive a short recovery window. A shard reaching
the core ends the run. The same deterministic rules power Android, web, and
tests.

Idle play, permanent holding, and rapid empty pulses cannot score. Deliberate
multi-shard captures have the highest verified return, while waiting too long
fills the halo and leaves the core exposed.

## Boundaries

- The approved owner-reviewable brief is stored through
  `games-factory-knowledge`; `docs/design/brief.md` is its stable repository
  locator. The pointer and decision receipt bind the exact approved content
  hash; machine state and immutable receipts own later lifecycle status.
- Keep deterministic rules and transitions in plain Dart. Flame owns the
  playable surface; Flutter owns semantic menus and overlays.
- Best score, run variation, and tutorial completion persist locally on Android
  without an account or network service. No data collection, ads, analytics,
  billing, accounts, network services, or third-party SDKs are in scope.

## Commands

From the repository root, resolve the updated workspace once and then verify:

```bash
./tool/gf workflow status casual-skill-test --json
./tool/gf deps
./tool/gf verify casual-skill-test --profile prototype
./tool/gf preview casual-skill-test
./tool/gf build casual-skill-test android
```

`gf preview` compiles this same Flutter/Flame source for web on the Kubernetes
runner and exposes the verified build from a private, locked-down Docker static
server. It is the fast feedback artifact; it is not a separate web game.

The Android ID `com.polarthread.casual_skill_test` is the approved permanent
publisher identity. The recorded reviewed-prototype GO authorizes this exact
identity and capability profile through Alpha closed testing only.
