# Sustainable combat investigation

Date: 2026-09-07. Source baseline: `c6891ca46b43e7e083f108084cc041ffb7ea4924`.
Worktree: `/home/codex/projects/games-factory-arcane-frontier-balance`, branch
`codex/arcane-frontier-balance`, bound to `arcane-frontier`.

## Scope and stopping point

The owner requests a deeper review of sustained magical combat/exploration,
depleted player and inhabitant actions, same-species difficulty, and possible
XP/levels/characteristics. Research and an independently challenged, implementable
proposal are the present outcome. No gameplay rewrite, save conversion, build,
deployment or publishing is part of this investigation.

Success means all four owner questions have precise answers; the resource loop,
recovery timing, exploration escape, enemy fallback, progression identity and
challenge contract are explicit; alternatives and exploit cases are examined;
facts, arithmetic, proposals and missing player evidence are distinguishable.
The prototype scope and its acceptance measurements must be ready for review.

The proposed change is `core-mechanic` if selected: affected facets are `rules`,
`balance-generation`, `controls`, `content-onboarding`,
`platform-lifecycle-save`, and `material-experience`. This investigation creates
no approval or observation of the proposed system in play. Existing M1/W2 bodies
remain current; the new proposal is not an amendment until selected.

## Concurrent work and knowledge

The game's shared workflow belongs to the environment asset study, goal
`arcane-frontier-59417ef636f40e01`. A bounded `workflow begin --goal design-approved`
was rejected with `another workflow goal is unfinished; resume or transition it
before beginning a new goal`. Preserve that other task's journal and preview.
This local record retains the investigation for later workflow intake; it is not
a fabricated completion receipt. The collision does not prevent research.

Main's roster pointer was behind the already classified wildlife catalogue.
Restore only that pointer from `812ca19a23b9a9f0b89df52d0fd8eb9f7f5422a8`.
`./tool/gf knowledge verify arcane-frontier --json` then returned `VALID_CURRENT`
before consuming the high-level contracts. No roster body was changed.

The high-level mutable proposal has one owner in Obsidian, located by
`../../design/sustainable-combat.md`. This directory stores audit, review and
verification evidence, not another mutable design body.

## Method and evidence limits

Three independent research branches audited production/research behavior,
primary-source resource models, and progression/encounter design. The parent
integrates their findings and owns the canonical proposal. Subsequent reviewers
challenge the concrete proposal for rule ordering and strategy exploits.

The minimal-rules method is applied to this bounded subsystem: compare three
resource architectures, run separate rule/strategy critiques, and retain manual
traces and exact accounting. A new-game candidate funnel is inapplicable to the
already established exploration game.

This is documentation and design work. No new game simulation or runtime test
has been run. Existing M1 microarena outputs are inspected historical results,
not campaign evidence. Arithmetic and manually traced examples are explicitly
limited to their stated assumptions. No balance, fun, retention or usability
claim may be inferred from these alone.

Verification: source references, old evidence summaries, note/pointer identity,
body hashes, local links, independent critique and `git diff --check`. Product
tests, analysis and Android/web builds are unnecessary for a documentation-only
proposal; they become necessary during implementation. No new dependency.
