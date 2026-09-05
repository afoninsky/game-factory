# Route Forge web parity verification

Date: 2026-09-05

Result: PASS

- `./tool/gf check-game route-puzzle`: formatting unchanged, analysis clean,
  and all 30 VM tests passed on the Kubernetes runner.
- `bun test` in `test-catalogue`: 19 tests passed with 0 failures; `bun run
  typecheck` also passed.
- New web identity: `0.1.3+4`; managed archive SHA-256
  `316ce2f7250b7ff48e48a542a7053c8809f3da176d85131a157b2ce7eb59a9da`.
- New Android debug APK SHA-256:
  `9dbb4d0877dc6c86116c54cbd4804bc87bf51f4113e1ed372235ab8a5d2a7a8e`.
- All five web-packaged WAV files have the same SHA-256 as their checked-in
  Android `res/raw` source files.
- The live catalogue defaults to `/games/route-puzzle/versions/0.1.3` and the
  versioned player returns HTTP 200 at `/play/route-puzzle/0.1.3/`.
- Chromium at a 412 x 915 mobile viewport visibly rendered the tutorial and
  controls. Dismissing the guide, selecting a piece, and rotating it caused
  `route_rotate.wav` to play to completion with no media error.
- The runtime probe reported no console problems. Browser haptics remain an
  optional capability and fail safely when unavailable.

The live catalogue reports healthy with two games and five retained playable
versions. Existing published semantic versions remain unchanged. No Google Play
or production mutation was performed.
