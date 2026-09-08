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
- Refreshed tests: `./tool/gf test program-pulse` run
  `gf-20260908T055647Z-2925702-28751` passed all 73 tests. The independent
  reviewer repeated the suite in run `gf-20260908T060048Z-2943099-20985` with
  the same result.
- Refreshed static analysis: `./tool/gf analyze program-pulse` run
  `gf-20260908T055648Z-2925768-23431` completed with no issues.
- Same-source browser proof: the managed preview is healthy at
  `http://192.168.1.110:43079/`; its verified archive SHA-256 is
  `bd416c18eaf4cdab66ae3a66809f5d10e0d3ce22b4c7ad1fde2f7a671225461b`
  and its web product-source SHA-256 is
  `131456fe7124d684ffb8a2ff33f494c287ee2aa70f66de86e687dc2e1c80d028`.
- Independent scope review: PASS with no actionable findings. The production
  renderer uses the normalized queued progress for both forward movement and
  failure return; the regression enters and asserts both boundaries. Active
  dish movement is handled separately, queue membership/order is unchanged and
  independently tested, and scoring, input, retry, and Step behavior remain
  covered by the passing suite.
- Residual risk: the boundary regression probes the production positioning
  helper rather than pixel-rendered frames and enters failure return directly.
  Inspection confirms the omitted synchronous failure calculation does not
  alter the visible beat or queued geometry exercised by this presentation fix.
