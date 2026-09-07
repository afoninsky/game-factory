# Targeted verification

Result: PASS for the owner-approved Arcade revision and launcher icon change.

- `./tool/gf test program-pulse`: 72 tests passed. Run `gf-20260907T191136Z-1657587-11958`, source `d95c7e81560652194c96277e5c849503b587ee360f4c0fe6db6946265c833e7d`.
- `./tool/gf analyze program-pulse`: no issues. Run `gf-20260907T191159Z-1657137-12179`, same source.
- Current web preview: healthy, Flutter initialized, source archive `cd3539fb51dfcdeb8fb5ea1e3fb853a672b9817f935b9b023972e97cb853fe23`, product source `948c5a516cb20c5e1549e89925b011389bd6f1abdfe1ca4d9b4d1cc25f154fc3`, artifact SHA-256 `8a615a291c5dd28feb6c85d88c66f5a3ccddbe10a4851f580c2aa2e429fea835`.
- Runtime captures at 353×792 show a dish at the top of the left belt, its later arrival at the source feeder, continued presence when movement begins, and an advance-preparable Arcade turntable.
- `./tool/gf build program-pulse android`: debug APK built. Run `gf-20260907T191218Z-1665172-17941`, product-equivalent source `d95c7e81560652194c96277e5c849503b587ee360f4c0fe6db6946265c833e7d`; APK SHA-256 `740917ba1ef894499f56e13611a8202e74f30675e64e30e8555596182d765795`.
- Store, web, Android source, and APK-contained launcher image are byte-identical with SHA-256 `8dc50a8ed5a6d274f404677d4c664f99065cf4bfbccbf63893fe2cc5a0e3e3fc`. The generated 48 px check remains recognizable.
- Knowledge verification: `VALID_CURRENT`, accepted-note body SHA-256 `5f4c498280b462633f024836f304bdb89b07f9859cdd28f042ea728619d0bcdf`.

Remaining uncertainty: gradual acceleration is structurally verified, but whether
its 0.5% per-delivery slope feels sufficiently subtle over a long real session
remains a player-test hypothesis. No release or Play state was changed.
