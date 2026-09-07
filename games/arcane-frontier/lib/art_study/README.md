# Retired cutout compositor

Historical source for the rejected pre-grid experiments. The application route
`/legacy-art-study` is removed and its `assets/images/seamless_study/` bundle is
excluded from Flutter packaging. These files are retained with their historical
tests to explain earlier evidence; they are not the reusable location framework.

Do not add biomes or new room cutouts here. Extend `lib/location_framework/` only,
following `docs/implementation/location-framework-handoff.md`.

`tool/capture_art_study.mjs` and `tool/export_{seamless_art,dungeon_art,layered_interiors}.py`
are historical reproduction tools for these experiments. The retired route will
not run without deliberately restoring the old experiment; never restore it as
a prerequisite for using the accepted kit.
