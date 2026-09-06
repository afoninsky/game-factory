# Field Atlas implementation handoff

Historical P0.2 design-stage plan. For the completed P0.3 baseline and current
resume instructions, use [continuation.md](continuation.md).

Design finalization: 2026-09-05. **Ready for bounded P0.2 implementation; no new
runtime work or qualification is claimed by this document.** The canonical
[web prototype contract](../design/web-prototype-contract.md) owns scope,
controls, screen behavior, visual identity and the owner review criteria.
[Controller acceptance](../evidence/presentation/controller-acceptance.json)
records the exact owner statement. The accepted image remains B v1 in
`art/direction-acceptance.json`; never replace that reference with a new capture.

## Source ownership and next execution

Work in `/home/codex/projects/games-factory-arcane-frontier`, bound to
`arcane-frontier`, branch `codex/arcane-frontier-design`. Resume by inspecting
`./tool/gf workflow status arcane-frontier --json`; the documentation-only goal
ends at its requested boundary. The next implementation goal is
`web-feedback-ready`, classified `defect-presentation`, bound to the current
web-prototype-contract body hash and facets `presentation-assets`, `controls`,
`content-onboarding`, `platform-lifecycle-save`. The existing P0 core is already
approved; do not request that decision again or create release authority.

| Existing source | Implementation responsibility |
| --- | --- |
| `lib/game/laboratory.dart`, `lib/game/fixtures.dart` | Retain resolver, values, fixed studies and save payload. Existing distinguishing rule tests remain the baseline. |
| `lib/session.dart` | Preserve serialized command validation, complete resolved saves, uncertain-write readback and exactly-once feedback. Coordinate lifecycle and save ownership here rather than in widgets. |
| `lib/game/lab_game.dart` | Replace the drawing layer with atlas-backed Field Atlas presentation, camera, clear previews and authoritative event playback. |
| `lib/ui/lab_screen.dart` | Split along actual screen/mode seams; own responsive semantic Flutter controls, focus restoration and all loading/error/empty states. |
| `lib/platform/`, Android `MainActivity.kt` | Narrow platform input, feedback and persistence adapters; normalize before submitting semantic actions. |
| `assets/`, `pubspec.yaml`, `art/` | Runtime fonts/sprites/sounds and declarations; retain editable sources, generation provenance, licenses and export metadata in `art/`. No generated UI lettering. |

Retain Flutter 3.47.2, Dart 3.13.2, Flame 1.38.2 and current production
dependencies. Use browser Gamepad API through Dart SDK JS interop and Android
KeyEvent/MotionEvent through Flutter platform channels. The bounded adapter
supports one standard controller and generic positional prompts. Input mapping
is internal game-owned data; no universal device database or remapping package
is required. [Dart JS interop](https://dart.dev/interop/js-interop),
[Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels)

Reuse the SoundPool/channel pattern already present in `games/program-pulse`
as a local implementation reference; use a browser Web Audio adapter behind the
same feedback interface. Do not extract shared production code speculatively.
UI and SFX gains, voice bounds and gesture activation implement the contract.

Build in this order: semantic actions/modes and mobile layout; one finished
scene with coherent character motion and actual alpha; remaining material and
UI states; lighting/effects/SFX; full alternate-input and recovery paths;
verification and catalogue handoff. Keep the internal same-source browser loop
running through `./tool/gf preview arcane-frontier`. The owner sees the polished
result after the contract's visual and interaction checks.

## Save integration

Keep the P0 payload format. Browser destination is
`arcane_frontier.p0.2.v1`; source for a one-time validated import is
`arcane_frontier.p0.v1`. Import only when the destination is absent and leave
the source unchanged. Preserve corrupt destination data for explicit recovery.
Android retains its existing atomic file and compatible format. Preferences
use a separate versioned value, with recoverable defaults.

Before reading/importing/writing the new browser slot, acquire an exclusive
Web Lock named `arcane_frontier.p0.2.writer` with `ifAvailable: true`. Hold it
for the active view, never steal it, and show the other-tab state when refused.
Release on page hide after any in-flight atomic commit finishes; reacquire and
reload before enabling input on return. Unsupported locking means explicitly
selected unsaved practice, not uncoordinated durable writes. Test simultaneous
tabs and the old/new version pair. [Web Locks specification](https://www.w3.org/TR/web-locks/)

## Qualification and version

Allocate `0.1.1+2` in the app's build metadata during implementation; preserve
the retained `0.1.0+1` proof. Once handed off, never reuse that version for
different artifacts. Make the small clean source commit before the final
qualified builds; record commit, product fingerprint, archive source identity,
checksums and review captures together. Documentation hashes alone do not
establish which source ran.

Run distinguishing input/session/widget tests and analysis through the
Kubernetes-backed `gf` commands during iteration. Before owner handoff, run
`./tool/gf verify arcane-frontier --profile prototype`,
`./tool/gf preview arcane-frontier`, and
`./tool/gf build arcane-frontier android`; retain Android compile evidence.
Perform the repository-required independent scoped review before handoff.
Do not invoke signing, Play, or a release candidate check for this browser goal.

Exercise all eight studies plus complete touch navigation, keyboard/controller
equivalence, storage failures, tab ownership, lifecycle interruptions and
reconnect. Inspect stills and motion at the contract's exact layout/text-scale
matrix. Use optimized on-device browser measurements for its frame/memory
budgets. Record physical-controller evidence separately from injected events;
missing hardware does not prevent complete touch-web qualification.

## Existing catalogue integration

Read-only inspection on 2026-09-05 found the running service already supports
bound worktrees. The service differs from the older catalogue source in this
game checkout; **restart the existing service, do not rebuild it from here**.

- Container: `games-factory-test-catalogue`.
- Image: `sha256:9405fc6a7f63d1f405bde114a4a7a3081c84c4c4f74f78a49bf5a08d93d5fd18`.
- Read-only mounts: main repository at `/repo`, `/home/codex/projects` at
  `/worktrees`; `GF_WORKTREES_ROOT=/worktrees`.
- Runtime `catalogue.ts` SHA-256:
  `f70f7e88c0324b1807bab5148af5e4b394ca89256b74f5c5597a5e8242a6d5b1`.
- Runtime `server.ts` SHA-256:
  `5acaeb7fd6112955ca24706f8180f23123d5503fbc2e075e6de65a8972851962`.

Its discovery reads this worktree's `.gf/worktree-game`, game manifest and
`.gf/artifacts/arcane-frontier/<source-sha>/web/web-release.tar.gz` with the
adjacent verified `.sha256`. It also discovers debug APKs with valid canonical
host-qualification receipts; an APK is not a prerequisite for playing web.
No copy into the main checkout or `gf catalogue publish` is needed.

After all final artifacts are retained, recheck those mounts and discovery
capability, then restart only the existing catalogue container to refresh its
startup index. Verify the new embedded page and direct route under
`https://games.internal.afoninsky.xyz/`, including assets/fonts, focus, save
import/resume and Android download identity when present. Expected new paths:
`/games/arcane-frontier/versions/0.1.1` and `/play/arcane-frontier/0.1.1/`.
Confirm `0.1.0` still works. Service replacement or live drift is a technical
condition to diagnose, not a reason to invent release state.

The handoff includes those links, concise review instructions, captured visual
and motion evidence, measurements and any actual compatibility limits. No
runtime build, device result, catalogue restart or deployment was performed
as part of this design finalization.
