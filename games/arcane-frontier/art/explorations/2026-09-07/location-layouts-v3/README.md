# Location layout targets — third pass

These three generated layout studies replace the disconnected-room direction of
the earlier dungeon candidates. They are review targets, not accepted production
assets and not evidence that the current renderer implements the layouts.

All three use the same proposed structural grammar:

- continuous cream-stone wall runs with real corners, framed portals and
  authored collapse end caps;
- a single readable, connected circulation surface;
- broad biome systems that cross structural seams before small props or decals;
- workstations attached to walls, foundations, pipes, beds or shelving; and
- bright playable floors with deep values reserved for the inaccessible edge.

They intentionally use different macro topologies:

1. `01-buried-conservatory.png` — branching glasshouse nave, nursery bays and a
   root-breached apse.
2. `02-flooded-archive-vault.png` — looped twin reading vaults around a flooded
   records basin.
3. `03-breached-service-hall.png` — linear maintenance spine around a service
   trench and machinery court.

The implementation pass should reproduce their spatial hierarchy and assembly
logic, not bake any full image into the game or imitate every painted detail.
Exact generation prompts are retained in `prompts.md`.
