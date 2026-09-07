# Arcane Frontier

Start with the [game index](docs/design/brief.md) and
[development status](docs/design/continuation.md), which locate the canonical
Obsidian notes. Read only the subject contracts needed for the task. The
[technical continuation](docs/implementation/continuation.md) locates source,
save boundaries and implementation evidence.

The latest documented private product is **Conservatory 0.1.4+5**: six connected
training areas, the selected Conservatory Instrument interface and ordered
training cycles. [Delivery evidence](docs/evidence/conservatory-ordered/verification.md)
binds the source and device/browser checks. M1 magic and the W2 persistent world
with B1 combat/progression are specified next rulesets; their research instruments
are not shipped gameplay.
This personal noncommercial project has no Google Play publishing authorization.

The accepted location foundation is the [Buried Conservatory cell framework](docs/implementation/location-framework-handoff.md).
Use the [reusable authoring guide](docs/implementation/location-authoring.md) to
create and verify branching, loop or spine locations from the same cell kit.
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
