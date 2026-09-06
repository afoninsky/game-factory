# Cascade Dispatch

A compact offline dispatch puzzle. Remove fixed parcels along clear cardinal
arrow paths, fulfil the visible ticket in order, and avoid leaving three parcels
waiting in the holding tray. Matching parcels dispatch automatically in one
atomic cascade. Undo, restart, help, and sound/haptic settings are free.

The first shift introduces the rule on a small desk. Later shifts use a versioned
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
- `lib/game/dispatch_board.dart`: original Flame parcel rendering and brief
  delivery/rejection feedback. Flutter widgets own semantic hit targets and UI.
- Native Android feedback uses original synthesized PCM sounds and view haptics,
  respects toggles, and needs no new permission. Browser feedback is visual.
- The game pauses decorative animation in the background and honours reduced
  motion. No clock controls the rules. Large text and narrow screens can scroll.

The canonical brief and naming screen are Obsidian notes located by
`docs/design/brief.md` and `docs/design/naming.md`. The prototype identity is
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

The parcel/desk presentation and Android vector icon are original geometric
artwork rendered from source. Six short 22.05kHz mono PCM effects are synthesized
sine tones with an exponential envelope, authored for this prototype; no external
recording or artwork is used. Material icons are supplied by Flutter.
