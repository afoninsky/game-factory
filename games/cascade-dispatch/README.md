# Cascade Dispatch

A compact offline luggage-routing puzzle. Move fixed suitcases along clear
cardinal arrow lanes, fulfil the visible flight ticket in order, and avoid
leaving three suitcases waiting in the holding bay. Matching bags dispatch in one
atomic cascade. Undo, restart, help, and sound/music/haptic settings are free.

The first launch shows the clear-lane, ticket-order, and three-slot jam rules
with compact diagrams, then leads into three skippable guided moves on the real
board: delivery, holding, then a cascade. Returning players resume their saved
shift directly. Routine coaching collapses after a quiet moment and returns
when a move or board event needs attention.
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
- `lib/game/dispatch_board.dart`: original Flame toy-terminal rendering and the
  connected collection, holding, boarding, cascade, and takeoff feedback.
  Flutter widgets own semantic hit targets and UI.
- Android and browser feedback use original local PCM effects and a quiet looping
  melody, with independent toggles and background suspension. Android uses view
  haptics; the browser requests vibration only where supported. Audio failures
  preserve complete silent play. No audio SDK or new permission is needed.
- The game pauses decorative animation in the background and honours reduced
  motion. No clock controls the rules. Large text and narrow screens retain
  bounded, reachable controls.

The canonical brief, naming screen, phone-polish direction, and mobile-review
feedback are Obsidian notes
located by the pointers under `docs/design/`. The prototype identity is
`com.polarthread.cascade_dispatch`, version 0.1.0+1. Its release contract stays
inactive until an actual reviewed-device owner decision. No ads, purchases,
accounts, backend, runtime analytics, or external publication are included.

## Verification

Run from the linked game worktree:

```bash
./tool/gf check-game cascade-dispatch
./tool/gf preview cascade-dispatch
./tool/gf build cascade-dispatch android
./tool/gf verify cascade-dispatch --profile prototype --review /absolute/assessment.json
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

The portrait game is one continuous warm toy-airport apron with a pale sorting
yard, navy machinery, coral/teal/violet luggage, amber route highlights, a
connected dimensional A/B/C terminal, aircraft, tower, windsock, service cart,
greenery, and runway markings. Domed terminal bays feed segmented chutes into
the perimeter belt. The rectangular grid uses the
available height and holding sits immediately below it. One chunky conveyor
connects collection, waiting pockets, and every aircraft. The ticket, matching
suitcases, and next gate share an amber focus treatment so the current objective
reads as one chain. Rounded rails, metallic trays, molded luggage with corded
tags and wheel highlights, directional lighting, and soft contact shadows give
the complete screen one toy-diorama material language. Dense-board cases and
animated arrivals preserve legibility as shifts grow. Every cascade retains and
animates the identities of previously held bags, adds a brief celebration, and
a completed shift launches the aircraft before the result appears. Undo,
Restart, help, and settings remain available. Game-owned terminal panels replace
stock modal surfaces. Reduced motion immediately presents the committed state;
backgrounding cancels travel and restores the correct state. Rules and saves
never depend on animation.

`dispatch_scene_layout.dart` shares geometry between Flame and semantic targets;
`dispatch_transfer.dart` derives ordered presentation identities from the atomic
before/after states. Flutter keeps the manifest text scalable, with a taller
layout for large text. Standard portrait, compact, landscape, and large-text
layouts keep the required controls reachable. The welcome
appears over the airport and three real guided moves demonstrate a delivery,
holding a blocker, then the waiting bag joining a cascade. Owner-reviewable
redesign criteria and its rendered target are located by
`docs/design/toy-terminal-redesign.md`.
