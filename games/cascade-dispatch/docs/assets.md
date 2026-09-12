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
- `docs/design/assets/toy-terminal-target.png`: original visual-direction image
  produced on 2026-09-11 using the built-in OpenAI image generator with the
  prior current-source dense-board capture as a reference. Source output:
  `/home/codex/.codex/generated_images/01a09125-3902-7122-90e9-4bd76ba44dbd/exec-34bc940c-645b-4aa1-b53e-5e77377b6264.png`.
  It is retained only as a design target, not runtime or product evidence.
- `store-assets/icon.png`: original image produced on 2026-09-11 using the
  built-in OpenAI image generator, then mechanically resized to the required
  512 × 512 Play asset. Source output:
  `/home/codex/.codex/generated_images/01a09125-3902-7122-90e9-4bd76ba44dbd/exec-7578400f-e5f3-4e7b-9fc3-98932f79e1af.png`.
  Prompt direction: one coral toy suitcase with an `A` tag and arrow on the
  navy/amber conveyor, using the exact flat-dimensional runtime palette and a
  warm ivory airport background. The prior icon and current runtime capture
  were supplied as references.
- `store-assets/feature-graphic.png`: original image produced on 2026-09-11
  using the built-in OpenAI image generator, then mechanically resized to the
  required 1024 × 500 Play asset. Source output:
  `/home/codex/.codex/generated_images/01a09125-3902-7122-90e9-4bd76ba44dbd/exec-ae80d126-c982-4e72-ba1b-21f4a85d635f.png`.
  Prompt direction: the Cascade Dispatch title beside the warm toy terminal,
  navy/amber conveyor, coral/teal/violet luggage, A/B/C gates and the amber
  next-flight focus chain. The prior feature graphic and current ready/cascade
  runtime captures were supplied as references.
- `store-assets/{ready,holding,cascade}.png`: unedited 1080 × 2400 browser
  captures from the healthy same-source production Flutter preview on
  2026-09-11. They show current ready, holding, and cascade states; they are
  truthful runtime media but do not substitute for Android device review.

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
