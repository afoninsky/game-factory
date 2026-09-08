# First Expedition implementation

First Expedition 0.2.0+6 is a bounded, persistent campaign built beside the
historical Conservatory training rules. The owner-facing Begin action always
creates the approved `inherited-debt` / identity review world. The portable
catalogue also admits all three histories and both horizontal transforms for
production tests and later explicit world selection; the player flow does not
pretend that it generated a new adventure.

## Production boundaries

| Source | Responsibility |
| --- | --- |
| `lib/campaign/campaign_content.dart` | Versioned manifest, deterministic SHA-256 counter admission, truthful 32-attempt fallback and semantic binding of three reusable location families. |
| `lib/campaign/campaign_model.dart` | Plain-Dart authoritative state, previews and one ordered command reducer. Rendering and callbacks do not mutate facts. |
| `lib/campaign/campaign_session.dart` | Save-before-publish, exact command retry, ambiguous-write reconciliation and lifecycle ownership. |
| `lib/campaign/campaign_renderer.dart` | Read-only composition over the accepted Conservatory tile layers plus dynamic actors, materials, objects, intentions and route preview. |
| `lib/ui/campaign_screen.dart` | Responsive touch-first command staging, semantic controls, grimoire/journal, settings and explicit recovery. |
| `lib/platform/campaign_save_store_*` | Campaign-only native file and browser key/lock. No training or study import. |

`CampaignRules.preview` and `CampaignRules.apply` are the only game-fact command
boundary. A caller supplies a unique command ID and expected revision. Apply
revalidates the preview, pays once, resolves saved inhabitant intentions in
stable order, resolves one local environment boundary, records observations and
publishes the next intentions. Identical command replay returns its receipt;
different payload reuse and stale revisions are rejected without mutation.

## Bounded game content

The retained world contains one refuge and two expedition sites. The refuge has
the archive, preparation bench and recovery cot. The loop glasshouse contains
Mera, a custodian sentinel and Ash-bark warden, two conserved water units, a
valve, finite timber and a three-HP nursery specimen. The spine court contains
a rootbound sentinel, Sile and the ceramic porter, the occupied-state gate,
unique fragile paper, anchored records and the ordinary counterweight.

The 12-entry rank-I compiler catalogue contains the eight base recipes, three
Gentle Sear variants and Draw Impulse Line. Seven recipes are initially known
and exactly three are prepared. The counterweight's paid blocked/open outcomes
award one understanding identity and learn Draw once. Sear/Cool transform the
same finite material units, Gentle suppresses direct actor harm while retaining
material heat, Impulse uses an explicit landing, Sear Sigil arms after casting,
and Aegis has one pool, one maintained owner slot and a two-subsequent-boundary
lifetime. Smoulder remains a non-player test capability as approved.

Two independent investigations supply the complete return loop. The divided
spring requires recorded construction, a valid conserved allocation and Mera's
affected interest; its nearby declaration persists preserve, restore or (only
with intact hardware) share. The exact historical → starting modes are
left→right, right→left and left→right for rescue closure, broken sharing and
inherited debt. The Field Atlas requires court history, Sile's interest, a
body/thermal or Force contrast and the one secured paper ID, then persists a
private, practical-public or named-community disposition. Each award is
deduplicated, reaches the bounded level thresholds and preserves the world for
another outing. Combat is optional but real: territorial grace,
published attacks, physical Contact, typed modifiers, finite Focus, paid
player and inhabitant Channel, explicit no-reward Wait, damage, defeat, cargo
loss and explicit refuge recovery share the same cycle and save boundary. Sile's
bounded gate request preserves her already-published action, then walks and
operates through the ordinary saved selector; blockage never teleports her or
manufactures a gate state.

## Save and compatibility contract

The campaign envelope is `arcane-frontier-campaign-save-v1` with rules version
`m1-b1-w2-first-playable-v1` and content version
`af-first-expedition-2026-09-07-v1`. It serializes the exact manifest, local
cycles, actors/intentions, resources, materials, cargo location, exploration,
knowledge, quests, awards, progression and command receipts.

- Web: `arcane_frontier.campaign.v1` with writer lock
  `arcane_frontier.campaign.writer.v1`.
- Android: `campaign-v1.json` through channel
  `arcane_frontier/campaign-save-v1`.
- Ordered training: unchanged `arcane_frontier.training.v2` / `training-v2.json`.
- Historical studies: unchanged `arcane_frontier.p0.3.v1` /
  `laboratory-p03-v1.json`.

Loading validates schema/rules/content and every state invariant. Corrupt or
future bytes are retained and mutation is blocked. A failed write is read back:
new bytes publish once, confirmed old bytes permit an exact retry, and unknown
bytes require reload. Backgrounding waits for durable work before releasing the
single-writer lease; resume reloads rather than replaying input or travel.

## Authoring another admitted location

Use the [location authoring guide](location-authoring.md), create one
`ConservatoryLayers` family, convert it through
`ConservatoryGameLocationAdapter`, and bind gameplay roles as `BoundPoint`s.
Generation must finish before population. Reject any role that is duplicated,
off the walk set or unreachable. Keep structural collision in the construction;
model only declared dynamic blockers in the reducer. Render the same layers and
convert transformed display taps back to authored cells before previewing.

Adding a fourth topology, biome, multi-cell runtime prop or another campaign
requires a new typed contract and distinguishing tests. Do not copy a screenshot
or maintain a second visual navigation mask.

## Verification entry points

Run from the bound Arcane Frontier worktree:

```bash
./tool/gf knowledge verify arcane-frontier --json
./tool/gf format arcane-frontier
./tool/gf analyze arcane-frontier
./tool/gf test arcane-frontier
./tool/gf preview arcane-frontier
./tool/gf verify arcane-frontier --profile prototype
./tool/gf build arcane-frontier web
./tool/gf build arcane-frontier android
```

The retained proof, artifact hashes, manual visual review and owner playtest
boundary are in `docs/evidence/first-expedition/`.

## Deliberately deferred

There is no wildlife expansion, endless campaign, backend, analytics,
monetization, local runtime model, extra biome catalogue, world library or seed
picker. The bounded catalogue has no player-facing selection until a later
product decision. Optional audio remains supplemental; all essential state and
threat information is textual or semantic.
