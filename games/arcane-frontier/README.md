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
are specified next rulesets; their research instruments are not shipped gameplay.
This personal noncommercial project has no Google Play publishing authorization.

For the next game implementation, start with the [first-playable handoff](docs/implementation/first-playable.md).
It binds the fixed first expedition, starting kit/discovery, interaction flows,
actor/material defaults and the feedback checkpoint before generator expansion.
B1 combat/progression is bound to the completed outcome; biome selection remains
an explicitly tracked dependency. The [open-playtest runbook](docs/implementation/open-test-runbook.md)
orders the subsequent implementation, review and APK/browser delivery tasks.

## Work by subject

| Task | Canonical direction | Technical input |
| --- | --- | --- |
| Magic and effects | [Magic rules](docs/design/magic-system.md) | [M1 integration seam](docs/research/magic-system/implementation-handoff.md) |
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
