---
name: games-factory-delivery
description: Monotonic Google Play closed-testing worker for an accepted Games Factory handoff. Use only when selected by games-factory's nextAction, or to diagnose delivery; ordinary release and subsequent-release requests enter through games-factory.
metadata: {version: "1.2.0"}
---

# Games Factory Delivery

Move one already-qualified game version to its intended Google Play Alpha/closed
audience through a thin, resumable transport client. Delivery consumes an
immutable signed AAB and retained metadata; qualification is an upstream
responsibility and is never orchestrated by this worker.

Repository instructions, `docs/development/release-workflow.md`, canonical
release state, and `./tool/gf` commands define executable safety. Read
[Play Console UI automation](references/play-console-ui-automation.md) whenever
doctor/status identifies a Console-only action.

## Contract

Accept:

- a durable delivery goal and `VALID_CURRENT` game knowledge;
- the immutable signed AAB, checksum sidecar, build receipt, signing receipt,
  and exact active release contract;
- the exact package/name, version, commercial/audience/market/capability
  contract, Alpha track, and tester group; and
- current release, signer, runner, device, Google, and Play evidence.

The default terminal state is `CLOSED_TEST_STARTED`. Internal testing is a
diagnostic for a concrete Play-delivery question, not a stage or prerequisite.

Return the exact retained artifact identity, validated Play transaction,
agent-operated Console evidence, canonical live readback, and a
consumer handoff containing version, track/status, tester group, tester opt-in
URL, Console URL, and remaining external wait.

Gameplay redesign, product tuning, and contract expansion belong outside this
worker. Return a product defect to development with its observation, affected
facets, class, invalidated evidence, and success criteria. Production, price,
package, audience/market, or SDK/data/permission expansion requires a new exact
`HUMAN_DECISION` and separately implemented typed transition.

## Monotonic advance

Start the transport from retained delivery truth:

```bash
./tool/gf deliver <game> <version> --json
```

The command first validates the local delivery inputs without network access.
Missing inputs return `MISSING_DELIVERY_INPUT` within five seconds with every
missing path and its separate producer command. A later tooling, documentation,
receipt, or Play-metadata commit does not invalidate an artifact whose retained
hash, identity, signing receipt, and contract still match.

Console-only operations are `AUTO_WITHIN_CONTRACT`; an API gap routes to the
authenticated browser rather than the owner. `HUMAN_ASSIST` begins only when
the local browser actually needs sign-in, MFA, account verification, or
recovery. A platform-required personal legal commitment that cannot truthfully
be delegated is a named `HUMAN_DECISION`, never an invented answer.

Treat the authenticated browser as a reusable host capability. Start or attach
to its supervised process, durable non-repository profile, and bounded session
lock before preparing a Console action. Its health check must prove navigation,
control, readback, and survival across the invoking process. On a remote or
headless host, establish and test the owner access path before requesting
authentication, and include that exact access path in the first assistance
packet. After authentication, verify the developer identity and resume the
prepared action without asking again. A stopped agent process or task pause does
not invalidate a healthy profile.

Use the canonical adapter rather than launching Chromium from a transient shell:

```bash
./tool/gf browser start
./tool/gf browser probe
./tool/gf browser access --json
./tool/gf browser with-session -- <controller-command>
```

Leave the service running across task pauses and release retries. `stop` retains
the profile and is used only when the release session is no longer needed.

When delivery exposes a Console-only remainder, operate it through the browser
worker, record the sanitized exact result, and resume the same `deliver`
command. Only authentication/MFA is owner assistance; Console form operation is
agent-owned.

For the first publication of a draft Play app, retain the exact Alpha draft
upload and tester assignment as a delivery checkpoint, submit that existing
draft through Console, and resume with live readback. Do not re-upload the AAB,
recreate the release, or treat the Console submission as a new product gate.

Delivery must never invoke builds, `gf check`, `gf verify`, gameplay/unit/widget
tests, runtime/emulator smoke, signer provisioning, source snapshots, `release
advance`, product/design workflows, or infrastructure repair. Those producers
run separately before delivery and are reported as such when their output is
missing.

On retries, reconcile the mutation journal with Play before acting. Preserve a
matching candidate, upload, declarations, Console observations, transaction,
and readback. An ambiguous timeout triggers readback; an already-applied exact
result is recorded instead of repeated.

Stop at `CLOSED_TEST_STARTED`. Play review, tester action, or elapsed eligibility
is `WAIT_EXTERNAL` and does not undo delivery.

## Subsequent releases

Development first classifies, implements, previews, gathers required feedback,
and verifies the new revision, then allocates its monotonic successor before
handoff. Allocation retries reuse that version. Delivery transports the exact
handed-off candidate and never selects an older eligible build or allocates
another version. Only proof downstream of changed inputs is reset:

- A bounded defect, content/balance, or minor-mechanic change retains core
  approval, unrelated Android/store facts, identity, signing, declarations, and
  tester group when their inputs are unchanged.
- A core-mechanic change reuses app-level facts but needs focused mechanic
  approval, same-source proof, product verification, and material Android
  acceptance. Import the already-recorded workflow decision rather than asking
  twice.
- A release-contract change remains fail-closed until its separate typed
  migration exists.

Historical releases remain immutable. The exact supersession syntax and state
preconditions live in `docs/development/release-workflow.md`.

## Failure semantics

- `HUMAN_ASSIST`: preserve the browser/device resume point and request only the
  required authentication or secure access action.
- `HUMAN_DECISION`: provide the exact missing legal/product fact or proposed
  out-of-contract delta.
- `WAIT_EXTERNAL`: retain the submitted identity and observation being awaited.
- Product defect: return the bounded repair contract to development.
- Pipeline defect: retain the artifact and primary failure, report the separate
  responsible command or tooling lane, and leave repair outside `deliver`.
- Unsafe or uncertain mutation: reconcile first and fail closed on identity,
  contract, artifact, signer, track, or tester-group drift.

## Completion

Delivery is complete only when the signed AAB, signing receipt, contract, and
artifact hashes agree and live Alpha/closed readback shows the exact package,
version, completed release, and tester group. A repeated invocation must verify
that state and return a no-op.

Every required Console task must be complete in canonical agent-operated
evidence, live Console and API observations must agree where both exist, and no
out-of-contract field may have changed. Retained evidence must exclude
authentication material and remain available after worktree archival. The
consumer handoff must distinguish provider/tester waiting from unfinished agent
work.
