# Workflow contract

Use these exact machine states when translating user outcomes into durable
conclusions. The workflow journal is iterative; the per-version release state
is monotonic.

## Workflow conclusions

```text
RECEIVED -> ASSESSED -> DECISION_APPROVED -> IMPLEMENTED -> WEB_VALIDATED
         -> FEEDBACK_REVIEWED -> VERIFIED -> ANDROID_ACCEPTED -> HANDOFF_READY
         -> CLOSED_TEST_DELIVERED
```

Catalogue requests branch from the qualified handoff to `CATALOGUE_PUBLISHED`.
That terminal conclusion proves catalogue artifact publication and requires no
Play mutation or closed-track observation.

The graph is conditional, not a checklist. New and core-mechanic work needs
`DECISION_APPROVED`; browser-representable experience needs `WEB_VALIDATED`;
material Android delivery needs `ANDROID_ACCEPTED`. Changed inputs reopen only
dependent conclusions.

For an in-contract replacement, an explicit source-bound owner waiver of a
repeated physical-device review permits the verified revision to proceed to
handoff using historical acceptance plus current independent delta/candidate
review and runtime qualification. This does not satisfy an `android-accepted`
device target or create current owner-play evidence.

Goal execution status is orthogonal:

```text
ACTIVE | FEEDBACK_REQUESTED | HUMAN_DECISION | HUMAN_ASSIST |
WAIT_EXTERNAL | COMPLETED | STOPPED | BLOCKED
```

## Release state

Delivery consumes a validated `HANDOFF_READY` receipt and advances one version
through the canonical release states. The normal delivery segment is:

```text
MVP_FROZEN -> CANDIDATE_QUALIFIED -> CLOSED_TEST_PREPARED
           -> CLOSED_TEST_STARTED
```

Earlier design/prototype states establish the accepted handoff. Later
`CLOSED_TEST_OBSERVING` and `CLOSED_TEST_COMPLETE` states describe external
testing progress. Internal-track states are diagnostic and never prerequisites.
Workflow `CLOSED_TEST_DELIVERED` is proved by release state
`CLOSED_TEST_STARTED` or later for the exact bound version.

## Accepted-game handoff

The handoff is the schema-validated
`games/<slug>/docs/releases/<version>/release-state.json` at `MVP_FROZEN`, plus
its content-addressed evidence. It binds:

- the accepted clean source and product fingerprint;
- current design/player-experience note and exact decision;
- applicable rules, balance, UI, accessibility, lifecycle, save, fallback, and
  independent-review evidence;
- the exact reviewed Android artifact and disposition when required;
- identity, audience, markets, commercial and capability contract;
- stable release runtime scenario; and
- Alpha/closed target and tester group.

`HANDOFF_READY` stores the exact state path and SHA-256, producing an immutable
receipt that delivery can consume after mutable release state advances. It
authorizes only its closed-testing contract.

## Target criteria

`design-approved`

- Player, promise, core loop, rules, prototype boundary, success/PIVOT/KILL
  criteria, replay supply, cost, and commercial fit are explicit.
- New-game contracts include the rendered visual target, touch grammar, and
  signature feedback sequence from `docs/development/mobile-experience-quality.md`.
- The exact mechanic/prototype contract has either an owner decision receipt or
  an agent decision bound to explicit goal-scoped delegated-development
  authority.

`web-feedback-ready`

- Production Flutter/Flame source compiled to web is privately hosted.
- Status proves a verified artifact, healthy runtime, and current product-source
  fingerprint; Android-only limits are stated.
- For new/broad experience work, the development worker also performs the
  mobile experience review before presenting the build as an experience
  prototype. An explicitly scoped diagnostic preview may precede that review
  but proves only its named rule/input question. The machine hosting receipt
  does not enforce or prove visual/tactile quality.

`playable-verified`

- The requested delta exists in shared source.
- Every affected facet and requested success criterion has current, proportional
  tests/review and feedback disposition.
- A healthy current preview exists where the interaction is browser-representable.

`android-accepted`

- `playable-verified` holds.
- The exact host-qualified APK passed independent review and its Android
  scenario; owner GO exists when the experience is new or materially changed.

`closed-test-delivered`

- The accepted handoff and immutable candidate are current and mutually bound.
- The candidate version and requested product revision match the shared delivery
  goal; an older already-delivered candidate cannot satisfy a new-build request.
- Review, full check, signing, inspection, and runtime proof cover that candidate.
- The exact AAB/version and tester group are live on Alpha/closed and readback
  agrees. Provider-controlled waiting is reported separately.

`catalogue-published`

- The requested product revision and allocated version match the qualified
  immutable candidate; a predecessor cannot satisfy a successor request.
- Catalogue readback proves the exact web, APK, AAB, package, signer and version
  with Play eligibility and a valid publication action or exact completed Play
  publication.
- The content-addressed workflow evidence binds the retained publication
  receipt and actual artifacts. Retries revalidate these identities; a local
  completed flag alone is insufficient.

## Worker result

A worker returns the achieved or missing conclusion, affected facets, input and
output fingerprints, evidence references, artifact identity when applicable,
and one exact resume condition. That is sufficient for the router to recompute
state without interpreting a transcript.
