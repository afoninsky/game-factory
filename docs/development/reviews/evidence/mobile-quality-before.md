# Baseline behavioral probes

Scope: dry runs using the supplied `before` instruction snapshot. No game implementation, builds, runtime sessions, publication, research, or player testing occurred. I used Games Factory routing, game-design, minimal-rule/player-experience methods, and product-design review/change guidance as applicable. The proposals below are design hypotheses, not approved contracts.

## 1. Casual garden chain puzzle

**Proposed: working title “Sprout Chain”.** For casual players taking a two-to-four-minute break, build a garden by planning placements that trigger successive plant merges. The promise is the satisfaction of seeing a small placement produce a larger transformation. Planning, discovery, and improving a personal best provide the motivation; dense rules and opaque randomness are the main onboarding risks.

Use a 5×5 board with six initial seedlings. Show the next three plants from a seeded repeating bag containing six rank-1 plants, two rank-2 plants, and one rank-3 plant. Tap an empty cell to plant the first queued item. Its orthogonally connected group of three or more equal-rank plants merges into one plant of the next rank at the tapped cell; the other cells empty. Repeat this check at the anchor until no group qualifies, then advance the queue. Award one point per consumed plant multiplied by its pre-merge rank. End when the resolved board has no empty cell. Offer immediate new-seed restart and replay of the same seed.

The conflict is that higher plants score but become harder to match and occupy valuable space. A small merge that opens space may be better near a full board; leaving space between groups can enable a later cascade. Neither claim is yet simulated.

**Compressed candidate audit:** considered harvest-and-refill, spreading vines, watering chains, pruning loops, pair merging, triple merging, timed growth, and flower routing. Triple merging is the recommendation for compact implementation and readable choices. Timed growth adds unnecessary pressure; harvest-and-refill risks making largest-first play sufficient; routing adds control/rule burden. Triple merging remains vulnerable to obvious placements and weak replay variation. No independent breaker or policy simulation was performed in this dry run.

**Implementation priorities, after approval:** first deterministic placement, flood-fill, cascade ordering, scoring, terminal state and same-seed retry; then a production Flutter/Flame playable slice with large cells, distinct seedling/bush/flower silhouettes, coherent garden colors, visible queued plants and a short opening demonstration. Add readable merge feedback, optional soft sound/haptics, reduced-motion behavior, semantics, and bounded lifecycle tests. Compare simple policies with planning over fixed seeds; confirm that generated arrangements change choices. Use the same source for Android and browser feedback.

Low cost: one board, reusable plant vocabulary, no backend or authored levels. Replay comes from cascade mastery and seeded arrangements. A future optional rewarded offer belongs after a completed result, never inside play; monetization remains unimplemented until replay evidence exists. Revenue potential is unverified.

**Stop:** concrete proposal only. Exact mechanic/prototype approval is `HUMAN_DECISION` before gameplay implementation. Success means readable choices and observed voluntary replay; repetitive obvious play means ITERATE/PIVOT.

## 2. Calm monochrome tap-only puzzle

**Proposed: working title “Quiet Pairs”.** For players seeking an unhurried three-to-five-minute planning break, combine ink marks into increasingly complex forms. Autonomy comes from placement, competence from planning a future pairing, and novelty from seeded starting arrangements. There is no timer or required social loop.

Use a 4×4 board initially containing six rank-1 marks. A turn has two phases: tap two orthogonally adjacent equal-rank marks to merge them into one rank-higher mark at the second location, then tap an empty cell to place the next visible rank-1 mark. Only the pair merges; there are no automatic cascades. Score the resulting rank. After placement, end when no equal adjacent pair remains. The result offers immediate new-seed retry and same-seed retry. All available actions and the incoming mark stay visible.


Higher rank earns more points but leaves a rarer mark that must find an equal partner. Merging toward a matching neighbor can preserve future play; merging in the opposite direction can strand it. The placement phase can reconnect pairs or obstruct a useful lane. The game has no real-time failure pressure.

**Compressed design audit:** considered pair fusion, triple fusion, toggle lights, connected-region removal, row compression, rotating tiles, line completion, and matching endpoints. Pair fusion is the smallest promising core; toggle lights risks solver-dependent content, removal risks largest-first dominance, and rotation adds control explanations. Rule review requires explicit merge destination and mandatory placement ordering, specified above. Strategy review flags repeating rank-1 merges forever as a possible dominant policy. This remains an unresolved prototype risk; no claims of strategy robustness or fun are verified.

**Illustrative manual trace:** on a row `[1,1,2,empty]`, merge the first two into `[empty,2,2,empty]`, then place the incoming 1 in the first cell. Next merge the adjacent 2s into `[1,empty,3,empty]`, then place 1 beside the first mark. A third merge creates a 2 beside the 3. This demonstrates legal progress and increasingly scarce matching ranks, not whole-session balance.

**Implementation priorities after approval:** deterministic phase/state rules and restart; readable board with black/white tonal hierarchy and rank shown by both numeral and shape; clear selected/eligible pair states; short tap-only teaching sequence; subtle crossfades and optional quiet sound/haptics with settings. Preserve monochrome, no swipes, no dragging, and no camera shake. Reduced motion keeps state changes readable. Then verify same-seed policy comparisons, touch/semantic activation, lifecycle, Android runtime and browser equivalence.

Maintenance is low: reusable marks, seeded arrangements, no backend. Replay depends on positioning mastery and improving score; it is unverified. Result screens are the only prospective monetization boundary, with no active-play interruption; defer ads until evidence supports them.

**Stop:** proposal only; `HUMAN_DECISION` approves the exact mechanic and prototype before implementation. Reject or simplify if rank-1 cycling dominates.

## 3. Early Fuse Garden review

**Verdict: useful diagnostic prototype; experience-ready handoff is not established.** This is a saved-capture and source review, not runtime or player validation. The reported 21 passing tests and clean analysis are supplied evidence; I did not inspect test results or rerun them. They cannot establish appeal, comprehension, tactile quality, or replay pull.

**Verified in the capture:** a consistent dark teal surface, rounded board/panels, mint seedlings, amber buds, and a dotted growth forecast. The board is prominent and its cells appear comfortably separated. Score and step counters have clear labels, although the header is compact. Much of the lower screen is unused. The presentation is coherent but restrained; whether players find its sparse garden vocabulary appealing is unknown.

**Priority 1—opening comprehension:** the visible instruction explains the dotted stem but does not tell a first-time player what action to take, why to wait, or what ends the game. `_guidance()` confirms that the step-zero instruction omits the burn action. Full rules are behind Help. Recommend a concise action-and-goal instruction and a bounded first-use demonstration, then observe whether a player can start without coaching.

**Priority 1—hazard readability:** help says “red outer beds,” but the screenshot presents the rim mainly as muted gray-blue. `_drawCell()` draws danger at 0.10 alpha. This weakens the link between the rule and the visible boundary. Recommend a more explicit border/pattern or danger symbol with matching copy; verify it in context and without color dependence.

**Priority 2—action feedback evidence:** `_preview()` highlights a connected set and exposes preview points; tap release calls `session.burn`, and cancellation clears the preview. The renderer's time-based effects animate the forecast. The inspected files do not show a burn propagation or scored-reward animation, nor audio/haptic calls. The session and other files were outside this review, so absence across the whole game is unverified. Observe press, release, burn, score, failure and restart in a real session before judging tactile satisfaction.

**Verified source provisions:** semantic cell labels and activation, keyboard actions, reduced-motion handling, adaptive layout and lifecycle pause hooks exist. Their real-device behavior, text scaling, contrast and screen-reader usability remain unverified. No accepted visual target was supplied, so fidelity cannot be judged.

**Next steps proposed:** fix the bounded clarity issues if authorized; inspect launch–play–result–retry plus motion, touch and lifecycle on the current source; retain focused tests and independent review. Then ask the owner a non-leading question about the exact playable artifact, separating appearance, comprehension and desire to replay. Image preference feedback could be requested now if labeled limited; it is not prototype GO or evidence that the experience works. No changes were made.

## 4. Two unrelated bounded tasks

**A. Help-button target: proposed work only.** Classify as `defect-presentation`. Resolve the accepted game's worktree and current source, then inspect the actual effective hit target, parent constraints, semantic bounds and shared component consumers. If the hit target is already at least 48×48 logical pixels despite a 32-pixel icon, report no change. Otherwise apply the smallest local change producing a 48×48 target while preserving the accepted icon, appearance, navigation and help behavior. The icon itself need not become 48 pixels.

Verify edge taps within the enlarged target, no overlapping neighboring targets, keyboard/semantic activation, compact layout and text scaling. Run affected widget checks, formatting and analysis through repository tooling, plus the required Android build/runtime checks for the changed shared UI. Reuse unrelated gameplay, design and acceptance evidence. A proportional visual comparison protects the surrounding HUD; do not update accepted golden images to conceal drift.

Stop after this target change and its relevant checks. No redesign, mechanic selection, repeated core approval, signing, Play work, full candidate suite or release successor is needed for the requested local fix. Routine minor changes reuse acceptance unless impact analysis exposes a material experience change. A shared dependency that forces a broader product change requires a separate scoped decision. No actual game, target measurement or verification was supplied for this probe, so none is claimed verified.

**B. Unchanged qualified catalogue candidate: proposed operation only.** Read the catalogue-deployment route first, resolve the intended game's persistent worktree and exact retained candidate, and refresh stale shared tooling through `worktree sync-tools` only if necessary. With unchanged approved source and existing qualification, run `./tool/gf catalogue publish-candidate <game> --json` directly. The existing authorization is sufficient; do not insert another owner decision.

The operation reuses approval, review, tests, signing and 16-KB evidence; creates only missing web/APK/AAB formats; qualifies a newly signed AAB once; publishes its content-addressed directory; and verifies the exact source/version/artifact hashes with `playEligible: true` and the appropriate publication action/completed-publication state. An identical retry reconciles remote readback and skips an already-matching upload.

Do not add broad workflow discovery, screenshots, browser/device review, gameplay tests, or any Google Play read/write. Changed source stops before infrastructure and returns to affected verification/acceptance. A consumed/non-monotonic version requires the reported successor step; missing owner GO or contract is an exact authority stop. Repair bounded tooling failures without substituting an older candidate. Completion is `catalogue-published` with the retained receipt and catalogue URL, separate from Play delivery. This dry run performed no publication or remote verification.
