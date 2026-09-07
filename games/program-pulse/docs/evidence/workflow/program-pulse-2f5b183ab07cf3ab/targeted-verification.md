# Queued-dish transition verification

- Reproduction: `./tool/gf test program-pulse` run
  `gf-20260907T195015Z-2049234-23852` failed at
  `a later dish does not jump to the feeder during movement`. The same queued
  pulse moved from `Offset(37.1, 275.1)` to `Offset(105.6, 377.0)` when movement
  began.
- Root cause: the renderer combined the newly advanced visible beat with the
  previous decision phase's `serviceProgress == 1`. Queue identity and ordering
  remained unchanged.
- Regression: `a later dish stays on the belt across movement boundaries`
  covers both forward movement and the failure-return boundary through the
  production renderer call site.
- Tests: `./tool/gf test program-pulse` run
  `gf-20260907T195755Z-2104040-20300` passed all 73 tests.
- Static analysis: `./tool/gf analyze program-pulse` run
  `gf-20260907T195755Z-2104032-13304` completed with no issues.
- Same-source browser proof: the managed preview is healthy at
  `http://192.168.1.110:43079/`; its verified archive SHA-256 is
  `39a94bf509603315fc57d59954536bef131cd96876634ca15c66e4e840797567`
  and its web product-source SHA-256 is
  `131456fe7124d684ffb8a2ff33f494c287ee2aa70f66de86e687dc2e1c80d028`.
- Scope review: only queued-dish presentation progress is normalized while a
  movement or failure-return animation owns the frame. Active dish movement,
  queue membership, scoring, input, and session rules are unchanged.
