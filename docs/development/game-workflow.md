# Games Factory goal workflow

The `games-factory` skill is the public agent interface. `./tool/gf workflow`
stores only the small resumable goal journal and exposes one combined status
view. It does not replace the game's release state, decision/review receipts,
source evidence, or high-level Obsidian notes.

For new games and broad experience work, agents also apply the
[mobile experience quality standard](mobile-experience-quality.md). The existing
brief, prototype review, and feedback opportunity carry visual, touch/feel, and
first-use evidence separately from technical checks. The CLI's healthy preview
and source-bound receipts do not establish subjective experience quality.

## Start or resume

Normalize the material user request without credentials or unrelated transcript
content, then begin the inferred outcome. The command stores that bounded
summary and derives its exact hash:

For catalogue publication, first use the
[catalogue deployment route](../../.agents/skills/games-factory/references/catalogue-deployment.md).
An unchanged eligible candidate goes directly to `catalogue publish-candidate`;
a changed revision uses the explicit `catalogue-published` target below.

```bash
./tool/gf workflow begin <game> \
  --intent <create|improve|deliver> \
  --request-summary '<bounded normalized material request>' \
  --json
```

For an explicitly requested workflow/deployment smoke test whose owner has
delegated continuation, add `--validation-mode workflow-smoke`. This test-only
route omits the intermediate browser-feedback requirement for a core change; it
does not omit mechanic approval, implementation, verification, runtime scenario,
Android, or delivery evidence, and it records player-experience claims as
unknown rather than observed.

When the owner explicitly delegates selection of the exact mechanic and local
prototype, retain that separate authority on an already-started, pre-evidence
goal with:

```bash
./tool/gf workflow delegate-development <game> \
  --authorization-text '<exact owner authorization>' \
  --json
```

This command is limited to a normal `create` or `improve` goal whose target is
`design-approved`, `web-feedback-ready`, or `playable-verified`. It writes a
content-addressed receipt containing the exact text and its derived SHA-256.
The receipt permits an agent to approve or reject the exact core design and
removes the intermediate browser-feedback requirement. It records the first
player experience as `unknown`; it grants no Android disposition, release
contract, signing, Play, or external-mutation authority. It is not
`workflow-smoke`, and the journal continues to report validation mode `normal`.
The optional `--authorization-sha256` must match the exact text and can be used
to catch quoting or transcription errors.

`--request-sha256` is optional and, when supplied, must match the hash derived
from `--request-summary`; it cannot be used instead of the summary.

Equivalent invocations return the existing goal. A different request cannot
replace an unfinished goal silently. Completed/stopped goals are retained in
the journal history when a later goal begins.

When any completed current non-delivery outcome is later extended to delivery,
preserve its goal ID, occurrence, classification, and current proofs instead of
starting over. This includes `design-approved`, `web-feedback-ready`,
`playable-verified`, and `android-accepted`:

```bash
./tool/gf workflow extend <game> \
  --goal closed-test-delivered \
  --request-summary '<bounded later-delivery request>' \
  --json
```

A fresh `begin --intent deliver` fails closed when such an unchanged undelivered
proved revision exists, pointing the agent to `extend`. A changed product
fingerprint permits a new catalogue goal; reuse checks whose inputs still match.
`extend` also accepts `--goal catalogue-published`.

For a no-change goal backed by an existing canonical release state, do not
fabricate a classification or call `workflow progress`. Publish or reuse the
same-source preview requested by `nextAction`, rerun `workflow status`, and
attach that exact `preview-artifact` receipt directly to the completion
transition once the canonical preview makes the target current. A later delivery
request extends that same completed goal.

`create` and `deliver` default to `closed-test-delivered`; `improve` defaults to
`playable-verified`. Add
`--goal <design-approved|web-feedback-ready|playable-verified|android-accepted|closed-test-delivered|catalogue-published>`
only to override that default. Repeat
`--constraint '<material non-secret constraint>'` for the small set of limits
that must survive another task. Never store credentials or personal data.
`--release-version <semver+code>` is optional only for a pure delivery intent
targeting an already allocated version. Create/improve goals reject it and bind
the exact version from the validated `MVP_FROZEN` handoff; their successor
version is allocated by the typed release path. This prevents a prior release
from capturing a new revision or intake from promising a version the successor
command cannot create.

## Inspect

```bash
./tool/gf workflow status <game> --json
```

Status combines the journal with read-only observations of the current game,
release record, managed preview, and high-level knowledge. `nextAction` names
the selected worker and unresolved conclusion. A `VALID_CURRENT` knowledge
observation is required before product conclusions can be consumed or recorded.
`CHANGED` routes through impact classification and invalidation, `CONFLICT`
through reconciliation, and `INVALID` through storage-contract repair. A
derived `targetReached: true` is not itself a journal completion; record the
matching content-addressed evidence first.

## Classify an improvement

```bash
./tool/gf workflow classify <game> \
  --change-class <defect-presentation|balance-content|minor-mechanic|core-mechanic|release-contract> \
  --facets <comma-separated-identifiers> \
  --success-criteria-sha256 <sha256> \
  --json
```

Both facets and a criteria SHA are required. The SHA must identify exactly one
`VALID_CURRENT` high-level note containing the exact success criteria; its note
ID and pointer are persisted so later drift fails closed. The journal stores
references, not a duplicate feedback document. Owner-reviewable feedback lives
through the knowledge skill. The
reserved `material-experience` facet requires renewed Android owner acceptance
before a changed revision can enter delivery.

`release-contract` is a recognized fail-closed boundary, not a generic
successor. Persist `HUMAN_DECISION` with the exact proposed delta, then stop
before source/configuration or Play mutation. Package, pricing, audience/market,
and SDK/data/permission/capability migrations have distinct irreversible
semantics and require separately scoped typed tooling.

When classification responds to a direct note edit, record the affected-facet
invalidation before advancing the note's synchronization base. Reconcile or
rebind the note until `knowledge verify` returns `VALID_CURRENT`; only then may
`workflow progress` consume the changed high-level input.

After each proved development conclusion, advance the classified change rather
than inferring progress from chat or rerunning an earlier stage:

```bash
./tool/gf workflow progress <game> --phase IMPLEMENTED --json

decision_spec="$(./tool/gf workflow record-decision <game> \
  --outcome APPROVE --observation '<concise approval observation>')"
./tool/gf workflow progress <game> --phase DECISION_APPROVED \
  --evidence "$decision_spec" --json

feedback_spec="$(./tool/gf workflow record-feedback <game> \
  --outcome <PASS|ITERATE|PIVOT|KILL> \
  --provenance <game-owner|target-player|mixed> \
  --note-id '<current feedback note ID>' \
  --observation '<concise machine observation>')"
./tool/gf workflow progress <game> --phase FEEDBACK_REVIEWED \
  --evidence "$feedback_spec" --json

verification_spec="$(./tool/gf workflow record-verification <game> \
  --check <id>:<repository-relative-path>:<sha256>)"
./tool/gf workflow progress <game> --phase VERIFIED \
  --evidence "$verification_spec" --json
```

For a goal with delegated development authority, `record-decision` identifies
the decision maker as an agent, uses `native-delegated` provenance, and binds
the immutable workflow authority receipt. `APPROVE` may advance
`DECISION_APPROVED`; a delegated `REJECT` is retained but cannot be presented
as an approval. Without that authority, the existing game-owner receipt shape
and approval requirement remain unchanged.

`IMPLEMENTED` accepts no supplied evidence and creates its current product-source
fingerprint receipt. That fingerprint covers the shared Flutter game, web
wrapper, and Android build inputs; the receipt also records the narrower web
fingerprint used to reuse an unchanged healthy browser artifact after an
Android-only edit. Every other phase accepts exactly one receipt of its
required kind. Recorders return a ready-to-use evidence spec; full feedback
narrative remains in the bound Obsidian/fallback note. Required player feedback
cannot be satisfied by agent-review provenance. A delegated local-development
goal has no feedback phase and makes no player-observation claim. PASS may verify,
ITERATE must change the product fingerprint before reimplementation, PIVOT must
be reclassified, and KILL may only stop.

For an already closed-tested game, implementation, preview, feedback, and
verification remain local. Only a delivery target, after verification, opens a
monotonic release successor. Import a core approval without asking again via
`./tool/gf release decision-import <game> --workflow-evidence <absolute-json>`.

A `catalogue-published` update classified outside core-mechanic or
release-contract, with no feedback-required facet, may progress directly from
`IMPLEMENTED` to `VERIFIED` using a current passing verification receipt. Build
its web artifact once, from the final immutable candidate alongside APK/AAB.
This does not remove required feedback or initial release acceptance.

Invalidate only the affected proof closure:

```bash
./tool/gf workflow invalidate <game> --stale --reason '<detected drift>' --json
./tool/gf workflow invalidate <game> \
  --facets <comma-separated-identifiers> \
  --reason '<classified change>' \
  --json
```

`HANDOFF_READY` validates the exact current `MVP_FROZEN` release state and then
writes an immutable content-addressed handoff receipt. Later monotonic release
state changes therefore do not make the accepted development seam stale. The
receipt also binds the goal to its version name/code.

## Pause, resume, and complete

Record an exact run condition before yielding:

```bash
./tool/gf workflow transition <game> \
  --status <FEEDBACK_REQUESTED|HUMAN_DECISION|HUMAN_ASSIST|WAIT_EXTERNAL|BLOCKED|STOPPED> \
  --reason '<exact resume condition>' \
  --json

./tool/gf workflow resume <game> --json
```

Completion requires the exact requested target and at least the relevant
evidence references:

```bash
./tool/gf workflow transition <game> \
  --status COMPLETED \
  --outcome <requested-target> \
  --evidence <kind>:<repository-relative-path>:<sha256> \
  --json
```

Any `--outcome`, including one attached to `WAIT_EXTERNAL`, is accepted only
when canonical state already proves it and content-addressed evidence is
attached. Play review or tester activity may still be pending after verified
closed delivery. Audience availability is not part of delivery completion
unless the user separately asks to monitor it.

`catalogue-published` requires a `catalogue-receipt` proving the exact bound
version, source, local artifact hashes, and eligible remote readback. The
publisher records `CATALOGUE_PUBLISHED` and completes the goal automatically.
Closed Play state alone cannot satisfy this target. An identical retry reads
the catalogue again, reuses the immutable publication receipt, and repairs a
missing or corrupt completion receipt without allocating or uploading again.

## Storage and safety

The journal is stored at
`<git-common-dir>/games-factory/workflows/<game>.json`, mode-restricted on the
agent host so linked worktrees share it. It contains request hashes,
classifications, evidence references, and pause reasons—never credentials,
tester PII, binaries, or Markdown bodies.

Workflow tests use sentinel-guarded isolated roots. No environment override can
redirect production state without that test sentinel.
