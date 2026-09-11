# Catalogue deployment

Translate “deploy <game> to catalogue” into the latest intended source, an
eligible version, and verified web/APK/AAB catalogue readback. For a request to
publish the next version, an already-published predecessor is only a baseline.
An interrupted request resumes its allocated successor.

## Select the source once

Use the game's persistent linked worktree containing the intended product
revision and retained `.gf` evidence. Resolve it from the current game goal,
game binding, and relevant source history. A worktree with older qualified
artifacts is not an alternative source. Compare product changes when multiple
worktrees exist; eligibility or branch timestamps do not establish intent.

If the selected worktree lacks current factory commands, refresh its shared
tooling from the integration worktree with
`./tool/gf worktree sync-tools <game> --worktree <path>`. This preserves game
source and `.gf` evidence. Resolve a reported shared-tool divergence as an
implementation task; retain any game-specific behavior it supports. Do not
redirect publication to a different candidate to obtain a working CLI.

`sync-tools` preserves configuration and Kubernetes workloads. When repairing
runtime qualification itself, apply the exact committed runtime contract and
workload changes separately, inspect that bounded diff, and commit it before
running the harness. Check the native runtime scenario identity before starting
an emulator. A harness-only correction can requalify the retained immutable AAB;
it does not require rebuilding unchanged web/APK/AAB artifacts. Keep the original
artifact source binding and qualify that exact AAB through the supported release
plan before resuming publication.

## Execute or prepare the successor

For an unchanged approved, already-allocated candidate, run:

```bash
./tool/gf catalogue publish-candidate <game> --json
```

The publisher loads the approved primary-worktree environment through direnv.
Credential files remain opaque. Missing exported variables are not a reason
to ask the owner for the URL or token before trying this supported path.

For changed source or a new successor request, bind the requested revision with
`workflow begin <game> --intent deliver --goal catalogue-published
--request-summary '<requested outcome>' --json`, or extend the same completed
development goal to that target. Follow its next action through only the
missing verification, successor allocation, and qualification. Retain an
explicit device-review waiver through the supported supersede flag. A waiver
records authority, not a new observation of player experience.

For a bounded update with no required feedback, record passing verification
directly after implementation. Do not build an intermediate preview solely to
reach catalogue qualification; the final candidate supplies the web artifact.
Use the status returned by each mutation to select the next action instead of
immediately requesting the same status again.

If an earlier delivery succeeded but local release state is still qualified,
use `release reconcile-delivery <game>` to verify live delivery and retain the
canonical baseline before allocating a successor. This is a read-only Play
recovery step upstream of catalogue transport. Respect an explicit request
forbidding even Play reads.

Repair local state and tool failures within the task. Reuse valid review,
test, signing, and runtime evidence; check only invalidated inputs. First
release GO and a changed release contract remain owner decisions. When one
game in a batch lacks that authority, give its exact blocker and continue the
other games without building an ineligible candidate.

Reuse a retained passing tooling suite when its scripts, actual fixture inputs,
file membership/types, host tools, and test environment still match. A script
hash alone is insufficient. Run `gf check-game <game>` for the current game and
attach both proofs to the independent native candidate review. For a batch,
share matching tooling results between games; do not run duplicate suites on
the NAS. A failed suite requires its repaired retry, not a replay of already
passing, unchanged suites.

When publication rejects a missing initial release state or acceptance, inspect
only the selected version and retained release authority needed to explain the
failure. If there is no owner GO or active contract, report that boundary and
stop that game's deployment. A broad workflow/preview status or another build
cannot supply the missing authority.

## Prove completion

Publication succeeds only when the requested version and source have matching
web/APK/AAB hashes and `playEligible: true` in catalogue readback. The publisher
retains `.gf/catalogue/<game>/<source>/publication.json`. A retry verifies that
remote record and skips upload when it already matches; a local completion
flag alone is insufficient.

Complete the catalogue goal from that receipt. Catalogue completion is separate
from Google Play delivery. Report the version/code, source, catalogue link,
elapsed time and any remaining blocker. Never describe verification of the
predecessor as publication of the requested successor.
