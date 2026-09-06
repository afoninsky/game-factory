# Program Pulse catalogue artifact verification

Date: 2026-09-05

Result: PASS

- `./tool/gf check-game program-pulse`: formatting unchanged, analysis clean,
  and all 57 VM tests passed on the Kubernetes runner.
- New web identity: `0.1.2+3`; archive SHA-256
  `7350742eb9fbcb7b51155d0082833959691aa7472ebb1ef3d4909c4172bd4155`.
- New Android debug APK SHA-256:
  `189a9c9f0e40ce082437a13c8f21e6c3661995b7193510e81b4686b5b9ef454e`.
- All ten web-packaged WAV files have the same SHA-256 as their checked-in
  Android `res/raw` source files.
- The live catalogue defaults to `/games/program-pulse/versions/0.1.2` and the
  versioned player returns HTTP 200 at `/play/program-pulse/0.1.2/`.
- Chromium at a 412 x 915 mobile viewport visibly rendered the title, subtitle,
  and all launch controls. After PLAY and ARCADE, `kitchen_ui.wav` played and
  both `kitchen_music_base.wav` and `kitchen_music_percussion.wav` were active
  with advancing playback positions and no media errors.
- The runtime probe reported no console problems.

The managed preview reused the already verified product-identical web output;
the live catalogue check above exercised the newly versioned `0.1.2+3` archive
itself. No Google Play or production mutation was performed.
