# Generated asset provenance

The production assets were generated with the built-in OpenAI image generation tool on
2026-09-11 for the owner-requested Pocket Garden Diorama revision. They are
original project assets with no external source images.

## `assets/images/sunlit-garden-backdrop.png`

- SHA-256: `969adade3c2191749a3f03efb6f5ca20af310102745d30d3e8b18be5204a0705`
- Generated source: `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-66a77653-b74b-41d1-86ee-4f32f75f106c.png`
- Prompt: `Production portrait mobile-game backdrop for Fuse Garden: a lush, cheerful, slightly top-down sunlit backyard garden with dense shrubs, fruit trees, flower borders, stones and small gardening details framing a generous calm central clearing; polished stylized 2D casual-game illustration; natural greens with coral, yellow, lavender and blue accents; no people, animals, buildings, UI, grid, text, logos or watermark; avoid dark palettes, photorealism, dashboards and central clutter.`

## `assets/images/season-result-card.png`

- SHA-256: `c81bb27b5b25d22ed7a8351f3080f8d400bcea777931d65e2fc4f119cce5a816`
- Generated source: `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-aa1a6673-7b0c-47c9-afc7-09293127b8c0.png`
- Prompt: `Opaque production result-card background for Fuse Garden: a vertical warm cream parchment plaque with subtle wood rim and a border of leaves, vines, daisies, cosmos, lavender and golden flowers; polished stylized 2D casual-game illustration matching the sunlit garden; quiet light center for overlaid dark-green content; no text, logos, watermark, people, animals or checkerboard pattern.`

## `assets/images/garden-bed-texture.png`

- SHA-256: `895a6549a09e9f1de66cf77e33c5e9cb458c5f52c5b114f236578a743989e515`
- Generated source: `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-acab5b9b-3281-4633-ba3e-807e82ac2099.png`
- Prompt: `Production portrait mobile-game environment texture for Fuse Garden: one continuous slightly elevated living nursery bed with rich cultivated soil, soft organic mulch, shallow curved furrows, clover, moss, fallen leaves, fine roots and small pebbles; calm usable center with detail concentrated around a greener perimeter; original hand-painted dimensional casual-game art, warm sunlight from the upper left; no plants, flowers, characters, text, UI, grid, square cells, chessboard, roguelike tiles, logos or watermark.`

## Transparent gameplay objects

The following production objects were generated independently on a transparent
alpha background. Every plant prompt requested one complete plant, including
its stem, leaves, and small soil mound, in original hand-painted dimensional
casual-game art with warm upper-left sunlight and no tile, text, character,
logo, trademark, or watermark.

| Workspace asset | SHA-256 | Generated source | Prompt subject |
| --- | --- | --- | --- |
| `assets/images/plant-mature-coral.png` | `a266a8d8c4e0410f506aa18f7cefff3ee04a1b456b65d384b0a247911f1d1c2d` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-8d595b46-4317-4b27-b62a-9233b6f7824e.png` | `One complete mature coral zinnia plant.` |
| `assets/images/plant-mature-pink.png` | `bed0256081eabfa9b83173dfb450b2495ae9200a7233a0d88e3e527e24b98fdb` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-122893c1-a548-48ae-9b2d-38dca12c80f7.png` | `One complete mature garden-pink cosmos plant.` |
| `assets/images/plant-mature-purple.png` | `9ddc6ff103d353998507e2cc8aa94c3854c26ee58a8127d757758b59dbf709b0` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-92a0215d-5037-4d59-bad3-e7782d1eb364.png` | `One complete mature purple coneflower plant.` |
| `assets/images/plant-mature-blue.png` | `adf7a9c1f33d55d385746b28a94c1d0c039a0bc6a071c15f2d9fe3682fb74cd2` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-e3fa1bf4-0831-4621-a0b2-7cc35bd77b84.png` | `One complete mature blue cornflower plant.` |
| `assets/images/plant-mature-yellow.png` | `a65270cda344e6f85bd9d88ac96d78a136f4c526c3f68fd234ba264fd050b63d` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-f3d9291a-06a6-41d3-9ae6-c13d58d9ec76.png` | `One complete mature yellow rudbeckia plant.` |
| `assets/images/plant-young.png` | `25675493f446394252080889ef2b9ae372eb3aa9c68115496613fdb953dd5316` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-5a4d9408-6568-4592-a356-d64562d253e1.png` | `One closed coral-and-green flower bud on a curved stem with four leaves and a small soil mound.` |
| `assets/images/ash-mound.png` | `255f321449fbeaea9d41f8d14f98a46f5934b3ba97458aa51ec1a45a98ad64ad` | `/home/codex/.codex/generated_images/01a08fa0-d010-78d2-a2e7-b2ebb53e50e7/exec-c57faef2-d88f-4973-a7d2-cd0e44189356.png` | `One low organic mound of burnt soil and ash with a broken charred stem, dead leaves, and charcoal fragments; no fire or smoke.` |

Two generated sprite-atlas experiments were rejected before production use:
their generated backgrounds were not genuinely transparent. No checkerboard or
gradient-backed sprite output is referenced by the application.

The full-screen backdrop and garden-bed texture are decorative and never
communicate gameplay state. The result card remains behind high-contrast
semantic Flutter content. Gameplay plants and settled ash use the transparent
raster objects above; deterministic state chooses their position and growth
stage. Vines, forecast, danger, focus, touch feedback, and short-lived particles
remain code-driven so timing, reduced-motion behavior, and non-color cues stay
deterministic.
