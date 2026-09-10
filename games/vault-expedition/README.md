# Knellburrow

An original, offline tactical dungeon crawler for Android, built from the same
Flutter/Flame source used by its browser preview. Explore four generated bell
chambers, recover their seals, choose equipment between depths, and silence the
Bellheart. Death ends the expedition; the next chart starts immediately.

## Play

- Move with the on-screen arrows, adjacent map taps, or WASD / arrow keys.
  Bumping an adjacent creature strikes it. Holding a key never repeats turns.
- Red striped cells mark the next enemy attack. Move away, guard, defeat the
  attacker, or use Pulse to cancel nearby intentions.
- Pulse spends 2 charge and adds 7 pressure. Kills restore charge. Guard reduces
  this turn's combined enemy damage. Salves heal but spend a turn.
- Burial thorns cost 1 health when crossed. The visible pressure threshold
  triggers periodic damage, so supplies and route length matter.
- Stand on the round seal and recover it, then use the stairs. Choose one of
  three upgrades. At depth four, defeat the Bellheart and recover its final seal.
- Tap a distant tile or hold any tile to inspect it without spending a turn.
  Survey gives nearby terrain and enemy descriptions. Pause is always safe.
- Keyboard: Space guard, Q pulse, H salve, E interact, Escape pause.

Settings and the exact current turn are saved after each action. A cold launch
returns to the title with Continue. Backgrounding pauses play and audio. A
completed expedition cannot be resumed; records persist without granting power.
Follow a chart repeats its seed, with route and upgrades still chosen by you.

## Development and evidence

From the dedicated bound worktree:

```bash
./tool/gf check-game vault-expedition
./tool/gf preview vault-expedition
./tool/gf build vault-expedition android
./tool/gf device smoke vault-expedition
```

Dependency resolution, analysis, tests and builds use the repository's mandatory
Kubernetes runner. Android debug artifacts and host identity qualifications live
under `.gf/artifacts/vault-expedition/`. This game has no release signing or
publishing authority. Do not run a delivery path for this local benchmark.

The [model API](docs/model-api.md) defines deterministic rules and snapshots.
`lib/rendering` owns temporal Flame feedback; `lib/ui` owns semantic menus and
controls; `lib/platform` owns local storage, bounded audio and haptics. Runtime
proof and independent assessments are retained under `docs/evidence` and `.gf`.
The high-level design is located by [the brief pointer](docs/design/brief.md).

The mechanic and prototype contract were selected by the principal agent under
explicit delegated user authority. No owner play, Android acceptance, enjoyment,
retention or representative-player comprehension is claimed.

## Asset provenance

All game silhouettes, room textures, title art and Android icon are original
vector drawings in the rendering code / Android drawable. Sounds are original
synthesis from `tool/generate_audio.py`; rerunning it regenerates the bundled
WAVs. Lato and Liberation Serif fonts are bundled under their licenses in
`assets/fonts`. No external dungeon-game source, assets, audio or writing were
incorporated. No new runtime dependency was added beyond Flutter and Flame.
