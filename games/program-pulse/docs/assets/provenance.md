# Asset provenance

| Asset | Source | Use |
| --- | --- | --- |
| Food sprite sheets v1–v3 | Original generated artwork created for One Flip Ahead | In-world dishes and table targets |
| Store and launcher icon | Original artwork generated with OpenAI image generation on 2026-09-11 from the prompt “Top-down mobile game app icon for One Flip Ahead: a burger plate on a polished chrome-and-enamel turntable, with the highlighted mustard route leading to a matching burger table and the dim alternative leading to a sushi table; tactile mid-century diner machinery, cream background, teal/red/walnut palette, no words, no border, readable at small size.” | Android launcher, Google Play, and web app icon |
| Feature graphic | Original artwork generated with OpenAI image generation on 2026-09-11 from the prompt “Wide 1024×500 feature graphic for One Flip Ahead: a polished top-down mid-century diner routing machine, burger plate approaching a large tactile chrome turntable, one route glowing mustard toward a waiting table while the wrong route stays dim, cream checker tile, teal enamel, coral red and walnut accents; integrated title ONE FLIP AHEAD, clean premium mobile-game key art.” | Google Play feature graphic |
| Kitchen music base and percussion stems | Original deterministic synthesis from [`tool/generate_audio.dart`](../../tool/generate_audio.dart) | Sample-aligned 120 BPM adaptive gameplay music |
| Eight kitchen feedback sounds | Original deterministic synthesis from [`tool/generate_audio.dart`](../../tool/generate_audio.dart) | Beat, bell, movement, rotation, delivery, failure, success, and menu feedback |

The audio generator is retained so every shipped waveform can be reproduced
without an external service, account, licence, or network request.

Store screenshots are direct captures of the production Flutter/Flame web build
at the Android phone aspect ratio. They contain no composited gameplay or
third-party material.
