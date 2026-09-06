# Shattered Pixel Dungeon: Pixel interface study

Research evidence, not Arcane Frontier implementation or an accepted visual direction. Captured 6 September 2026 on the configured physical Pixel 7a, Android 17/API 37, 1080×2400 at 420 dpi. Installed package `com.shatteredpixel.shatteredpixeldungeon`, version **3.3.8 (896)**. The source investigator independently matched this to official commit [`7b8b845a76fe76c6b7c031ae9e570852411f56db`](https://github.com/00-Evan/shattered-pixel-dungeon/tree/7b8b845a76fe76c6b7c031ae9e570852411f56db).

The pinned ADB checksum matched repository configuration; shared device control lock held across every input. No install, restart, data removal, item use, combat, or preference change. Existing Warrior run remains: level 6, depth 4, HP 30/49, XP 22/35. Two destination taps moved along already visible clear water floor and back to the initial cell, approximately four total tile steps. This advanced game time and revealed a distant enemy; therefore this is **not byte-identical save preservation**. No further play followed that warning.

## Physical observations and boundaries

| Area | Observed on Pixel | Boundary |
| --- | --- | --- |
| Destination movement | A single destination tap traversed a short stretch of floor. The view recentered around the hero. Returning required another destination tap. | Before/after screenshots prove relocation, not exact timing. The 12-second recording finished before movement and is labeled `idle-capture.mp4`. Matching source, not this recording, supplies the 100 ms tile tween. |
| Danger awareness | A red skull indicator with a count of 1 appeared when an enemy entered the hero's awareness, even while its sprite was outside the current camera viewport. A distant fly was subsequently visible with health bar and question-mark state. | The brief route does not prove cancellation before the selected endpoint. No deliberate dangerous route or combat was attempted. Matching source supplies the exact interruption condition. |
| One-finger map pan | A diagonal drag moved the map with the finger; hero remained on the same terrain cell and HUD/log/toolbelt stayed fixed. The inverse drag returned the camera approximately to its prior view. | No turn-by-turn save introspection. Visual resources/log unchanged throughout non-turn inspection. |
| Pinch | Built-in `adb shell input help` exposes single-point tap/swipe/motionevent only. | True simultaneous multipointer pinch was not performed. No extra input software was built or installed. Use matching-source evidence only. |
| Hero information | Persistent portrait, numeric health plus red bar, XP bar and level badge at top left. Two effect icons sit beside it. Portrait opens a material-framed panel with stats, talents and effects tabs; each effect opens its explanation. | Screen-reader accessibility and effects with timers were not exercised. |
| Game text | Short colored event messages sit directly above bottom controls. Arrival is yellow; environmental/hunger messages orange. In menus, white outlined body text, yellow headings and consistent stone borders distinguish explanation and action. | Only the installed pixel font was inspected; System Font exists but was left unchanged. Long effect explanations occupy much of the world view. |
| Bottom controls | Fixed icon bar contains wait/clock, examine/magnifier, quickslots (four visible at this scale, including a wand and a stone), and backpack. Backpack opens an icon grid with quantities/equipment state. | Search/rest behavior was not activated because it spends turns. |
| Settings and menus | Pause menu uses the same stone frame and red buttons as settings, panels, and bag. Display settings expose brightness, visual grid, camera follow intensity, screen shake, navigation-bar visibility and landscape. Interface settings expose scale 6×–8×, System Font and Vibration. Toolbar settings expose Split/Group/Center, Quickslot Swapper, Flip Toolbar and Flip Indicators. | Preferences were viewed only, not changed. Main title scene not entered; existing run stayed active. |

## Implications for Arcane Frontier

These are investigator recommendations for design comparison, not approved requirements.

- Give the world most of the screen. Keep a compact, stable portrait with health, focus and active conditions; put full explanations behind it. Unlike the reference's tiny health numbers, maintain readable numeric text at minimum phone size. Effects need shape plus meaning, not color alone.
- Let the player tap a destination and see the hero travel through deterministic tile actions with short interpolation. Stop at the first meaningful new danger and explain the stop once. A visible enemy may be off camera: a compact creature indicator and deliberate recenter control matter as much as the path rule.
- Treat map navigation as observation. One-finger drag and two-finger zoom must never spend a turn, select a tile on release, or cast. Preserve the tile under the pinch midpoint; keep status and spell controls fixed. Offer a simple recenter action after free pan.
- Keep the three prepared spells in stable thumb-reachable positions with their own glyph, short name and resource/range affordance. Wait, inspection, journal and preparation can be smaller utility actions. A permanent physical push control is incompatible with the user's new magic-only interaction direction.
- Use a quiet two-line event strip above the belt and an expandable journal for history. Report consequences and interruptions; omit routine direction/movement narration. A player should see the changed crate, flame or creature rather than read every step back.
- Share one material language across gameplay frames, character sheet, device selection, pause and title menus. The reference succeeds because frame, typography, button and icon treatments belong to one set. Arcane Frontier should establish its own fieldwork/magic materials and spell glyphs rather than import dungeon stone, red buttons or this pixel font.
- Adapt useful settings without reproducing all of them immediately. Recenter, text scale, reduced camera motion and left/right utility placement address this game's phone interaction; six-quickslot swapping is unnecessary with the accepted three-spell kit.

## Curated evidence

- [Gameplay, portrait, log and belt](spd-pixel-gameplay.png)
- [Hero panel](spd-pixel-hero.png), [effects list](spd-pixel-effects.png), [effect explanation](spd-pixel-effect-detail.png)
- [Pause menu](spd-pixel-pause-menu.png), [display controls](spd-pixel-display-settings.png), [toolbar options](spd-pixel-toolbar-settings.png)
- [Panned map with fixed HUD](spd-pixel-panned-map.png), [distant enemy warning and unchanged health](spd-pixel-enemy-warning.png)
- [Hashes, device identity and limits](pixel-manifest.json)

Full unmodified screenshots, idle-only recording, frame extraction script and sampled frames are retained under `.gf/evidence/arcane-frontier/mobile-interface-study/pixel/`. The recording is intentionally not used as movement evidence. This inspection does not establish comfort over a long session, physical two-finger behavior, accessibility quality or the exact danger-stop sequence.
