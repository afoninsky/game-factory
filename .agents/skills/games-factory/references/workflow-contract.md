# Workflow contract

Use this reference to translate a goal into durable conclusions and to compose
development with delivery. State names are internal facts; users request
outcomes.

## Orthogonal state domains

Development is an iterative outcome graph:

```text
REQUEST_ASSESSED
  -> CONCEPT_APPROVED             conditional for new/core work
  -> WEB_MODEL_VALIDATED          repeatable feedback loop
  -> PLAYABLE_REVISION_VERIFIED
  -> ANDROID_EXPERIENCE_ACCEPTED  conditional for material delivery
  -> DELIVERY_HANDOFF_READY
```

A changed dependency reopens only affected conclusions. There is no rule that
forces every revision through every outcome.

Delivery is monotonic per version:

```text
HANDOFF_ACCEPTED
  -> CANDIDATE_FROZEN
  -> CANDIDATE_QUALIFIED
  -> CLOSED_TEST_READY
  -> CLOSED_TEST_DELIVERED
```

Internal Play testing is a diagnostic action attached to a concrete delivery
hypothesis. It is never a state or prerequisite. Audience availability is a
separate external observation.

Goal run conditions are orthogonal:

```text
ACTIVE | FEEDBACK_REQUESTED | HUMAN_DECISION | HUMAN_ASSIST |
WAIT_EXTERNAL | COMPLETED | STOPPED | BLOCKED
```

## Accepted-game handoff

Delivery accepts a structured conclusion, not a narrative assertion. The
handoff must bind:

```text
game and intended version
clean accepted source commit and product-source fingerprint
approved design/player-experience document ID and content hash
exact design decision receipt
relevant rule, balance, UI, accessibility, lifecycle, save, and fallback proof
independent product review receipt
exact reviewed Android artifact and owner disposition when required
package, app name, free/paid posture, audience, markets, and capability profile
stable release runtime scenario and hash
closed target and tester group contract
```

The canonical handoff is not a parallel prose document: it is
`games/<slug>/docs/releases/<version>/release-state.json` at `MVP_FROZEN`,
validated by `./tool/gf release status <slug> --json`, together with its
content-addressed evidence. Record `HANDOFF_READY` only with that exact file and
SHA-256; the workflow command binds the goal to its version name/code and writes
an immutable accepted-game handoff receipt. Delivery consumes that receipt
after the mutable release-state file advances. The handoff is complete when
every required reference exists, its hash matches, and no changed input
invalidates it. It does not authorize production or a new contract boundary.

## Target completion

`design-approved`

- The target player, promise, core loop, rules, prototype scope, exclusions,
  success/PIVOT/KILL criteria, and commercial fit are explicit.
- The exact mechanic/prototype contract has a durable owner decision.

`web-feedback-ready`

- The actual Flutter/Flame source is compiled to web by the repository runner.
- The returned artifact is verified, privately hosted by the managed Docker
  adapter, healthy, smoke-tested, and bound to its source fingerprint.
- Android-only limitations are stated.

`playable-verified`

- The requested delta exists in shared production source.
- Targeted tests and applicable scoped review pass.
- A current same-source web preview is healthy when the interaction is
  representable in a browser.
- Material requested feedback has a recorded disposition.

`android-accepted`

- `playable-verified` holds.
- The exact host-qualified APK passed independent product review and the
  relevant Android scenario.
- For a new or materially changed experience, the owner recorded GO. PIVOT or
  KILL does not satisfy this outcome.

`closed-test-delivered`

- An accepted-game handoff is valid.
- One immutable candidate is independently reviewed, fully checked, signed,
  inspected, and runtime-qualified.
- The exact AAB/version is committed to the configured Alpha/closed track with
  the exact tester group.
- Live readback matches. Store review or tester participation may remain
  `WAIT_EXTERNAL` without changing the delivered conclusion.

## Worker result

Every worker returns enough information for the router to continue without
re-reading a transcript:

```text
result: ACHIEVED | NEEDS_DEVELOPMENT | FEEDBACK_REQUESTED | HUMAN_DECISION |
        HUMAN_ASSIST | WAIT_EXTERNAL | STOPPED | BLOCKED
conclusion and affected facets
input and output fingerprints
evidence references
source or artifact identity when applicable
one exact resume condition when not achieved
```
