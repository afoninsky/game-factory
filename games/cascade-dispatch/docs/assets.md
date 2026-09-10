# Asset provenance and playback

- `assets/art/post-office.png`: original image produced on 2026-09-06 using the
  built-in OpenAI image generator. Source output:
  `/home/codex/.codex/generated_images/01a075ba-29b9-78c3-b4dd-ef7cc75fcc99/exec-aac18a70-4a4e-4824-8022-15f9de5392dc.png`.
  Prompt direction: three chunky coral, teal, and lavender parcels with cream
  arrow address labels, a cozy mailbox, scooter, and plant; premium matte clay
  and paper, warm cream background, no text, interface, faces, or brand marks.
  No external reference image was supplied. Previously used as welcome artwork;
  retained as provenance but no longer displayed after the board-first luggage
  revision replaced it with lightweight local Flutter graphics.
- `assets/fonts/Nunito.ttf`: Nunito variable font from the
  [Google Fonts Nunito directory](https://github.com/google/fonts/tree/main/ofl/nunito).
  Licensed under SIL Open Font License 1.1, retained in `assets/fonts/OFL.txt`.
- `assets/audio/*.wav`: original deterministic synthesis from
  `tool/make_audio.py`; no external recording or music composition sampled.
  Nine effects and one 22.857-second, four-phrase loop, 22,050 Hz mono PCM16.
  Sample peak is capped at 0.38 full scale. Pluck envelopes and filtered foley
  reduce harsh attacks. No network download is required during Android play.
- Parcels, wooden slots, rays, confetti, and Android vector icon are original
  source-drawn geometry. Material icons are supplied by Flutter.
- `store-assets/icon.png`: original image produced on 2026-09-08 using the
  built-in OpenAI image generator, then mechanically resized to the required
  512 × 512 Play asset. Source output:
  `/home/codex/.codex/generated_images/01a0806e-ff97-7a50-b6b9-76773db41aa6/exec-a012afba-c132-4c39-adea-5ad2b35371d3.png`.
  Prompt direction: a premium deep-green, cream, and gold square app icon with
  one stylized suitcase, an `A` luggage tag, and a dispatch arrow; no people,
  brand marks, watermark, or text other than the tag letter. No reference image
  was supplied.
- `store-assets/feature-graphic.png`: original image produced on 2026-09-08
  using the built-in OpenAI image generator, then mechanically resized and
  cropped to the required 1024 × 500 Play asset. Source output:
  `/home/codex/.codex/generated_images/01a0806e-ff97-7a50-b6b9-76773db41aa6/exec-a636669d-b3a8-4fe9-b05e-bba879d42fcb.png`.
  Prompt direction: a wide Cascade Dispatch title treatment beside an airport
  baggage-conveyor puzzle with coral, teal, and lavender suitcases and simple
  A/B/C tags, matching the game's warm cream and deep-green visual identity;
  no people, logos, watermark, or extra copy. No reference image was supplied.
- `store-assets/{ready,holding,cascade}.png`: unedited 1080 × 2400 captures
  from the same Flutter source compiled to web at a 360 × 800 logical viewport
  with 3× device scale. They show the 0.1.1 airport-baggage UI at ready,
  holding, and two-bag cascade states. The always-on Android device remained
  reserved by the retained accepted-prototype handoff, so these captures do not
  claim new physical-device provenance.

## Playback contract

Sound effects and music have independent persisted switches. Effects use a
maximum of four concurrent voices and a 45 ms trigger floor. Effect gain is
−5 dB; music is −19 dB with temporary −26 dB ducking around effects. Ordinary
short effects have ±2% pitch variation; musical result cues retain fixed pitch.

Android loads WAVs from uncompressed Flutter assets using SoundPool and
MediaPlayer. Music does not start over another app's already active music.
Web Audio activates on a player gesture and decodes local bundled assets;
each failed asset falls back independently to silence. Backgrounding suspends
playback; returning resumes only enabled audio. Audio and haptics never change
rules, scoring, saved state, or input availability.

Implementation references:
[Android SoundPool](https://developer.android.com/reference/android/media/SoundPool),
[Android MediaPlayer](https://developer.android.com/reference/android/media/MediaPlayer),
[Web Audio practices](https://developer.mozilla.org/en-US/docs/Web/API/Web_Audio_API/Best_practices).

Technical playback checks do not prove subjective enjoyment, audible balance on
every speaker, or perceived haptic quality. Those remain device-player feedback.
