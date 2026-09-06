# Shattered Pixel Dungeon source study

Research date: 2026-09-06. This is technical evidence and a proposed adaptation,
not an accepted Arcane Frontier design or implementation.

The official upstream checkout is pinned to
[`7b8b845a76fe76c6b7c031ae9e570852411f56db`](https://github.com/00-Evan/shattered-pixel-dungeon/commit/7b8b845a76fe76c6b7c031ae9e570852411f56db).
Its [version declaration](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/build.gradle#L17-L18)
is **3.3.8 / 896**, matching the independently inspected Pixel installation.
The source checkout remains in `.gf/research/shattered-pixel-dungeon`.
No upstream code, text, or artwork has been copied into the game.

## Verified upstream behavior

### Destination movement and interruption

An automatic journey remains a sequence of grid actions. Each step checks the
next cell; a changed obstruction can cause pathfinding to run again. Long paths
use explored or mapped passable terrain. A move updates the logical position and
spends actor time; the hero's next turn first refreshes observation and checks
hostiles. A hostile present now but absent from the preceding observation's identity set
interrupts movement. A monster leaving sight and reappearing therefore counts
again; an already observed monster does not continually interrupt merely by
remaining visible. See [Hero action boundary](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L830-L890),
[visibility comparison](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L1672-L1722),
and [path and step handling](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L1765-L1867).

Damage also interrupts, except selected mild damage sources or an explicit
resume override; serious damage can override that exception. Interruption retains
the old movement destination for optional resume. These exceptions serve SPD's
resting and attrition mechanics. They are not a required template for Arcane.
[Damage handling](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L1591-L1595),
[serious damage](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L1650-L1668),
[interrupt/resume](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/hero/Hero.java#L948-L963).

The default sprite move is **100 ms**, using linear interpolation between tile
positions. The actor scheduler waits if that actor's previous motion is still
running. This produces smooth traversal without changing the grid rules.
[Move duration](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/sprites/CharSprite.java#L72-L73),
[motion setup](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/sprites/CharSprite.java#L217-L226),
[linear tweener](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/SPD-classes/src/main/java/com/watabou/noosa/tweeners/PosTweener.java#L34-L44),
[scheduler](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/actors/Actor.java#L269-L294).

SPD distinguishes seeing enemies from being able to attack one: a separate
attack control filters observed enemies through `canAttack`. This is evidence
for separating perception from threat, not evidence that SPD forbids travel with
any adjacent enemy. [Attack candidates](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/AttackIndicator.java#L114-L128).

### Touch camera and cancelled actions

A drag beyond half a base tile enters pan mode. Pan deltas are divided by camera
zoom. The release of a pan suppresses the normal tile click. A second pointer
starts pinch; scale follows the distance ratio and clamps to supported bounds.
On release zoom snaps to an integer and the remaining pointer stays in drag
mode, preventing accidental movement or casting. An extra pointer resets the
gesture. [Gesture recognition](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/CellSelector.java#L54-L58),
[click suppression](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/CellSelector.java#L78-L86),
[pinch and pan](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/CellSelector.java#L173-L245).

Tile selection while the hero is busy calls scene cancellation instead of a new
action; scene cancellation first clears the current journey/rest, otherwise the
target selector. [Selection gating](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/CellSelector.java#L152-L169),
[scene cancellation](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/GameScene.java#L1627-L1646).

Zoom is around the camera centre, **not the finger midpoint**. A separate UI
camera keeps controls independent of map zoom. Manual panning disables camera
following; the next hero move starts following again. Follow deadzone is
configurable. [Camera zoom/pan](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/SPD-classes/src/main/java/com/watabou/noosa/Camera.java#L139-L154),
[manual pan](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/SPD-classes/src/main/java/com/watabou/noosa/Camera.java#L236-L239),
[hero follow](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/sprites/HeroSprite.java#L104-L116),
[UI camera](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/PixelScene.java#L144-L151),
[follow settings](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/GameScene.java#L231-L235).

### Hero identity, health, and effects

The portrait and health bar both open hero details and recenter the map. Health
has a filled bar and numeric values; shielding has a distinct bar contribution.
Low health alters the portrait. Effect icons attach to actual buffs; tapping
opens an explanation, while fade or numeric display expresses their state.
These controls use compact and large variants and account for display cutouts.
[Portrait/bar interaction](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/StatusPane.java#L109-L171),
[health update](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/StatusPane.java#L289-L330),
[effect display/details](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/BuffIndicator.java#L344-L386).

### Game text

The compact log sits immediately above the bottom controls. It appends
observations, groups adjacent messages of matching semantic colour, and removes
old entries to keep its backlog small. Its retention budget is three old lines
in mobile mode and five in larger modes, excluding the newest entry; it is not a
strict three-line clipping rectangle. Fonts have separate compact bitmap and
rendered-text paths, with system-font/localisation support.
[Log aggregation and retention](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/GameLog.java#L54-L129),
[bottom placement](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/GameScene.java#L975-L987),
[font setup](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/scenes/PixelScene.java#L153-L173).

### Bottom controls

Mobile controls combine assigned item quickslots with Wait, Examine/Search, and
Inventory. Wait taps consume one turn; its long press starts resting. Examine
selects an object; a second press or long press performs active search. Inventory
opens a bag; long press opens a quick bag. Layout supports split/group/centred
arrangements and mirroring; narrow layouts can swap between groups of three
quickslots. These are SPD's inventory-heavy decisions, not a recommendation to
add inventory, resting or active search to Arcane.
[Wait/examine/inventory](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/Toolbar.java#L198-L355),
[layout variants](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/Toolbar.java#L486-L635).

Repeated quickslot taps can auto-target the last visible hostile and use
projectile geometry to find a shot. Arcane's Force changes terrain and traps as
well as enemies; blind nearest-enemy auto-casting would be a poor adaptation.
[Quickslot activation](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/QuickSlotButton.java#L85-L105),
[target geometry](https://github.com/00-Evan/shattered-pixel-dungeon/blob/7b8b845a76fe76c6b7c031ae9e570852411f56db/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/QuickSlotButton.java#L318-L367).

## Arcane comparison and recommended defaults

These are recommendations for the concept decision; no production files changed.
Arcane source baseline is commit `a82e34a` in the retained game worktree.

| Area | Current source evidence | Proposed fit |
| --- | --- | --- |
| Travel cadence | `lib/input/field_controller.dart:268` uses 240 ms per step and another 120 ms between steps; `lib/game/lab_game.dart:1015` eases in/out at every tile. | Start at **160 ms per tile**, continuous linear progress through straight segments and no extra normal-motion delay. Keep single committed steps, durable save before visible state, and immediate cancellation of the unstarted tail. Reduced motion retains a 120 ms cancellable cadence. |
| Monster interruption | `field_controller.dart:220` fingerprints every creature's position, HP, and intent within six tiles, without occlusion. Any change breaks the journey. `game/inhabitants.dart:5` already has occluded five-tile sight. | Use one **five-tile, corner-safe line-of-sight** query for player awareness, enemy rendering, and newly seen interruption. Compare hostile IDs, not whole creature snapshots. No new fog-of-war or explored-map rule is needed for this revision. |
| Immediate danger | `field_controller.dart:259` treats every nearby non-Wait intent as threatening. | Interrupt on newly seen hostile, actual health loss, route blockage/new hazard, or an immediate attack footprint affecting the hero/next tile. An adjacent hostile should prevent a queued multi-step journey; deliberate one-step movement remains available. This is Arcane's proposed safety policy, not a claim about SPD. |
| Touch map | `ui/lab_screen.dart:2231` already handles taps, long-press inspect and pan, but has no pinch. | Single tap chooses destination/target; drag pans; two fingers scale. Begin at 0.75–1.75× default map scale, preserve the world point beneath the finger midpoint, clamp to map bounds, and keep UI at fixed scale. Ignore all tile activation until every pointer from a pan/pinch is released. |
| Camera | `game/lab_game.dart:186` stores an offset added to a hero-centred layout. | Explicit follow/manual modes. Pan suspends follow; a new destination recentres/follows; a small portrait-adjacent recenter control restores view. Keep the chosen zoom. Do not move the camera on spell selection. |
| Object handling | `game/laboratory.dart:725` validates manual pushes and `:879` resolves them; Force already moves the same props at `:868`. | Remove manual-push input and resolution; preserve Force displacement, collisions, plates, gates, and cost. Target the object directly with the selected spell. Devices still open their contextual controls. |
| Direction clutter | `game/lab_game.dart:450` draws creature move arrows; `:474` draws route lines; `field_controller.dart:168` already derives casts from a tapped tile. | Remove direction selectors, route arrows and narrated compass directions. Derive facing from the target, retain a subtle destination pulse and meaningful spell-area/blocked-landing feedback. Enemy attack anticipation remains in the creature pose/effect area, not a navigation arrow. |
| Hero panel | `ui/lab_screen.dart:1885` presents health/focus as generic icons and numbers; `Actor` has no timed player-buff collection. | Portrait + clear **health 6/6 and focus 12/12** bars/numbers. Show only actual current effects; use a compact specimen-carrying token where appropriate. Do not draw invented poison/cold duration or shield states. Reserve an extensible effects strip for implemented mechanics. |
| Text | Current guide and status strings explain modes and directions repeatedly. | Keep one contextual result sentence above the spell tray, e.g. “The crate catches fire.” or “A sentinel appears. You stop.” Tap it for history. Use readable UI text and atmosphere in short object/room descriptions; keep numeric consequences available in inspect. |
| Controls | `ui/lab_screen.dart:2053` adds generic Inspect, Interact, Wait and Recenter buttons beneath three spells. | Make the three prepared spells primary thumb controls. Keep Wait one turn and Inspect as secondary actions; contextual devices/specimens replace the permanent hand/push control. No added rest, bag or skill tree. Portrait opens status; journal holds room guide and history. |

## Acceptance checks for a later implementation

1. A clear ten-tile route advances exactly ten committed turns with no unrequested
   action. Tap, drag, pinch, pause, background, save failure, or outcome change
   cancels the unstarted tail. A cold launch never restarts a previous journey.
2. A newly seen enemy stops travel before the next paid step. The same calm
   visible enemy does not stop each step merely by moving; an enemy behind a
   wall cannot trigger a visibility stop. Reappearance counts as new. Adjacent
   attack danger and newly hazardous next cells still stop traversal.
3. Test tap-to-drag, tap-to-pinch, pinch-to-one-finger-drag, extra pointer,
   long-press-to-inspect, pointer cancellation and finger release order in both
   explore and spell mode. Every camera gesture must spend **zero** turns/focus
   and release must not walk or cast.
4. Zoom must leave HUD dimensions unchanged and keep the focal world point
   within one displayed pixel through an unconstrained pinch. Test min/max zoom,
   borders, rotation, display cutouts and 2× text. All controls remain reachable.
5. Adjacent object taps cannot physically displace props. Force still moves
   crates/stones and activates plates; Heat/Cold retain current interactions.
   Target-derived casting costs once, respects blockers, and never silently
   chooses another monster/object.
6. Compare portrait health/focus/effects and text to authoritative state after
   damage, cast, specimen collection, reset and resume. No colour-only meaning,
   clipped essential text, fabricated buffs or persistent direction readout.

## Limits

This source study does not establish frame timing or gesture accuracy on the
Pixel. The separate device report records observed runtime behavior. Installed
version agreement is not a proof that the store APK was reproducibly built from
this commit. The proposed timings, zoom limits, threat policy, control hierarchy
and style are Arcane design judgments requiring the owner's concept decision;
they have not been implemented or playtested.
