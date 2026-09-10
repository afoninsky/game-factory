# Cascade Dispatch

A compact offline luggage-routing puzzle. Move fixed suitcases along clear
cardinal arrow lanes, fulfil the visible flight ticket in order, and avoid
leaving three suitcases waiting in the holding bay. Matching bags dispatch in one
atomic cascade. Undo, restart, help, and sound/music/haptic settings are free.

The first launch states the clear-lane, ticket-order, and three-slot jam rules,
then leads into three skippable guided moves on the real board: delivery,
holding, then a cascade. Returning players resume their saved shift directly.
Later shifts use a versioned
seeded generator, independently searched for a legal solution. Normal generated
boards require temporary holding and screen out a trivial first-legal policy.
Progress counts fulfilled deliveries and unique completed shifts; it does not
reward raw input or repeated completion of the same shift. Result feedback shows
peak tray use and undo count, because every complete solution removes the same
number of parcels.

## Implementation

- `lib/game/dispatch_rules.dart`: deterministic rules, bounded generator, search.
- `lib/game/dispatch_session.dart`: replayable action history, recovery, and
  serialized local saves. Android uses private preferences; web uses localStorage.
- `lib/game/dispatch_board.dart`: original Flame airport/suitcase rendering and
  connected collection, holding and boarding feedback. Flutter widgets own semantic hit targets and UI.
- Android and browser feedback use original local PCM effects and a quiet looping
  melody, with independent toggles and background suspension. Android uses view
  haptics; the browser requests vibration only where supported. Audio failures
  preserve complete silent play. No audio SDK or new permission is needed.
- The game pauses decorative animation in the background and honours reduced
  motion. No clock controls the rules. Large text and narrow screens can scroll.

The canonical brief, naming screen, phone-polish direction, and mobile-review
feedback are Obsidian notes
located by the pointers under `docs/design/`. The approved permanent identity is
`com.polarthread.cascade_dispatch`; the current candidate is version 0.1.1+2.
Its active release contract authorizes automated preparation through closed
testing, while production publication remains prohibited. The Play app remains
a draft, and catalogue candidate publication does not mutate Play. No ads,
purchases, accounts, backend, runtime analytics, or data collection are
included.

## Verification

Run from the linked game worktree:

```bash
./tool/gf check-game cascade-dispatch
./tool/gf preview cascade-dispatch
./tool/gf build cascade-dispatch android
./tool/gf verify cascade-dispatch --profile candidate --review /absolute/assessment.json
```

The focused tests cover atomic cascades, blocking rays, jams, duplicate input,
48 deterministic solver-checked shifts, visible-greedy/random baselines, undo,
completion deduplication, cold restoration, storage fallback, backgrounding,
semantic activation, target sizes, and responsive widget flows. Browser and
physical Android observations remain distinct from tests and player feedback.

## Assets

Original handled and wheeled suitcase rendering, arrival/departure motion,
directional press feedback, and bounded cascade confetti are drawn with Flame.
The three-rule welcome uses local Flutter graphics; typography is locally
bundled Nunito. Nine local
sound effects and a four-phrase music loop are reproducible from
`tool/make_audio.py`. See `docs/assets.md` for provenance and licensing.

The portrait game is one continuous ivory airport apron with navy machinery,
coral/teal/violet baggage and amber holding equipment. The rectangular grid uses
the available height and holding sits immediately below it. A collection conveyor follows
the arrow-grid perimeter, three independent holding pockets connect to the
separate upper return, and fixed A/B/C aircraft receive matching suitcases.
Direct deliveries bypass holding and use lower aircraft loading ports. The two
routes do not cross. Rounded rails, shadows and rollers show the belt surfaces. The complete
loading manifest advances on each visible arrival. Every cascade retains and
animates the identities of previously held bags. A bounded journey temporarily
disables further bag taps; Undo, Restart and settings remain available. Reduced
motion immediately presents the committed state; backgrounding cancels travel
and restores the correct state. Rules and saves never depend on animation.

`dispatch_scene_layout.dart` shares geometry between Flame and semantic targets;
`dispatch_transfer.dart` derives ordered presentation identities from the atomic
before/after states. Flutter keeps the manifest text scalable, with a taller
layout for large text. Standard portrait play fits without scrolling; compact,
landscape and large-text screens have a deliberate scroll fallback. The welcome
appears over the airport and three real guided moves demonstrate a delivery,
holding a blocker, then the waiting bag joining a cascade. Owner-reviewable
redesign criteria are located by `docs/design/airport-redesign.md`.
