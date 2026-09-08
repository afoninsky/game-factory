# First Expedition 0.2.0+6 — acceptance-readiness evidence

The fixed first expedition is independently verified and ready for owner
playtesting. This evidence does not assert owner acceptance and does not open a
release or publishing boundary.

## Frozen identity

- Product source commit: `1d87604618f64c0537125ed177536678b578f48d`
- Build snapshot: `5afa906e46060165658b36b8c0a2af7712b24d398934b15aeaf7f253005b37f3`
- Workflow product-source fingerprint: `4e5cd39d18df5b94489c6b6f5199917b225879d5e95416a54933639e2ecf6988`
- Same-source web fingerprint: `cb67be664cfb91f9c2a6fc8d31b56a54227ee5efc431f35a9e2c082dece6ac85`
- Rules/content/generation: `m1-b1-w2-first-playable-v1` /
  `af-first-expedition-2026-09-07-v1` /
  `af-sha256-counter-2026-09-07-v1`
- Campaign envelope: `arcane-frontier-campaign-save-v1`

Exact artifact paths, hashes, package, version and signer are in
`artifact-manifest.json`.

## Canonical checks

| Check | Result | Durable identity |
| --- | --- | --- |
| Focused final test | PASS — 312 tests | `gf-20260907T221820Z-2456982-20183`, log SHA-256 `a07f267d5342deeb4ebde3b2b77e81f681c584c0c7427955194713f9cf26baf8` |
| Final static analysis | PASS — no issues | `gf-20260907T221920Z-2457477-32118`, log SHA-256 `2c241475d6bfa8ac5a8950ce5faab4a4ad59303f8d29d6b3ca8384b7169ad9e0` |
| Canonical `gf check` | PASS — offline repository/tooling suites, 76 files formatted with 0 changes, no analysis issues, 312 tests | `gf-20260907T223712Z-2457896-14689`, log SHA-256 `92f5dcbfc01aa53d9901783aa150209077ff0abe7a46d7fdf7025f9263c69479` |
| Android debug build | PASS | `gf-20260907T223922Z-2724187-11429`, log SHA-256 `8e06205a41f4a21d4f4b548bce398414643e0ff24974c35411cf926c00e63db2` |
| Web release build | PASS | `gf-20260907T224439Z-2728045-20971`, log SHA-256 `214bcf6bf36e22ca44fe9016323138990d725fa95a36cb24bc062b0557a4be89` |

All compilation, analysis and Flutter tests used the canonical remote execution
path. The canonical check covers production reducers and integrated widgets as
well as the research instruments. Relevant production coverage includes
combat/resource pressure, targeting, blocked actions, duplicate commands and
awards, actor-relative perception, quests, persistence faults, lifecycle,
historical saves, every history/transform family, and the complete bounded
expedition path.

## Same-source browser proof

The retained web archive is verified and is serving at
`http://192.168.1.110:48591/`. HTTP and Flutter runtime checks pass and its
web-source fingerprint is current. Two 390×844 capture suites exercise menu,
begin, refuge, departure preview, site overview and route preview through the
same Flutter source:

- `browser/glasshouse/`: loop architecture and living glasshouse system;
- `browser/service-court/`: spine architecture and breached service system.

Each browser probe found seven visible semantic controls, no undersized visible
semantic controls and no runtime error. The images were manually reviewed rather
than accepted from those numeric checks alone.

## Physical Android proof

The canonical APK was independently host-qualified, installed on the configured
Pixel 7a without uninstalling or clearing data, cold-launched and smoked. The
installed `base.apk` hash exactly matched the retained APK. The fixed build then
completed Begin, force-stop/Continue, Glasshouse warning and combat pressure,
defeat, explicit recovery, Service Court traversal, exit, return and
save-before-menu. The final blocked zero-step route was also exercised without a
crash or save mutation. Full checkpoints and image hashes are in
`device-results.json`.

Historical training stores remained byte-identical:

- training-v1: `5fc51962f4cf35f673becd0626b1cd21ffd1a675a6e50cb9a2b3f3c4594cc5fc`
- training-v2: `777aed02043d5305ffa6d85c58d1b6d4ecbf72f298a4cbecad352c80c5b3bf4e`

The device was left at the player menu with Continue and Begin available.

## Knowledge, capabilities and scope

All 16 canonical high-level knowledge pointers verified `VALID_CURRENT` against
their vault sources. Capability inventory is `local_only_no_sdk`; direct runtime
dependencies are Flutter and Flame, the Android manifest requests no permission,
and forbidden dependency/source probes passed (inventory SHA-256
`299dd6564587c53c6f20309c786b74fad1bb99d0c41cb5a31a9e4c7baed86b25`).

No release state was initialized for `0.2.0+6`, as required by this bounded
development task. Google Play, release signing, store listing, monetization and
production-release work were not started.

## Remaining limitations

- Owner/target-player appeal, comprehension and replay pull are unknown until
  the exact-artifact playtest receives a disposition.
- A manual TalkBack session, a hardware-controller session and a manual
  landscape device session were not run; semantic, alternate-input, 2×-text,
  reduced-motion and common-phone behavior are covered by automated tests.
- Full-map phone overview keeps individual map glyphs compact. Named points,
  selection copy and action cards provide the corresponding textual detail.
- Content is the deliberately bounded W2 first expedition: three histories, two
  transforms, one refuge and two sites. Endless play, wildlife expansion and
  additional biome catalogues remain deferred.
- The optional Honor owner-review handset was offline; this does not invalidate
  the configured Pixel proof. The fixed APK and healthy browser build remain
  available for owner play.

The only remaining gate is the non-leading owner playtest and one exact
GO / CHANGE / PIVOT / KILL disposition for this artifact.
