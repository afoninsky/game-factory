# Games Factory skills and execution review

Reviewed on 2026-09-05. Scope: the five `games-factory*` skills, their design and UI routes, and [Create and deliver casual game](codex://threads/01a06d8d-78fc-7872-9c5a-d898a9868465). This is a review of instructions and execution; it changes no skill, game, release authority, or external system.

The workflow delivered Shardsway to closed testing, but its largest delays came from verification scope, evidence invalidation, browser orchestration, and recovery defects. Game design produced a coherent, inexpensive prototype; the retained evidence does not establish the promised depth or replay variation.

## Evidence and limits

- The task began at repository commit `551f86f4a3d1b319996ec50ee9e227ba30ef93f7`, which remains the inspected `main` HEAD. Its final game branch is `aafoninskiy/casual-skill-test`, at `0f39833`. No skill files differ between those revisions.
- Sources inspected: current skill bodies and relevant references/evals; timestamped task messages and completed command events; task-branch commits, game source/tests, review receipts, retained release state, and a gameplay screenshot; the authoritative Obsidian brief and browser feedback.
- The original request explicitly prioritized a first-suggestion workflow smoke test, allowed a poor game, and excluded performance evaluation. Shortened exploration and absence of representative player research are therefore limitations of this test, not automatically execution failures.
- `APPROVE Shardsway` also said to consider subsequent approvals given to speed up testing. That authorizes continuation within the described scope; it cannot establish observations of play that never occurred.
- Retained release state is `CLOSED_TEST_STARTED`, version `0.1.0` / code `1`. This review did not authenticate to Play or recheck its present live state.
- Timing below comes from existing command events, not a new benchmark. A small isolated shell reproduction verified the fingerprint ordering defect. No Flutter tests, new game simulation, build, or deployment was run for this review.

## Execution and time

All times in this section are UTC on 2026-09-04.

| Milestone | Time | Interpretation |
| --- | --- | --- |
| Task created | 17:53 | Start |
| Mechanic proposal ready | 18:00 | About seven minutes of initial setup/design |
| Browser handoff | 18:22 | Same-source preview produced early |
| Pixel handoff | 18:57 | About 65 minutes from start |
| Owner GO | 18:59 | Delivery authorization |
| GO durably recorded | 19:04 | Device-evidence recovery added work |
| First authentication handoff | 19:14 | Remote access instructions were incomplete |
| Browser persistence repair confirmed | 19:54 | About 40 minutes after first auth handoff; includes owner wait and unrelated work |
| Candidate verification passed | 21:18 | After repeated validation and tooling repairs |
| First signed bundle failed at missing scenario | 21:40 | Missing input discovered after signing |
| First publication submitted | 22:39 | External review began |
| Review completion reported | 22:53 | About 14 minutes of provider-controlled waiting |
| Final response | 23:01 | Total about 5 hours 8 minutes |

| Recorded operation family | Count | Sum of command durations |
| --- | ---: | ---: |
| Prototype verification | 2 | 26.3 minutes |
| Candidate verification | 3 | 21.7 minutes |
| Standalone release regression/debug runs | 11 | 46.4 minutes |
| Top-level `release advance` calls | 5 | 17.5 minutes |

Verification plus standalone release regressions consumed **94.4 minutes** of recorded command time. These categories are distinct top-level command events; the verification category already includes its nested tooling suites. This is not an estimate of wholly removable time: one canonical candidate check and verification of real tooling fixes remain necessary. Debug pipelines also report their pipeline exit status, which is not always the underlying test status.

Actual Gradle compilation lines reported debug builds of 53.8 and 45.2 seconds, and bundle builds of 66.2 and 64.5 seconds. Recorded web compilation steps were 26.4–29.5 seconds. Build-only timings exclude runner transfer, signing, inspection, and runtime qualification. Compiler optimization is not the first intervention supported by this run.

## What worked

- The router, development, preview, knowledge, and delivery workers were all exercised. The parent read `game-design`, `player-experience-modeling`, `designing-mini-games`, and `implementing-gameplay-invariants`, then `product-design` and its implementation worker. Choosing the action-game worker instead of the discrete-rule worker was appropriate.
- The game used shared Flutter/Flame source for browser and Android, deterministic rule logic, causal scoring, a large gesture target, coherent visual language, and a compact offline capability profile.
- Knowledge was stored in the vault with repository pointers. The browser preview built quickly and was reused at least once without rebuilding.
- Independent review eventually found meaningful lifecycle and persistence failures. Repairs gained targeted tests. Signing isolation, retained artifact identity, direct Alpha delivery, and final Console/API reconciliation were exercised.
- The final delivery distinguished an API release marked `completed` from a Console app still inactive/in review. That distinction prevented premature claims of tester availability.

## Priority findings

### P1 — Make prototype verification match the skill's scoped contract

**Observed:** both prototype verification invocations took about 13.1 minutes. The second ran its checks and then failed while recording evidence. The skill says to use proportional verification; [`verify_prototype()`](/home/codex/projects/games-factory/tool/gf-verify:117) unconditionally invokes `gf check`, which [runs every factory shell suite](/home/codex/projects/games-factory/tool/gf:3405). The agent followed the advertised canonical command; prose alone cannot fix this.

**Change:** give prototype verification an actual game-scoped path covering manifest, formatting, analysis, tests, and applicable artifact/review proof. Preserve the full canonical candidate check. Validate review input, knowledge, source cleanliness, and state-transition eligibility before expensive checks, then revalidate relevant inputs before recording their result. Split release regressions into selectable behavior families so a validator or listing fix does not repeatedly traverse the entire suite. The existing suite runner already runs batches concurrently; merely saying “parallelize tests” misses the scope problem.

**Acceptance:** a game-only prototype executes no unrelated release/signer/Play fixture suite; a malformed or unrecordable review fails before remote work; a candidate still carries the required full-check proof. A focused release test selection reproduces its target failure without running unrelated families.

### P1 — Fix content identity before optimizing builds

**Observed:** unchanged files changed fingerprint when tracked; committing the mandatory handoff invalidated candidate review; post-GO hardening made the accepted prototype baseline impossible to refresh. Each caused receipt work, rebuilds, or broad verification.

The first defect is still present in [`product_source_snapshot_sha()`](/home/codex/projects/games-factory/tool/gf-k8s:272): `git ls-files --cached --others` feeds an unsorted explicit file list to tar. `tar --sort=name` does not sort that explicit list. In an isolated two-file reproduction, staging the second file changed order from `z.dart,a.dart` to `a.dart,z.dart`, and changed the archive hash despite identical source bytes. Sorting the input list explicitly kept the hash stable.

The candidate-review digest also [includes workflow evidence](/home/codex/projects/games-factory/tool/gf-verify:143), while the [documented dependency contract](/home/codex/projects/games-factory/.agents/skills/games-factory/references/evidence-and-invalidation.md) says evidence-recording commits should preserve product proof. Session commits `2f675ab`, `4e75084`, and `b8b474d` repair accepted-baseline and post-review metadata handling on the task branch, but do not fix the archive ordering defect.

**Change:** canonicalize file-list order; use one declared dependency manifest for each proof across producers and consumers; keep the accepted prototype tied to its immutable approval baseline and the candidate tied to current reviewed inputs. Preserve package, artifact, signer, contract, and meaningful source checks. Avoid accumulating inconsistent ad hoc digest implementations.

**Acceptance:** staging identical files or committing a handoff preserves product identity; changing gameplay invalidates the appropriate proof; changing listing copy preserves runtime proof; a genuinely changed toolchain or runtime scenario invalidates its dependent evidence.

### P1 — Treat authenticated browser access as a reusable host capability

**Observed:** the first handoff assumed an accessible “opened browser” on a headless remote Linux host. The owner needed to request SSH instructions, report disabled forwarding, and sign in repeatedly. The agent later acknowledged that Chromium/display processes were tied to transient execution. Persistent user services preserved authentication across restarts.

The [browser reference](/home/codex/projects/games-factory/.agents/skills/games-factory-delivery/references/play-console-ui-automation.md:36) already requires a preserved profile and working control facility, but its check does not explicitly exercise survival across a tool call, task pause, or process restart. The final task removed the temporary services; a persistent profile remains, but the repository does not encode that successful service setup.

**Change:** provide one reusable browser adapter with durable profile, supervised lifecycle, bounded session lock, health/readback operation, and environment-aware human access instructions. Test local and remote/headless access before requesting authentication. After real authentication, verify the developer identity and resume the prepared action automatically. Never treat the disappearance of an agent-owned process as a new user authentication obligation.

**Acceptance:** browser control survives a completed tool call and task pause; on the remote host, the first authentication request includes a usable access path; restarting the browser with a valid profile does not itself require another login.

### P1 — Validate the runtime scenario before freezing or signing

**Observed:** at 21:40 the first signed AAB could not proceed because the game lacked a committed 16 KB runtime scenario. Commit `4c5e005` added it and triggered a second snapshot/build. The development handoff [already promises a stable runtime scenario](/home/codex/projects/games-factory/.agents/skills/games-factory-development/SKILL.md:128), but the missing per-game entry was detected downstream in [`scenario_identity()`](/home/codex/projects/games-factory/tool/gf-runtime-16k:401).

**Change:** have scaffolding initialize the scenario contract location, and have development fill its real semantic actions as the UI stabilizes. Require a valid per-game scenario at `HANDOFF_READY` and in candidate preflight, before signing. Presence alone is insufficient: actions must cover the game’s actual launch/play/result/retry and relevant lifecycle behavior.

**Acceptance:** a missing or invalid scenario produces a cheap actionable failure with zero signed bundles; a normal new game reaches handoff with a source-bound scenario.

### P1 — Require meaningful replay variation and test plausible simple strategies

**Observed:** the [brief](/home/codex/vaults/obsidian/Work/GamesFactory/Games/casual-skill-test/brief.md:169) promises 45–120 second runs and seeded variation in timing, spacing, and cluster size. In the [implementation](/home/codex/projects/casual-skill-test-worktree/games/casual-skill-test/lib/game/shardsway_rules.dart:253), randomness changes only `baseAngle`. Catch and death decisions depend on radius, capacity, and timing, not angle. Pairs occur at waves 3 and 7, a triple at 11, and every subsequent wave contains one shard. Identical timed input therefore encounters the same mechanical schedule across seeds, despite different drawings.

The [policy tests](/home/codex/projects/casual-skill-test-worktree/games/casual-skill-test/test/shardsway_rules_test.dart:5) reject idle, permanent hold, and 40 ms pulses, but use different seeds. The positive policy runs for only 18 seconds. There is no checked comparison against a sweep of fixed hold/release rhythms or a simple “bank at capacity” policy over the proposed session. This review does not claim either policy dominates; it identifies an untested risk explicitly named by the brief.

**Change:** in `game-design`, `designing-mini-games`, and `implementing-gameplay-invariants`, require two concrete reachable states where different actions are preferable, and identify which generated variables change those choices. In ordinary development, compare a small bounded set of same-seed policies through the proposed session: idle, hold, rapid tap, several fixed cadences, visible greedy, and intended skilled behavior. Validate that claimed generation changes decision-relevant state. Keep this as targeted rule tests/probes, not a new expensive optimization framework.

**Acceptance:** cosmetic randomness cannot satisfy a replay-supply claim; a spec review maps that claim to source and a distinguishing check. A workflow smoke test may leave these quality claims unvalidated, but must label them accordingly.

### P1 — Separate authorization to continue from observations of play

**Observed:** after the user explicitly authorized subsequent approvals, the task still stopped for browser PASS and Android GO. More importantly, the browser prompt only asked the user to reply PASS to continue; the [feedback note](/home/codex/vaults/obsidian/Work/GamesFactory/Games/casual-skill-test/browser-feedback.md:18) subsequently characterized it as a response to a question about interaction clarity. The GO criteria in the brief describe teaching completion, a two-shard bank, comprehension, and voluntary retry, but the task contains only a GO response, not evidence that these observations occurred.

The [router implementation](/home/codex/projects/games-factory/tool/gf-workflow:1254) forces browser feedback for core-mechanic work, and its [validator](/home/codex/projects/games-factory/tool/gf-workflow:513) requires human provenance. Thus the executable default creates an extra gate beyond the two product decisions emphasized by the project guide.

**Change:** retain explicit session authorization and its exact scope; represent acceptance separately from observed player behavior. When feedback is needed, ask a question that changes a decision, such as “What caused your last loss?” or observe an uncoached first bank. When the owner explicitly requests a smoke test with delegated acceptance, record that mode and leave comprehension/fun/retention evidence unknown. Do not convert a delegated approval into fabricated play evidence. For normal work, combine browser findings with the Android decision where the same question is answered and platform-specific evidence remains covered.

**Acceptance:** the smoke-test continuation introduces no redundant approval request and makes no owner-played claim; a normal playtest records the question, actual response/observation, artifact, and resulting decision.

### P1 — Review the transitions and promises that actually fail

**Observed:** the first independent review passed lifecycle/fallback/spec checks. A later reviewer found a halo stuck after backgrounding during a hold and best-score persistence failing on a cold relaunch. Those were prototype promises, and targeted regressions were subsequently added in `3012f44`. The first review’s broad PASS statements were insufficiently discriminating. Its spec PASS also missed the replay-generation mismatch above.

**Change:** make the six review dimensions consume a compact claim-to-evidence map. For this input model, inspect background/resume while held and while recovering, including semantic activation; for persistence, inspect a true cold launch. For every generator/replay claim, inspect the generated state and its effect on choices. Reuse that matrix at candidate review and check only changed or previously unsupported claims. Do not solve this with repeated whole-game sweeps.

**Acceptance:** the original lifecycle and persistence defects would fail the prototype review, and a broad spec PASS cannot silently omit an explicit replay requirement.

### P2 — Make design exploration proportional and commercially discriminating

The design architecture is useful, but several generic rules spend effort without guaranteeing a stronger game:

- [`game-design`](/home/codex/projects/games-factory/.agents/skills/game-design/SKILL.md:33) defaults to ten candidates; the discrete-rule worker separately generates eight. Give candidate generation to one worker and pass survivors onward. In this smoke test, the request to accept the first viable suggestion should have overridden a mandatory count. The brief nevertheless describes ten as required.
- [`designing-mini-games`](/home/codex/projects/games-factory/.agents/skills/designing-mini-games/SKILL.md:50) categorically forbids the first association and aspires to a mechanic the player has never seen. Prefer a demonstrable distinctive decision over novelty asserted by the author. Explore enough alternatives to resolve a material tradeoff, then stop.
- The router’s weighted rubric covers depth, variation, challenge, anti-dominance, clarity, and cost. It does not explicitly rank target-player appeal or commercial fit, despite the factory’s income purpose. The brief identifies a future result-screen ad boundary but also states that rewarded ads have no honest benefit. That is an appropriate reason to defer ads, but not yet evidence of an income model. Ordinary selection should make a credible revenue/return-frequency hypothesis or explicitly classify the game as a learning experiment.
- Product design routed directly to implementation after a prose visual direction. That is reasonable for this smoke test. For ordinary new-game work, use one small comparison only when visual hierarchy or control readability remains uncertain; use representative live gameplay states to choose. Avoid a mandatory asset-generation or UI-exploration detour for every game.
- The balance skill defines `exploratory.best.score / monotonous.max_score` without a zero-denominator rule. Here the tested bad policies all score zero, so that ratio would not measure depth. Treat a zero baseline as a limited anti-idle result, and use full score/survival/opportunity evidence plus stronger baselines.

There is also a small storage inconsistency: [`game-design`](/home/codex/projects/games-factory/.agents/skills/game-design/SKILL.md:59) says “repository-owned game brief,” while the project and knowledge worker put the mutable brief in Obsidian. Make the craft instruction storage-neutral and route through the existing knowledge owner.

### P2 — Preserve the successful release repairs and test execution seams

The task branch contains useful fixes that are absent from inspected `main`:

| Commit | Repair | Remaining scope |
| --- | --- | --- |
| `2f675ab`, `4e75084` | Validate accepted prototype against immutable GO baseline; tighten related checks | Integrate and retain negative coverage |
| `b8b474d` | Permit committed release/workflow evidence after candidate review | Does not fix product archive ordering or unify digests |
| `4c5e005` | Add Shardsway runtime scenario | Generic scaffold/preflight omission remains |
| `f90bf82` | Reject empty listing-sync output; reconcile listing before Console readiness | Verify broader receipt schema and retry identity in focused coverage |

At 21:50 a transient Play 503 exposed an empty listing receipt and later a circular Console/listing dependency. The corrective principle already exists in the delivery skill: reuse valid artifacts, validate mutation results, reconcile before retry. Strengthen the adapter and its tests rather than adding another broad instruction to “be resumable.”

The existing skill evals are mostly dry-run prose scenarios: nine router cases, four delivery cases, and three preview cases. They test whether an agent describes the right route, not whether the real CLI can execute it. No development-worker or game-design eval file exists in the inspected subset.

Add a few inexpensive offline execution cases: tracking-only source change; handoff commit after review; post-GO hardening; missing runtime scenario before build; 503/empty listing receipt and resume; browser lifecycle across tool/task boundaries; a game with decorative-only randomness; delegated smoke-test approvals. Reuse existing fixtures and the recorded failures. Do not build a general benchmark service or repeat real Play delivery for each case.

## Recommended order

1. Review and integrate the task-branch release repairs, then fix the independently reproduced file-ordering defect. These prevent known repetitions on the next game.
2. Separate prototype/candidate check scope, move cheap prerequisite checks forward, and make release regression families independently runnable. This addresses the largest measured command-time cost.
3. Encode the working persistent-browser setup and headless authentication path; validate scenarios before signing.
4. Tighten design claim evidence, full-session policy coverage, review transitions, and feedback provenance. Add the small execution cases above.
5. Prune duplicated generation, storage wording, and repeated skill loading after the correctness changes are concrete. The parent issued ten reads referencing the development skill, but no timing evidence makes skill-text loading a primary bottleneck.

No numerical deployment-speed promise is justified by one run. A useful next-run stopping criterion is one prototype verification path, one successful candidate full check, one intended signed AAB, no artifact rebuild caused solely by recording evidence, and no repeated browser login caused by agent process lifecycle. Provider review time remains separate. Game quality should be judged from the concrete decision/variation evidence and actual player observations, not from completion of that delivery path.
