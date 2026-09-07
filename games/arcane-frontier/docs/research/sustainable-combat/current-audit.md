# Current system audit

Evidence: source inspection and retained research-output inspection, 2026-09-07.
No new simulation or owner play. Paths below are relative to this game's root.

## Production versus design

The README identifies private Conservatory 0.1.4+5 as the playable baseline.
M1 magic and W2 persistent world are next implementation contracts.

| Surface | Production source fact | M1/W2 design fact |
| --- | --- | --- |
| Player resource | 12 Focus; Touch 1, Line 2; no field recovery | 12 Focus; footprint/exposure prices; explicit refuge recovery |
| Enemy resource | Actor has no Focus; attacks use behavior phases | Finite profile Focus; same spell compiler/prices |
| Depleted player | Cast rejection; move/Wait/Inspect/eligible interactions remain | Mundane world approaches and retreat; no field recharge |
| Depleted enemy | Cannot occur | Declared contact/work/move/withdraw; some bodies intentionally cannot attack |
| Progression | No XP, levels or scaled attributes | Seen/understood/applied discoveries and unique milestones; no kill XP |

Production references: `lib/game/laboratory.dart:165` (price), `:212` (Actor),
`:309` (Focus), `:551` (save cap), `:742` (validation), `:772` (magic-only object
displacement), `:799` (player strike/recover rejected), `:1188` (no XP).
`lib/game/ordered_cycle.dart:57` owns spell effects, `:170` enemy actions, and
`:249` rejects enemy `cast`. `lib/input/field_controller.dart:128` owns Inspect.

The ordinary mob repertoire is already physical/phase-based in production:
1-damage contact; boar windup/charge 2/recover; sentinel windup/ray 2/recover.
That recover action is a phase transition, not resource gain. See
`lib/game/inhabitants.dart:75` and `lib/game/content_catalog.dart:30`.

## Why the concern is justified

The same player pool buys both attacks and material manipulation. Twelve Focus
buys twelve historical Heat Touch casts or six Heat Line casts. A production
6-HP sentinel requires three unresisted hits: 3 Focus at Touch or 6 at Line,
before exploration, misses or defense. This is arithmetic, not measured pacing.

Training resets restore HP/Focus and the practice room, including when preparation
or setup changes. Those are legitimate practice controls, not a persistent
expedition economy (`lib/game/training.dart:337`, `:398`, `:418`, `:514`). Tests
explicitly prohibit Wait regeneration (`test/game/laboratory_test.dart:412`,
`test/game/training_test.dart:265`).

Historical `force-wall` requires defeating its defender. With Focus zero, no
damaging terrain and no player ordinary attack, movement/Wait cannot complete it.
This is a deduced unwinnable state, not a newly played reproduction
(`lib/game/fixtures.dart:177`, `lib/game/laboratory.dart:1188`).

M1 makes range/coverage more costly: Sear Touch 1, Line 3; Impulse Touch 2, Line 6.
A larger reservoir alone delays the same depletion. W2 refuge-only recovery also
lets the player refill while offsite inhabitants stay depleted. Repeated refuge
trips can therefore replace combat mastery; existing notes call this a pacing
risk. These are design consequences, not observed campaign telemetry.

## What prior research actually established

`tool/magic_research/model.dart` is explicitly an isolated 7x4 cardinal arena,
not production. Its enemy casts consume Focus; exhausted casters approach and
contact-strike. It still lacks free player offense or field recovery.

The final retained `docs/research/magic-system/policy-results.json` contains
1,728 trials, three kits, nine policies, 64 identical seeds and a 20-cycle horizon.

| Policy / kit | Victories / 64 | Unwon at zero Focus |
| --- | ---: | ---: |
| Adaptive Sear/Impulse/Aegis | 51 | 11 |
| Adaptive Sear/Smoulder/Cool | 52 | 0 |
| Adaptive Sear/Sigil/Burst | 47 | 8 |
| Repeat Sear, in each kit | 55 | 0 |

Movement-only retains full HP on all seeds: six hazard victories and 58 unfinished
horizons per kit. These figures expose weaknesses in the old research instrument
and tested encounters; they do not prove future balance or an optimal policy.
The adaptive policy did not outperform repeated Sear on victories.

W2 research demonstrates abstract zero-Focus dry routes and ordinary endings
(`test/research/world_system_test.dart:65`, `:107`), not a safe campaign under
actual combat. The W2 handoff requires replay with the future real reducer.

## Integration implications

Preserve old simultaneous and ordered saves/prices. Add a separately versioned
ruleset only after selection; do not loosen old save caps and reinterpret them.
Use plain Dart rules; shared geometry, legal actions and typed packets remain
the foundation. Research models are instruments, not production replacements.

Future tests must cover player and every admitted body at zero Focus, paid misses,
Channel before/after each actor opportunity, maintained ownership, death and
reload, chained encounters separated by exploration, discovery reward dedupe,
and paired species tiers with unchanged base stats. The old 12-cycle single-mob
policy test cannot establish those properties.
