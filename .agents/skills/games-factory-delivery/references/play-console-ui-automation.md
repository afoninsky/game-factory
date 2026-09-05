# Play Console UI automation

Use this route for required Play operations that the repository's supported
APIs cannot perform. The browser is an execution adapter inside the typed
release contract; it does not replace release state, validation, or live
readback.

## Authority

The active contract must already bind the app identity, language, commercial
posture, audience/markets, category/tags, tester group, capability/data facts,
privacy/support values, and terminal target. App creation, Play App Signing
inspection, form entry, declarations, uploads, saves, review submission, and
first publication are `AUTO_WITHIN_CONTRACT` when those inputs are complete.

`HUMAN_ASSIST` supplies sign-in, MFA, account verification, reauthentication,
or recovery in the retained local browser. Ask for no credential material and
resume the exact prepared action after independently verifying the developer
account. A missing declaration fact or personally non-delegable legal
attestation is `HUMAN_DECISION`; it is not an authentication task.

## Safe operation

Before mutation, reconcile release state, configured developer account, Play
app/package, retained evidence, and the relevant `gf google`/release validation.
Build one exact action manifest containing values to preserve, values to set,
and prohibited fields. Prefer an API receipt when one already proves the
result; use the browser only for the unresolved Console remainder.

Operate the reusable authenticated local browser facility. Its browser process
must be supervised independently of the invoking command or agent turn, use a
durable profile outside the repository, listen only on a local interface, and
hold an exclusive bounded session lock while a Console action is in flight.
Health must prove controller navigation and readback both before and after the
launcher exits; a PID or open port alone is insufficient. A task pause must not
stop the browser, and restart with the same healthy profile must not itself
create another authentication request.

On a remote/headless host, start and test the supported owner access path before
requesting sign-in. The first `HUMAN_ASSIST` packet must contain the exact SSH
tunnel or equivalent local-only address, how to close it, and the retained
Console resume point. Do not discover disabled forwarding after asking the owner
to authenticate. After the user completes sign-in or MFA, independently verify
the expected developer account in Console and continue the already-prepared
action without another confirmation.

The repository adapter is `./tool/gf browser`. `start` is idempotent, `probe`
opens and reads back a harmless page through DevTools, `access --json` returns
the tested loopback noVNC URL for the Codex browser panel, and `with-session`
serializes a controller command against the healthy service. `restart` and
`stop` preserve the profile. Do not replace it with an unsupervised Chromium,
Xvfb, VNC, or noVNC process.

Inspect the live
form because Play labels, prerequisites, and layout change over time. Choose
controls from their accessible meaning and contract-bound value rather than
replaying stale broad selectors. Keep authentication in the browser profile and
outside scripts, files, logs, runners, and evidence.

Before relying on that facility, prove it can preserve a local profile and
navigate, inspect, enter, submit, and read back a harmless page state across a
completed adapter invocation. A browser binary alone is not a control-plane health check. If this capability is absent,
return a bounded tooling `BLOCKED` result; the Console action does not become
user labor.

Immediately before each lifecycle-changing action, verify the developer
account, app, package, and intended result. Perform the narrow action once,
then read back its saved state from Console and the Publisher API where
available. A timeout or uncertain response triggers reconciliation before any
retry.

Retain a content-addressed sanitized DOM observation or redacted screenshot
with timestamp, surface, app/package, action, result, approved-input hash, and
relevant release/artifact identities. Record it through the canonical
bootstrap, content-rating, or Console-readiness command with
`source: agent_operated_console`. Exclude cookies,
tokens, account controls, unrelated identities, and authentication UI. A click
or toast is insufficient when durable state can be read.

## Completion

Return to delivery only when every required Console action is either:

- complete in canonical evidence and confirmed by durable live readback;
- paused at an exact retained browser state solely for authentication;
- awaiting Play as `WAIT_EXTERNAL`; or
- stopped on one precise missing fact, non-delegable commitment, or prohibited
  scope change.

All prepared actions must be exhausted, the canonical evidence recorder must
accept each result, Console/API state must agree where comparable, and
authentication data must be absent. Delivery still owns the final
`CLOSED_TEST_STARTED` proof and retention of evidence beyond worktree cleanup.
