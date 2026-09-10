# Arcane Frontier location authors

Read `docs/implementation/location-authoring.md` before location presentation work.
Production rendering enters `lib/location_presentation/core/renderer.dart`
(`LocationRenderer`), exported by `lib/location_presentation/production.dart`.
Select an explicit registered biome; never infer Glasshouse when unspecified.
Keep gameplay geometry, biome rules and deterministic visual placement separate.
The generic compositor must remain biome-neutral. Add biome/planner inputs;
do not copy or fork it. Unsupported needs require an explicit contract extension.

Do not modify authoritative campaign rules, quests, persistence, topology,
walk/collision, camera or HUD to make art fit. Location authors also must not edit
the generic compositor without a separately scoped framework change. The guide
lists exact ownership, asset, clearance, depth, secrecy and evidence requirements.

The old cell/atlas painters and Conservatory study route are diagnostic/historical,
not production guidance. Glasshouse is the sole accepted production biome baseline;
its acceptance does not approve future biomes, Android, release, fun or balance.
Object/decorative composition remains known presentation debt. Preserve historical
rejections and accepted captures. Core changes require review of every registered
biome; placement changes invalidate placement proof; biome-only changes affect
that biome. Tests never substitute for owner visual acceptance.
