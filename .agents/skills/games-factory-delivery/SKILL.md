---
name: games-factory-delivery
description: Monotonic Google Play closed-testing worker for an accepted Games Factory handoff. Use only when selected by games-factory's nextAction, or to diagnose delivery; ordinary release and subsequent-release requests enter through games-factory.
metadata: {version: "1.2.0"}
---

# Games Factory Delivery

Move one accepted game version to its intended Google Play Alpha/closed audience
through a monotonic, resumable release. Delivery is deliberately predictable:
reuse valid proof, freeze one candidate, apply one authorized transaction, and
reconcile live state.

Repository instructions, `docs/development/release-workflow.md`, canonical
release state, and `./tool/gf` commands define executable safety. Read
[Play Console UI automation](references/play-console-ui-automation.md) whenever
doctor/status identifies a Console-only action.

## Contract

Accept:

- a durable delivery goal and `VALID_CURRENT` game knowledge;
- the immutable `HANDOFF_READY` receipt for release state at `MVP_FROZEN`;
- its accepted clean source, design decision, product review, Android
  disposition, and stable runtime scenario;
- the exact package/name, version, commercial/audience/market/capability
  contract, Alpha track, and tester group; and
- current release, signer, runner, device, Google, and Play evidence.

The default terminal state is `CLOSED_TEST_STARTED`. Internal testing is a
diagnostic for a concrete Play-delivery question, not a stage or prerequisite.

Return the exact candidate and retained qualification evidence, validated Play
transaction, agent-operated Console evidence, canonical live readback, and a
consumer handoff containing version, track/status, tester group, tester opt-in
URL, Console URL, and remaining external wait.

Gameplay redesign, product tuning, and contract expansion belong outside this
worker. Return a product defect to development with its observation, affected
facets, class, invalidated evidence, and success criteria. Production, price,
package, audience/market, or SDK/data/permission expansion requires a new exact
`HUMAN_DECISION` and separately implemented typed transition.

## Monotonic advance

Start from current truth:

```bash
./tool/gf knowledge verify <game> --json
./tool/gf release status <game> --json
./tool/gf release doctor <game> --profile closed-test
```

Validate the next state's dependencies and reuse every receipt whose source,
contract, artifact, scenario, and external facts still match. Run independent
`AUTO_PENDING` remediation in parallel where safe.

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

Freeze source once and obtain one independent candidate review. Candidate
preflight first validates the committed per-game runtime scenario, then performs
the one canonical full check before signing/building and runtime-qualifying that
exact AAB. Drive the normal path with:

```bash
./tool/gf release advance <game> --until closed-testing
```

When advance exposes a prepared Console-only remainder, operate it through the
browser worker, record the sanitized exact result through canonical evidence,
and resume the same command. Snapshot, build, plan, and apply commands are audit
or recovery primitives, not extra healthy-path gates.

On retries, reconcile the mutation journal with Play before acting. Preserve a
matching candidate, upload, declarations, Console observations, transaction,
and readback. An ambiguous timeout triggers readback; an already-applied exact
result is recorded instead of repeated.

Stop at `CLOSED_TEST_STARTED`. Play review, tester action, or elapsed eligibility
is `WAIT_EXTERNAL` and does not undo delivery.

## Subsequent releases

Development first classifies, implements, previews, gathers required feedback,
and verifies the new revision. Delivery then creates the appropriate monotonic
successor and resets proof only downstream of changed inputs:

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
- Pipeline defect: retain candidate and primary failure, repair only the
  isolated tooling lane, run the matching focused release-test family when one
  exists, and resume after focused verification. Reserve the full release suite
  for the candidate's canonical check.
- Unsafe or uncertain mutation: reconcile first and fail closed on identity,
  contract, artifact, signer, track, or tester-group drift.

## Completion

Delivery is complete only when canonical state is `CLOSED_TEST_STARTED` for the
goal-bound version; clean source, review/full check, signed AAB, signer,
runtime, contract, and artifact hashes agree; and live Alpha/closed readback
shows the exact completed release and tester group.

Every required Console task must be complete in canonical agent-operated
evidence, live Console and API observations must agree where both exist, and no
out-of-contract field may have changed. Retained evidence must exclude
authentication material and remain available after worktree archival. The
consumer handoff must distinguish provider/tester waiting from unfinished agent
work.
