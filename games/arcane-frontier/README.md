Production location presentation uses the biome-neutral `LocationRenderer`.
Field Refuge, Buried Glasshouse and Breached Service Court now share the same
close, continuous gameplay scene while selecting distinct registered biomes.
See the [playable prototype contract](docs/design/playable-prototype.md),
[authoring contract](docs/implementation/location-authoring.md) and
[framework handoff](docs/implementation/location-presentation-handoff.md).
Explicit biome selection is required. The atlas study remains diagnostic.

# Arcane Frontier

Start with the [game index](docs/design/brief.md) and
[development status](docs/design/continuation.md), which locate the canonical
Obsidian notes. Read only the subject contracts needed for the task. The
[technical continuation](docs/implementation/continuation.md) locates source,
save boundaries and implementation evidence.

The current private product line is **First Expedition 0.2.0+6**. It adds one
separately saved persistent campaign: a field refuge, the Buried Glasshouse and
the Breached Service Court; six persistent inhabitants; research, preparation,
material consequences, combat, return, development and defeat recovery. The
fixed owner-review world uses inherited-debt/identity while the bounded
three-history/two-transform catalogue is admitted and tested. Historical
Conservatory training and its saves remain separately available.
This personal noncommercial project has no Google Play publishing authorization.
The 0.2.0 evidence and owner test instructions are in
[first-expedition evidence](docs/evidence/first-expedition/verification.md).
The historical presentation rejection and its criteria are in
[gameplay scene feedback](docs/design/gameplay-scene-feedback.md); consult the
[scoped evidence invalidation](docs/evidence/presentation-correction/impact-assessment.json)
before reusing the historical presentation review.
The representative Glasshouse slice has a [bounded contract](docs/design/glasshouse-gameplay-slice.md)
[production presentation seam](docs/implementation/glasshouse-gameplay-slice.md) and
[owner-review record](docs/design/glasshouse-slice-review.md).
Current environment criteria are in [continuous Glasshouse feedback](docs/design/continuous-glasshouse-environment.md).
The [A/B/C production captures and capture-time technical record](docs/evidence/continuous-glasshouse/verification.json) are retained unchanged.
The current owner disposition, placement debt and scope limits are in
[continuous Glasshouse acceptance](docs/design/continuous-glasshouse-acceptance.md).

The [production location-presentation handoff](docs/implementation/location-presentation-handoff.md)
and [reusable authoring guide](docs/implementation/location-authoring.md) are the
only starting points for a new production location. Select an explicit registered
biome, snapshot authoritative geometry, compile that biome's deterministic plan,
then instantiate `LocationRenderer`. The [Buried Conservatory cell framework](docs/implementation/location-framework-handoff.md)
is retained tiled/study provenance, not a production path.
`/#/conservatory-study` reproduces the accepted branching seed 41 slice and lets
agents select the two additional proven families;
`/#/art-study` exposes neutral branching/loop/spine diagnostics. These isolated
routes do not replace training gameplay or load its saves. The rejected cutout
route is retired; [the artwork index](art/README.md) distinguishes accepted,
historical and deferred assets.

## Work by subject

| Task | Canonical direction | Technical input |
| --- | --- | --- |
| Magic and effects | [Magic rules](docs/design/magic-system.md) | [M1 integration seam](docs/research/magic-system/implementation-handoff.md) |
| Combat, recovery and character progression | [B1 contract](docs/design/sustainable-combat.md) | [Implementation seam](docs/implementation/combat-progression.md), [executed findings](docs/research/sustainable-combat/refinement-findings.md) |
| World generation, quests and persistence | [World rules](docs/design/world-implementation-contract.md) | [W2 handoff and fixtures](docs/research/world-w2/implementation-handoff.md) |
| Setting and story content | [Setting](docs/design/world-story.md) | W2 history bindings via the handoff |
| Inhabitant decisions and content | [Behavior](docs/design/inhabitant-simulation-contract.md), [roster](docs/design/inhabitant-starter-roster.md) | W2 actor/knowledge and content-admission seams |
| Interface, input and visual feedback | [Presentation](docs/design/visual-direction.md) | Existing Flutter/Flame source and accepted art |
| Optional local AI | World and behavior contracts | [Optional adapter contract](docs/research/world-w2/ai-implementation-contract.md) |

The design directory contains locators only. Historical receipts and raw research
remain evidence about their named source/version; they do not override current
contracts or approve new gameplay. Old rulesets and saved bytes stay separate.

## Commands

Run from this game's bound linked worktree root, after inspecting its branch and
status. Heavy operations use Kubernetes without a local compilation fallback.

```bash
./tool/gf workflow status arcane-frontier --json
./tool/gf knowledge verify arcane-frontier --json
./tool/gf test arcane-frontier
./tool/gf analyze arcane-frontier
./tool/gf preview arcane-frontier
```

Use the current factory workflow for scoped verification/builds when the requested
change needs them. Android and browser use the same Flutter/Flame source.
