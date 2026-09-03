# Asset provenance

| Asset | Source | Use |
| --- | --- | --- |
| Food sprite sheets v1–v3 | Original generated artwork created for One Flip Ahead | In-world dishes and table targets |
| Kitchen music base and percussion stems | Original deterministic synthesis from [`tool/generate_audio.dart`](../../tool/generate_audio.dart) | Sample-aligned 120 BPM adaptive gameplay music |
| Eight kitchen feedback sounds | Original deterministic synthesis from [`tool/generate_audio.dart`](../../tool/generate_audio.dart) | Beat, bell, movement, rotation, delivery, failure, success, and menu feedback |

The audio generator is retained so every shipped waveform can be reproduced
without an external service, account, licence, or network request.
