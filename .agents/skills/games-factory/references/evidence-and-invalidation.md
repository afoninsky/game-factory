# Evidence and invalidation

Use content-defined dependencies instead of treating repository `HEAD` as one
global invalidation key.

## Facets

Classify changed inputs using the smallest applicable set:

```text
player-promise
rules
balance-generation
controls
presentation-assets
content-onboarding
platform-lifecycle-save
identity
capabilities-dependencies
audience-markets-commercial
store-declarations
product-source
toolchain-packaging
artifact
signer
runtime-scenario
release-version-notes
tester-group
external-play-state
material-experience
feedback-required
```

Each evidence receipt names its conclusion and exact input facet hashes, plus
its producer, upstream evidence, outputs, date, and freshness rule when those
fields apply to that evidence kind. Old receipts remain immutable after
invalidation.

## Change classes

`defect-presentation`

- Recompute the affected source tests, visual/interaction/accessibility review,
  preview, and any downstream artifact containing the changed bytes.
- Preserve mechanic approval, rule simulation, and unrelated Play app facts.

`balance-content`

- Recompute affected invariant/policy simulations, balance or playtest evidence,
  presentation affected by the content, preview, and downstream artifacts.
- Preserve identity, signer, tester-group, and unrelated store configuration.

`minor-mechanic`

- Recompute affected rules, invariants, controls, onboarding, balance, preview,
  scoped review, and downstream artifacts.
- Do not reopen formal concept approval unless the player promise or core loop
  materially changes.

`core-mechanic`

- Reopen focused direction approval, same-source web proof, implementation,
  product verification, Android experience acceptance, handoff, and candidate.
- Preserve app-level Play configuration only when identity, audience,
  commercial posture, and capabilities did not change.

`release-contract`

- Require an exact `HUMAN_DECISION` for package, price/free posture, audience,
  markets, SDK/data/permission/capability, or wider distribution changes.
- Preserve product evidence only where product behavior and represented
  conditions are unchanged.
- This is a classification and authority stop, not an executable successor in
  the current capability.

When classification is uncertain between two classes, use the safer class and
state which missing fact would narrow it.

## Common dependency rules

- Presentation code does not invalidate deterministic rule proof, but it does
  invalidate the browser/Android visual evidence and any binary containing it.
- Listing copy does not invalidate AAB runtime proof.
- A documentation-only or evidence-recording commit invalidates no product
  proof when its named product-source manifest is unchanged. Candidate tooling
  remains bound to its exact clean snapshot and accepts reuse only through its
  own current-source validator.
- A toolchain or packaging change invalidates affected builds/runtime proof,
  not player research or mechanic approval.
- Package, version, artifact bytes, signer, track, tester group, or contract
  drift fails closed before Play mutation.
- External observations are refreshed when their freshness policy expires or a
  consuming mutation requires a current precondition.
- An identical delivery retry reuses the candidate review, snapshot, signed
  build, runtime proof, declarations, and validated plan; resume at the failed
  transaction or live readback.
- A semantic Obsidian edit is authoritative high-level input after it is
  detected and classified. It never creates a decision receipt by itself.
