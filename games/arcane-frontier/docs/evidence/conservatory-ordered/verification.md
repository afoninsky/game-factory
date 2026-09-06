# Conservatory Instrument / ordered-cycle verification

Version **0.1.4+5** implements the owner's selected C interface and bounded
ordered training cycle. Source was frozen at `b1d87e4cd83c1d684913e1ab571dacbc450c8eb6`.
Web and Android use the same source archive; [delivery.json](delivery.json)
binds its artifacts, checksums, runs and private URLs. This is an agent-reviewed
private prototype, with no owner play verdict or Google Play publication.

## Implemented contract

- C's glasshouse menu, portrait lens, green/brass panels and spell console span
  gameplay, character, guide/history, preferences, devices and recovery.
  Play/Settings remain disabled; Test opens the six-room annex.
- One paid cycle resolves the player, surviving enemies in persisted order, then
  exactly one environment pulse. Published enemy responses never retarget within
  the cycle. Successful Force interrupts; blocked Force still costs focus and
  permits the response. Entire final states save before cosmetic phase playback.
- Force replaces physical prop pushing. Direct spell targeting retains the
  exact eight rays, range and corner laws. Player route/vector arrows and
  redundant direction narration are removed; enemy affected-ground tells remain.
- Walking uses 160ms linear tile motion without an extra idle delay. Consistent
  occluded perception stops newly dangerous travel; calm known movement does not.
  Pan/pinch are free, and the fixed HUD keeps 48px targets. New destinations
  resume follow; spell selection preserves manual camera position.
- New `ordered-v1` training uses schema 3 and separate v2 storage/ownership.
  All old bytes remain intact; archived studies retain simultaneous rules.
  Native legacy training remains retained without a migration/import screen.
  Original combat values and registry-driven spells/materials/creatures remain.

## Executed checks

Kubernetes scoped prototype run `gf-20260906T202357Z-677296-6890`:
**145 tests passed**, clean analysis, 37 files formatted with zero changes.
[Retained output](prototype-check.log) covers ordered phase/kill/blockage/Force,
serialization, atomic saves and ambiguous acknowledgements, lifecycle, perception,
travel, camera, device drafts, responsive/hinge layouts and 2× text scaling.
The final Linux semantics test directly asserts 48×48 utility bounds.
JavaScript save-bridge tests independently passed 4/4. No full factory, signing
or Play suite was needed for this private prototype revision.

Both actual course strategies run through the ordered production resolver:
dry return finishes with health 6 and focus 12; frozen-water return finishes with
health 6 and focus 10. These are automated rule journeys, not native play traces.

[Independent review](independent-review.md) passed the bounded specification,
lifecycle, accessibility, capability, placeholder and fallback assessment.
Its nine browser check groups verify exact old-slot preservation, gesture release
orders, free panels, save failures/lost acknowledgement, cold restoration,
corrupt-save cancellation/replacement, unsupported-lock practice and image fallback.
Those checks used the preceding build; its only subsequent production change
was standard visual density. The final build independently remeasured **21
controls at least 48×48**, source hashes and served JavaScript.
[Browser results](independent-browser-results.json), [final dimensions](density-results.json),
and [source/artifact binding](final-source-artifact-manifest.json) preserve that distinction.

The UI agent separately exercised the final build at 390×844, 320×568, 800×360
and 768×1024. Menu availability, reached panels, real registry materialization
of a boar/sentinel/hound trio and pinch while aiming passed with zero page errors
and only same-origin requests. Spell control geometry and saved bytes stayed
exact during pinch/remaining-finger drag. [Capture manifest](interface-browser-results.json).
Root visually inspected the final menu, hub and arena.

One early parallel browser load showed artwork recovery; later isolated contexts
did not reproduce it and its original cause remains unknown. Deliberately failing
one ground asset then retrying successfully loaded play without changing the save
or producing a page error. [Failure/retry probe](artwork-retry-results.json).

## Bounded combat comparison

Each entry is **cycles / focus spent / health lost**, using existing stats and
three Touch spells in the same small water fixture. The four prescribed policies
are agent simulations with a 12-cycle horizon and save/reload trace comparisons.

| Creature | Repeated Heat | Retreat then Heat | Force into terrain | Cold route |
| --- | --- | --- | --- | --- |
| Briar hound | 2 / 2 / 1 | 3 / 2 / 3 | 4 / 2 / 0 | 4 / 3 / 1 |
| Flint boar | 2 / 2 / 0 | 5 / 2 / 5 | 5 / 2 / 0 | 4 / 3 / 0 |
| Glass sentinel | 3 / 3 / 2 | 4 / 3 / 4 | 12 / 1 / 0, unfinished | 5 / 4 / 0 |

Direct Heat is quick here; Force/Cold sometimes preserve health at a time/focus
cost. The retreat prefix deliberately enters water, so this is not evidence
against optimal kiting. The unfinished sentinel case is not a victory. These
results justify retaining the original values for feedback, not a general
balance or fun conclusion. [All 12 exact traces](policy-results.json).

## Private delivery readback

The managed preview is healthy, artifact-verified and current for product source.
The private catalogue serves [web play](https://games.internal.afoninsky.xyz/play/arcane-frontier/0.1.4/),
[version details](https://games.internal.afoninsky.xyz/games/arcane-frontier/versions/0.1.4)
and the [Android APK](https://games.internal.afoninsky.xyz/downloads/arcane-frontier/0.1.4/apk).
An isolated real browser opened the catalogue iframe and Test, then saved one
Wait under ordered-v1/schema 3. No page errors or off-origin HTTP requests occurred.
Downloaded APK and served JavaScript exactly matched qualified artifact hashes.
Versions 0.1.0–0.1.4 all returned HTTP 200; 0.1.2/0.1.3 JavaScript and 0.1.3 APK
hashes remain unchanged. [Readback receipt](catalogue-results.json).

The catalogue's bounded initial HTTP check expired while startup was still
verifying artifacts across worktrees. Readback passed after discovery completed;
no unrelated source, archive or hosting configuration was changed.

## Pixel Android and stopping point

The canonical 0.1.4+5 APK passed host qualification and independent checksum,
package/version and pinned debug-signer readback. Normal `gf device smoke`
installed it from a clean b1d87e4 qualification checkout; installed base.apk
matched the canonical APK exactly. Delivery-doc additions had correctly made
the original full-archive check stale; no bypass or unqualified install was used.

On the final APK, Test/disabled menu availability and real two-pointer pinch
out/in while aiming passed. Cell width changed 48→74.8→36 logical pixels;
one-finger pan changed the view while gesture releases left v2 save bytes
unchanged. Old training-v1 SHA remained
`5fc51962f4cf35f673becd0626b1cd21ffd1a675a6e50cb9a2b3f3c4594cc5fc`.
The agent also inspected native 2× text and restored the original 1.15 setting.
Exact native records remain under `.gf/evidence/arcane-frontier/conservatory-android/`.

The owner then requested immediate best-effort merge and explicitly skipped
additional checks. The native agent had already completed all 13 bounded checks before that
stop arrived: route cancellation, materialization, background/resume and two cold
launches preserved the final v2 state at step 10/revision 11 without resuming a
route. Old v1 remained byte-identical across 38 captures.
[Native receipt](native-results.json) and [installed identity](native-installed-identity.json)
retain the completed proof. No further gameplay or post-merge checks were run.
Automated lifecycle/atomic-save coverage already passed in the 145-test run.

Unmeasured limits remain owner enjoyment, optimal/long-term balance, exhaustive
TalkBack and hardware-controller behavior. Agent checks do not manufacture an
owner GO verdict. No Google Play, remote Git push, new SDK or capability occurred.

## Local integration and retention

The owner-authorized fast-forward merge put the completed branch on local `main`
at `97dc496`. The game worktree was removed after preserving 2,424 files /
1,202,702,988 bytes under main’s ignored archive and promoting 504 canonical
artifact/evidence/run files. Prior latest-marker bytes are retained. The managed
preview stopped and the private catalogue restarted to discover artifacts in
main. Post-merge gameplay and post-removal browser checks were explicitly
skipped. [Retirement receipt](../../implementation/conservatory-archive-receipt.json).
