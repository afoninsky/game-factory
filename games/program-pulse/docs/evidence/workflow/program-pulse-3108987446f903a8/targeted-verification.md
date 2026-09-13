# Android empty-screen repair verification

- Reproduction and diagnosis: the Android entry point awaited an optional
  `SystemChrome.setEnabledSystemUIMode` platform call before `runApp`, while the
  normal day/night Android window background could resolve to a blank framework
  color. An OEM delay or failure therefore left no mounted Flutter surface and
  no branded indication that the game was starting.
- Repair: the application mounts synchronously, optional system-UI setup runs
  afterward with bounded platform-error handling, and both day/night Android
  launch themes now retain the branded launch drawable until Flutter paints.
- Regression coverage: `app mounting does not wait for Android system UI
  configuration` holds the platform future unresolved and proves the app mounts
  first. `Android day and night launch themes use the branded surface` checks
  both theme variants and both launch-drawable resource variants.
- Scoped verification: `./tool/gf check-game program-pulse` run
  `gf-20260913T094517Z-477414-15919` completed formatting with zero changes,
  static analysis with no issues, and all 77 tests passing.
- Android artifact: `./tool/gf build program-pulse android` run
  `gf-20260913T095326Z-500747-8713` produced host-qualified APK SHA-256
  `7c24273db6fd65f1763cccd932feec75922187b721c79a1989686bdc67efbf5f`
  for package `com.polarthread.one_flip_ahead`, signed by the pinned debug
  certificate SHA-256
  `f20699106294966de1dec8628c2649c8b1f274606c3683a82ee8d4c470297caf`.
- Original Android scenario: after the owner unlocked the configured Pixel 7a,
  a fresh streamed install succeeded and `./tool/gf device smoke program-pulse`
  cold-launched `MainActivity` successfully. Android reported `TotalTime: 1689`
  ms, and the semantic gameplay marker was found with live PID 17353.
- Independent scope review: PASS. The delta is confined to pre-first-frame
  mounting and Android launch presentation. Game rules, input, save data, audio,
  settings, and the production game screen are unchanged and remain covered by
  the passing suite.
- Residual risk: device timing varies by OEM and Android build. The repaired
  invariant no longer makes mounting depend on the optional call, and the native
  launch surface remains visible during any remaining Flutter startup delay.

## Canonical-check repair composite

The first canonical `./tool/gf check program-pulse` invocation correctly failed
four repository tooling suites after detecting that the bound worktree lacked
current runtime-smoke support files and that two test fixtures inherited the
NAS host's group-writable umask. No game check failed. The missing shared files
were synchronized, and the fixtures now set a private umask so their synthetic
immutable receipts satisfy the same permission policy as real evidence.

- `tool/tests/gf-cascade-runtime-scenario-test.sh`: PASS.
- `tool/tests/gf-runtime-failure-log-test.sh`: PASS.
- `tool/test/gf-device-runtime-test.sh`: PASS.
- `tool/tests/gf-release-test.sh`: PASS, including chained successor history.
- Affected game recheck: `./tool/gf check-game program-pulse` run
  `gf-20260913T104127Z-889659-685`, source digest
  `8eddda04254acc780a41df32e9bfedb15b1847e8a86d6e450c21a66fc0fa0584`,
  completed formatting with zero changes, static analysis with no issues, and
  all 77 tests passing.

This is a truthful composite result for the repaired failed suites plus the
affected game checks; it does not relabel the original failed canonical
invocation as a pass.
