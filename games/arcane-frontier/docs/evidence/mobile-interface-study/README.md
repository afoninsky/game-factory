# Mobile interface and turn-order research packet

Date: 2026-09-06. Arcane source baseline: `a82e34a`, private release `0.1.3+4`.
Separate retained worktree: `games-factory-arcane-frontier-p1` on
`codex/arcane-frontier-seeded-expedition`.

This packet contains source/device research, manual rule comparisons and
editable static visual alternatives. It implements no production change. The
[canonical proposal locator](../../design/mobile-interface-concepts.md) owns
the user-facing proposed choices and acceptance contract. Its recommendations
are not owner approval. The user explicitly requested seeing variants before
implementation and subsequently added a comparison of simultaneous versus
individual turns.

## Visual comparison

- [Three alternatives](concepts/comparison.png)
- [A: Field Kit](concepts/field-kit.png)
- [B: Living Grimoire](concepts/living-grimoire.png)
- [C: Conservatory Instrument](concepts/conservatory-instrument.png)
- [A: lectern, character and journal](concepts/family.png)
- [A: pause/preferences](concepts/field-kit-pause.png)
- [Editable static gallery](concepts/index.html), [render/provenance report](concepts/README.md)

All alternatives show the same illustrative scene and resources, using existing
game images/fonts and original editable SVG/CSS controls. The scene is not an
executed gameplay fixture. These are concept images, not a different HTML game.
Ten 390×844 phone surfaces were rendered in Chromium and visually inspected;
all images loaded and no browser errors were reported. The render manifest
checks horizontal bounds; no responsive, text-scale, gesture, semantic or
native validation is implied.

## Source, device and mechanics evidence

- [Current Arcane source audit](arcane-source-audit.md)
- [Shattered Pixel Dungeon source study](spd-source.md) and [source hashes](spd-source-manifest.json)
- [Physical Pixel study](pixel-study.md) and [capture manifest](pixel-manifest.json)
- [Individual-turn scheduler and Arcane comparison](turn-model-source.md)
- [Six manual turn-model scenarios](turn-model-scenarios.md)

Shattered Pixel Dungeon's declared source and Pixel package versions both read
3.3.8 (896), with inspected source pinned to
`7b8b845a76fe76c6b7c031ae9e570852411f56db`. This does not prove a reproducible
APK-to-source build. Exact permanent source citations are in the two source
reports.

Physical observation covers portrait/effects, text, bottom controls and menus,
one-finger pan, short destination travel and a distant enemy warning. Two taps
returned the existing Warrior to the original cell at unchanged HP30/49;
approximately four movement steps advanced time and revealed an enemy. No
preferences, items, installation or app data were changed. True pinch, exact
motion timing and interruption before a distant endpoint are source evidence
only. The retained recording is idle-only, not motion proof.

The turn-model scenarios are manual reasoning over inspected current rules and
explicit counterfactual rules. They are not tests, telemetry or player evidence.
Their optional balance probes (such as a five-HP boar) are unapproved test
candidates; they do not change the current content defaults. Root's integrated
recommendation requires comparing the original values first and does not adopt
automatic HP increases.

## Integration and scope verification

Independent tasks owned source research, physical-device investigation and
concept construction. Root inspected screenshots, current code and both turn
reports; a further read-only source review corrected line anchors and clarified
in-flight saves, corner-safe threats, spell geometry and awareness semantics.

Root's final manifest records proposal identity, exact retained artifact hashes
and the unchanged production baseline. Static evidence was checked for missing
images, stale source hashes and expected phone dimensions. No Flutter tests,
Android build, install, deployment, Play operation, merge or remote push was
performed for this research task; production source/assets remain unchanged.
Gameplay/gesture tests belong to the later selected implementation.

Raw device captures and internal synthesis are retained under
`.gf/evidence/arcane-frontier/mobile-interface-study/`; the official source
checkout is under `.gf/research/shattered-pixel-dungeon/`.
