# Training annex 0.1.3+4 verification

Delivered the [private playable release](https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.3/)
and matching [Android APK](https://games.internal.afoninsky.xyz/downloads/arcane-frontier/0.1.3/apk).
The [catalogue](https://games.internal.afoninsky.xyz/games/arcane-frontier/versions/0.1.3)
retains 0.1.0, 0.1.1 and 0.1.2. The previous 0.1.2 main-script checksum is unchanged.
The contract is located through [training-release.md](../../design/training-release.md).

Source was committed in `e80f3fb` and its implementation receipt in `2bd2473`
before either platform build. [delivery.json](delivery.json) binds source, web,
APK, served script and every retained runtime evidence file. No Play operation,
remote Git push, new SDK, capability or dependency was introduced.

| Check | Evidence and result |
| --- | --- |
| Scoped Kubernetes verification | [Full log](scoped-check.log): 99 tests, clean analysis and formatting; [prototype READY](prototype-verification.log). |
| Shared rules | Registry census, every creature alone/in trios in every room, visible safe spawns, six-room reachability, all materials, placement rejection, props/gates/fire, three trap constructions, two course returns, enemy phases/conflicts, reset isolation and legacy serialization. |
| Save adapters | [Two Node checks](save-bridge-tests.log) prove separate browser storage/locks and unsupported-lock refusal. Training session tests cover failed setup, lost acknowledgement, concurrent action/background and exact restore. |
| Real browser interaction | [Journey](browser-checks.json): device preparation/placement, physical Heat/Cold, room reset, menu/resume, connected walking, materialization, six viewport sizes and cold page restore. |
| Real combat | [Six-step fight](combat-checks.json): boar windup and charge deal 2 HP, recovery permits Heat, Force interrupts the next windup, final Heat defeats it. Hero ends at 4 HP/9 focus. |
| Independent review | [Assessment](independent-assessment.md), [30-promise ledger](coverage-ledger.md), [exact audited hashes](audited-artifacts.json). Six affected facets pass with no unresolved blocking findings. |
| Independent runtime failures | [Browser checks](independent-browser-checks.json) cover occupied-prop rejection, failed/lost-ack saves, cold restore, sound activation and confirmed corrupt-save replacement. [Artwork retry](artwork-recovery-checks.json) locks gameplay while missing and restores the same world after retry. Zero page errors. |
| Pixel Android | [Checks](android-checks.json), [smoke](android-smoke.log), [lifecycle](android-lifecycle.json): pinned tools/signer and installed APK checksum verified; inactive menu actions, Test, changed repertoire and saved Wait work on Pixel 7a/Android 17. An actual route stops after one tile when Android Settings opens; background and resumed save bytes remain identical. A new process restores the full save; fresh Wait advances once. |
| HTTPS delivery | [Readback](catalogue-checks.json): all four versions return 200; served JS and downloaded APK match qualified artifacts. The catalogue iframe and direct Test launch run; a fresh action saves once. All browser requests remain on the hosting origin. |

The menu keeps artwork across the full display and places controls in an
unobstructed fold pane. At large text sizes compact spell ranges use readable
single digits; narrow training layouts retain compass/pause and put journal
access at the top of the room guide. Required creature art has a retry surface.
Training data uses its own schema/slot; the eight original studies remain in
their existing archive and storage path.

The native baseline was a fresh installation, so historical native-save upgrade
preservation is supported by source and compatibility tests, not this device
journey. Physical TalkBack/controllers, native audible output and sustained
performance were not qualified. Browser sound activation is observed; subjective
audio quality is not. The menu backdrop is static. Owner play, learning, fun and
long-term balance remain unmeasured.

Selected captures: [menu](menu-landscape.png), [phone menu](menu-phone.png),
[arena](arena-phone.png), [crate fire](crate-fire.png),
[catalogue](catalogue-release.png). Full logs, probes and native captures remain
under `.gf/evidence/arcane-frontier/training-*` in the persistent bound worktree.
