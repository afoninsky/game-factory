# Arcane Frontier / Field Atlas continuation

Start here in a fresh agent. The owner requested this handoff on 2026-09-06,
including a local-main merge, evidence archival and removal of the old worktree.
This document owns operational context. The [Obsidian continuation pointer](../design/continuation.md)
locates the owner's decisions, priorities, history and next design boundary.
Read that note and the latest [mobile exploration note](../design/mobile-exploration.md)
before selecting a new milestone; consult older notes only for affected details.

## Magic-system research after Conservatory

The requested research and design proposal is complete in the separate bound
worktree `/home/codex/projects/games-factory-arcane-magic`, branch
`codex/arcane-frontier-magic-system`, based on the merged Conservatory retirement
commit `bd582247f24e569e60525e6578e31c112c380189`. This worktree remains available.
Use the canonical [magic proposal](../design/magic-system.md),
[foundation comparison](../design/magic-system-research.md) and
[findings](../design/magic-system-findings.md) as the next design input.
[Technical evidence](../research/magic-system/README.md) records the isolated
models, independent breaker reports and verification; the
[implementation handoff](../research/magic-system/implementation-handoff.md)
identifies the existing resolver and save seams.

Workflow `arcane-frontier-01c396afe9fe8d86` is research-only. Its nearest supported
target name is `design-approved`, but no owner approval is recorded: the actual
requested stopping point is a completed proposal. The journal is deliberately
stopped at that boundary. Production integration needs a subsequent instruction
selecting the concrete implementation scope; do not infer it from passing
research tests. The current product remains the Conservatory release below.

## Current Conservatory release and local integration

The owner selected **C — Conservatory Instrument** and the **ordered fixed
cycle** on 2026-09-06. Version **0.1.4+5** implements that bounded contract.
Read [the selected contract locator](../design/mobile-interface-concepts.md),
[release note locator](../design/conservatory-release.md) and
[verification](../evidence/conservatory-ordered/verification.md).
[Delivery identities](../evidence/conservatory-ordered/delivery.json) bind the
same-source web and Pixel APK built at `b1d87e4`. Private play:
<https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.4/>.

Workflow `arcane-frontier-c292f9fd067b0604` owns this implementation. Its design
choice is settled: no repeated interview. Ordered training uses a separate v2
save; old bytes/observations and simultaneous archived studies are preserved.
Keep original combat values, registered content/devices and illustrated world.
The larger seeded expedition remains deferred.

The owner explicitly requested committing to the primary branch (`main` in this
repository) and deleting the game worktree, then requested skipping additional
checks for an immediate best-effort merge. The retired source checkout was
`/home/codex/projects/games-factory-arcane-frontier-p1` on
`codex/arcane-frontier-seeded-expedition`. The worktree has been removed and the branch fast-forward merged at `97dc496`.
Resume from main;
create/bind a new game worktree for a future requested change. Existing scoped
verification passed 145 tests; no additional post-merge gameplay test is implied.
The [retirement receipt](conservatory-archive-receipt.json) owns archive and
cleanup status. The managed preview was stopped and the private catalogue
restarted against main’s retained artifacts; no post-removal browser test was
run under the owner’s request to skip further checks.

Artifacts, logs and raw research are retained under main's ignored
`.gf/worktree-archives/arcane-frontier-conservatory-20260906/`. Canonical hosting
artifacts and evidence are promoted to main's `.gf` roots. Historical absolute
paths in receipts are provenance; resolve them through that retained archive.
No remote push or Google Play publication is implied. The sections below are
historical baseline/continuation records, superseded by this section.

## Previous training annex (0.1.3)

Version **0.1.3+4** now delivers that contract. The
[verification report](../evidence/training-annex/verification.md) and
[delivery identities](../evidence/training-annex/delivery.json) own current proof;
[the release note locator](../design/training-annex-release.md) owns the
owner-facing result. Play at
<https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.3/>.

Shared source and receipts were committed at `e80f3fb` and `2bd2473` before web
and Android builds. The private catalogue retains previous versions. All 99
tests pass, independent source/browser review passes, and Pixel Android proves
interrupted walking, saved setup/actions, background/resume and cold restore.
Training uses separate storage; legacy studies remain accessible through the
Hearth archive. The main menu has inactive Play/Settings and active Test.

Keep the bound worktree and its `.gf` artifacts/evidence. No Play, remote push,
owner play verdict or new expedition approval is implied. Further work should
start from feedback on this version, without repeating accepted decisions.
The sections below retain P0.3's historical delivery and archive context.

## Resume without the conversation

The repository is `/home/codex/projects/games-factory`; development source is
`games/arcane-frontier`. The retired branch is `codex/arcane-frontier-design`.
The old linked checkout was `/home/codex/projects/games-factory-arcane-frontier`.
The final cleanup outcome is recorded in [archive-receipt.json](archive-receipt.json).
Do not assume an old absolute worktree path in a historical report still exists.

1. Read the current root `AGENTS.md`, this document and the two canonical notes
   above. Preserve their distinction between owner direction and measured play.
2. From main, inspect `./tool/gf workflow status arcane-frontier --json` and
   `./tool/gf knowledge verify arcane-frontier --json`.
3. For new work, create a new persistent linked worktree from current main, then
   immediately run `./tool/gf worktree bind arcane-frontier` inside it. Use a new
   branch such as `codex/arcane-frontier-p1`; do not revive the retired branch
   as an independent source of truth.
4. Begin a new bounded workflow for the new user request. P0.3's completed goal
   is historical evidence, not unfinished implementation. Route via the current
   Games Factory skill; do not replay the original requirements interview.
5. Use `./tool/gf` for Kubernetes analysis/tests/builds. Local formatting is fine;
   no NAS Flutter compilation fallback and no `pumpAndSettle` on live Flame.

No active product work remains from the originating task. The next bounded
seeded-expedition contract is still proposed; a future explicit owner prompt can
approve it. Do not manufacture approval for new core rules from this handoff.
The exact latest user feedback on P0.3 itself has not arrived.

## Historical P0.3 baseline

- App `0.1.2+3`, private web feedback proof. Direct play:
  <https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.2/>.
  Catalogue: <https://games.internal.afoninsky.xyz/games/arcane-frontier/versions/0.1.2>.
  Versions 0.1.0 and 0.1.1 remain available.
- Last implementation commit: `0a74615789d8686f749154094a24f0f3a3a8ed02`.
  Delivery evidence commit: `116a99e82b31259022cdb4228019357b5ee7e7e8`.
- Source archive: `8676bbafb57fcb6b6955649d4d22e20345f6ec17fc4a05d1cd51d80c2ec25678`.
  Web archive SHA-256: `6c70376ffa7b3ea2aad02e9ea53345d716263d67bedbe668d28470c1378e08bc`.
  Served main script: `9a236213a0bee708f71947b7ad1c0087f67afeddece7e7080d7b68c165b0f502`.
  APK: `400ea9b0105ce180aba68e34d43ea70dd2a76a90da38153f01c981c0382c86ff`.
- Completed workflow: `arcane-frontier-e951b24015d7a364`, `minor-mechanic`,
  target/outcome `web-feedback-ready`; facets controls, presentation-assets,
  rules, content-onboarding and platform-lifecycle-save. Latest success criteria
  bind `games-factory:arcane-frontier:mobile-exploration`.
- [P0.3 verification](../evidence/p03/verification.md),
  [delivery identities](../evidence/p03/delivery.json) and
  [independent assessment](../evidence/p03/independent-assessment.md) own evidence.
  All 61 tests and analysis passed; scoped prototype READY; responsive/hinge,
  save faults, touch journeys, cold restore and same-origin assets passed.
  Pixel Chrome recorded 60 seconds, p95/p99 11.2ms, max 166.3 ms and no page errors.
  Actual hidden→visible with CDP detached stopped walking at step 19; fresh Wait
  alone advanced to 20. Android compiled and its identity/signer were verified,
  but no native install/runtime qualification is claimed for P0.3.

The merged root workspace includes games added on main while this branch was
active. Product fingerprints include root `pubspec.yaml` and tooling, so they
may change after integration even when the game implementation is byte-identical.
Retain the original evidence bindings; do not relabel an old artifact as compiled
from merged main. The merge preserved every game file byte-for-byte, and scoped
prototype verification passed again on main (61 tests and clean analysis). The
workflow remains COMPLETED but reports `evidenceCurrent: false` for this merged
workspace; the archive receipt records the new fingerprints. Begin the next
request as a new workflow, without altering historical evidence.
Do not rebuild/republish 0.1.2 solely to make a historical source-current flag
green. Allocate a fresh version for the next changed playable milestone
(expected next 0.1.3+4; verify that it is still unused).

## Important source seams and invariants

| Source | Responsibility / caution |
| --- | --- |
| `lib/game/laboratory.dart` | Plain immutable state and deterministic shared-step resolver. Eight directions appended after the first four cardinal enum members; keep their ordinal compatibility. Physical `canStep`/`stepIsOpen` checks both diagonal flanks for walls, roots and occupants. Spell corners block on stone at every segment; roots remain targetable. Force uses physical corners and movement rechecks occupancy after pushes. |
| `lib/game/pathfinding.dart` | Equal-cost eight-way BFS: shortest safe route first, then hazardous graph only for explicit confirmation. No wall-clock simulation or implicit pickup. |
| `lib/input/field_controller.dart` | Explore/aim/inspect/interact, action→tile selection and interruptible saved journeys. Epoch cancellation consumes interruption during an in-flight save. Compare creature intentions by value. Reduced motion retains a cancellable inter-step pause. No route is saved or resumed. |
| `lib/session.dart` | Serializes a paid step, saves before acknowledgement, reconciles ambiguous writes, coordinates lifecycle and ownership. A write error must not duplicate an action or reset progress. |
| `lib/game/lab_game.dart` | Full-surface Flame rendering, free camera pan/recenter, material effects, four-direction illustrated sprite atlases (diagonal facing maps to east/west), route/intent/target marks. Only load `Direction.cardinals` art files. |
| `lib/ui/lab_screen.dart` | Flutter full-screen Stack and safe/hinge pane, floating HUD, physical world gestures and semantic tile actions, menus/recovery. Any world pointer-down during walking stops and consumes that tap. Menus/drag/background cancel routes. |
| `lib/game/fixtures.dart` | Eight authored studies and optional hints, not a generated expedition. Preserve old cardinal reference traces unless a new contract explicitly changes them. |
| `lib/platform/`, `web/field_atlas.js`, Android `MainActivity.kt` | Narrow browser/native saves, audio and alternate input; no new capabilities, dependency or backend. |

Do not change `Cell.distance` globally: it is Manhattan distance and existing
melee/intent recomputation and old-save validation depend on it. Fire spread
remains cardinal. Eight-way spell targeting is intentional; existing enemy
melee is unchanged. Keep collisions, successful vs blocked Force and simultaneous
lethal strikes consistent between preview and resolution.

Normal HUD targets are at least 48 logical pixels. Compact aiming can use 32 px
world tiles and prioritize the selected Line footprint; pan/recenter reveal
others. At 550×320 the complete selected footprint can exceed the conservative
camera region by 3 px while remaining clear of actual HUD; independent captures
record this precisely. Preserve safe insets and actual target/HUD separation,
not a board-height assertion inherited from P0.2.

## Persistence, assets and input authority

Web slot `arcane_frontier.p0.3.v1`, lock `arcane_frontier.p0.3.writer`; import
validated P0.2, then P0, only when the current slot is absent. Preserve corrupt
current data and all old slots. Preferences are `arcane_frontier.presentation.v1`
with onboardingRevision 3. Android current file `laboratory-p03-v1.json` reads
legacy `laboratory-v1.json` only when absent. Route queues are never persisted.
Unsupported Web Locks means explicitly chosen unsaved practice. PWA first-load
caching and cross-device saves are not implemented.

Accepted art identity: `art/direction-acceptance.json` binds Field Atlas B v1 at
`art/explorations/2026-09-05/concept-b-v1.png`. Keep the historical image unchanged.
Committed generated masters/prompts/export manifest are under
`art/production/2026-09-06/`; `tool/export_art.py` exports real-alpha sprites.
The owner explicitly authorized deterministic image processing; no renewed
permission is required for that method within game assets. Existing art has a
54.59 MiB conservative decoded RGBA bound. Fonts are bundled with licenses;
Source Sans 3 is also registered as CanvasKit's Roboto fallback to prevent a
hidden font CDN request. Keep that alias. Existing local cues have bounded
voices/headroom. Image tool editing instructions still apply to new generation.

Mobile touch is the current priority. Earlier Xbox-position defaults persist
as alternate controls; remapping and hardware qualification are deferred.
Do not turn controller/HTTPS API concerns into a new product approval gate.

## Evidence archival and hosting after worktree removal

Full original `.gf` contents are retained under main's ignored
`.gf/worktree-archives/arcane-frontier-20260906/gf/`, with a file/hash manifest
and snapshots of shared workflow/preview state. Canonical copies used by tools
and hosting are promoted to main's `.gf/artifacts/arcane-frontier/` and
`.gf/evidence/arcane-frontier/`; scoped runner logs are retained under main `.gf/runs/`.
Do not commit APKs, generated web archives or credentials. The committed archive
receipt binds the retained manifest and verification outcome.

Shared workflow state already lives outside the worktree at
`.git/games-factory/workflows/arcane-frontier.json`. Preview state/content live
at `.git/games-factory/previews/arcane-frontier/`. Historical absolute paths in
reports are provenance; resolve the same relative `.gf` path in main or the
archive. The old private preview has been stopped during cleanup; HTTPS catalogue
content remains the stable owner feedback surface.

The running `games-factory-test-catalogue` reads main at `/repo` and bound
worktrees at `/worktrees`, both read-only. After retirement it must discover
this game's canonical artifacts in main, not the deleted checkout. Keep the
existing running image; do not rebuild from a stale branch. Current image at
P0.3 delivery: `d0736dd8ca5d210fa9078d461fedc66d2da74b2265d959717be28cfb7fbc0575`.
Reinspect live state before a later refresh, because other tasks maintain it.
Startup reindexing can take 60–120 seconds and briefly return 502; wait for health
before browser probes. Retained web artifacts require their SHA sidecars; APKs
also require exact host-qualification receipts. `latest-web` is a relative path.

Reusable probes: `.gf/evidence/arcane-frontier/p03-browser/` (runtime, diagonal,
recovery, catalogue and Pixel scripts), `p03-review/` (independent probe),
`p03-delivery/6c70376ffa7b3ea2aad02e9ea53345d716263d67bedbe668d28470c1378e08bc/`
(final retained delivery). The scripts use Playwright Core at
`/tmp/gf-playwright-play-console/node_modules/playwright-core` and Chromium at
`/usr/bin/chromium`; recreate/discover the tool package if `/tmp` was cleared.
Use runtime scripts from the new checkout after restoring retained evidence,
not a second HTML implementation. A changed source gets new scoped proof.

Pixel access is agent-managed via `./tool/gf device status` (status takes no game
slug; install/build commands do). Use current `config/test-devices.yaml` and
pinned Android tools. Reconnect rotated mDNS endpoints autonomously. Only actual
secure unlock or revoked pairing requires owner assistance. Real browser
background testing must detach CDP while Android Settings is foreground;
Playwright focus emulation otherwise makes visibility evidence misleading.

## Authority and deliberate limits

No Play release, paid service, commercial design, account/SDK expansion or remote
Git push is authorized by the handoff. The old 0.1.0 release state is inactive;
there is no current-version Play state. The workflow warning about a missing
0.1.2 release state is expected for this private web scope; do not fabricate a
release contract to silence it.

User review of P0.3, enjoyment, long-term balance, native installed runtime,
physical controller and TalkBack qualification remain distinct missing evidence.
The next seeded quest/enemy slice needs a concrete contract and meaningful tests;
no amount of this laboratory's passing tests proves a fun persistent sandbox.

## Copyable prompts for the next agent

Design the next bounded milestone first:

> Continue Arcane Frontier from
> `games/arcane-frontier/docs/implementation/continuation.md` and the canonical
> Obsidian notes it links. Do not repeat the requirements interview. Turn the
> proposed seeded glasshouse expedition into an implementation-ready contract:
> seed generation, one optional puzzle/research quest with multiple solutions,
> a small environmental interaction set, two readable enemy roles and save
> compatibility. Preserve Field Atlas, mobile-first full-screen play, tap paths,
> eight-direction movement/spells and simultaneous steps. Recommend defaults,
> define acceptance checks and identify only material unresolved choices. This
> is for fun; commercial goals and local generative AI are outside this milestone.

After reviewing that concrete contract:

> I accept the next Arcane Frontier milestone contract. Implement it from the
> saved continuation handoff in a new bound worktree from main. Preserve the
> approved mobile experience and existing saves. Complete scoped tests,
> independent review and responsive browser/device checks; publish a new private
> catalogue version for my feedback. Keep the previous versions available and
> record the result in Obsidian and the repository. Do not publish to Play.

For feedback instead of new gameplay:

> Continue Arcane Frontier from its saved continuation handoff. Here is my
> feedback on the delivered 0.1.2 prototype: [feedback]. Apply this as a bounded
> revision, preserve the approved foundations and complete the relevant checks
> before presenting the next private preview.
