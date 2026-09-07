# Magic M1 implementation seam

Status: implementation pending. The canonical rule bodies live behind `../../design/magic-system.md`; [B1 integration](../../implementation/combat-progression.md) adds the accepted recovery/progression contract. Starting product commit is `bd58224`, Conservatory 0.1.4+5 with ordered training and preserved historical simultaneous studies.

## Boundaries

- `Spell` in `lib/game/laboratory.dart` currently contains only `Magic × Form`; `Spell.all` and `content_catalog.dart` populate the lectern automatically. Avoid creating a separate UI-owned spell list.
- `ordered_cycle.dart` and historical resolution have hand-coded Heat/Cold/Force branches. Keep old ruleset dispatch intact. Implement the selected M1/B1 world laws in a new ruleset; no old save should be reinterpreted by new prices or lifetimes.
- `ordered_cycle.dart` currently moves charges by final-position assignment. Entry-trigger traps require per-cell movement events, with death/displacement/Rime canceling the original remaining segments before any endpoint write.
- Production deterministic rules remain plain Dart. The isolated research `tool/magic_research/model.dart` intentionally uses a reduced arena and spell branches; it is an instrument and must not be transplanted as the new production rules engine.

## Target interface

`compileRecipe(knownCapabilities, recipe, ruleset) -> ValidatedSpell | Reasons`

`preview(world, actorId, validatedSpell, targeting) -> ActionPreview`

`resolve(savedWorld, commandId, ActionIntent) -> CycleResult`

`CycleResult` owns committed events, resulting state, next intentions and observation candidates. Preview and resolve use the same geometry/eligibility and packet construction; renderers never apply effects. Inspect can expose known outcome detail while reserving genuinely unobserved material interactions for research. Invalid commands preserve previous state and maintained instances.

A compiled spell references stable IDs and a schema version, one seed, one carrier, zero/one inscription and supported rank; its generated schedule, recipient cap, price and budget vector are derived. A content record cannot supply an arbitrary handler name, script, callback or claimed cheap exposure. Composition compiles to finite typed packets, never a string-to-code expression.

Effect instances carry `instanceId`, `sourceActorId`, `resourcePayerId`, `maintenanceOwnerId`, `targetLocator`, `rootLineageId`, `appliedCycle`, `firstTickCycle`, `remainingTicks`, `intensity` and `rulesetVersion`. Store only fields required for the instance family. Source-instance removal compares IDs, not only target type. Maintain one active owning reference per caster and one protection-family reference per target; replacing either releases the old relationship atomically.

Material properties contain only executable laws: base material, phase transitions, finite fuel, volume/mass, blocking and relevant susceptibility. Contained inventory does not become another area recipient. Perception, quests and research consume committed events through stable domain IDs; they do not subscribe to input buttons or animation callbacks. Discovery reward IDs survive implementation revisions; save migration maps old provenance without paying new rewards.

## First slice and stop

Implement effect instances/geometry/compiler in a new practice ruleset, then Sear, Cool, Impulse, Aegis and a Sear Sigil. Keep Smoulder as a small lifecycle test capability until a playable situation justifies it. None/Gentle/Draw are sufficient inscriptions. Reuse existing materials and the training catalogue, and leave archived six-spell recipes/prices unchanged. No extra elements or campaign progression implementation belongs to that first proof.

Required distinguishing tests before integration acceptance: current six-spell historical behavior and saves; shared preview/resolution geometry including diagonal solid corners; charge entry traces; paid missed casts for both factions; stable actor order; once-per-cycle environment timing; DoT refresh response window; cross-caster Aegis/Sever identity; consumed-before-payload traps; fuel/thermal aggregation; bounded recipient count; monotonic command/event dedupe; knowledge migration; no-Focus exit and two valid world-objective approaches. Include actual browser/mobile status readouts and save restoration when the playable slice exists.

Design selection and simulation results are not played-prototype acceptance, player feedback, release authority or proof of a full campaign.
