# First Expedition — repository-only post-freeze review

Reviewed source: `1d87604618f64c0537125ed177536678b578f48d`
(`5afa906e46060165658b36b8c0a2af7712b24d398934b15aeaf7f253005b37f3`
Git-visible build snapshot).

This is an independent, repository-evidence-led review of the frozen product,
not owner or target-player feedback. It inspected production reducers, UI and
location construction, distinguishing tests, both compiled targets, browser
captures and an exact-APK physical-device scenario.

## Outcome

**PASS for owner-acceptance readiness.** No open critical or high-severity
implementation finding remains. The material experience is not accepted until
the owner plays this exact artifact and returns GO, CHANGE, PIVOT or KILL.

One high-risk edge was found during the device run: selecting the current cell
could create a zero-step route and crash on commit. Source commit `1d876046`
made that route invalid in the authoritative reducer, disabled commit in the
UI, and added a state-preservation regression test. The fixed APK was rebuilt,
requalified and the complete device scenario was repeated; the blocked state is
retained as `device/08-zero-step-blocked.png`.

## Claim-to-evidence assessment

| Review axis | Result | Evidence |
| --- | --- | --- |
| Product contract | PASS | Production flow contains refuge, two expedition sites, six inhabitants, research/preparation, exploration, combat, consequence, return, progression, defeat/recovery and persistent continuation. The complete loop and both sites were exercised on the fixed APK. |
| M1 / B1 / W2 coherence | PASS | Reducer tests cover Preview → Cast, targets/costs, intentions, warning/grace, combat/resource pressure, rewards, quests, knowledge, material transfer, return and recovery. Runtime labels expose the same authoritative facts. |
| Bounded variation and fallback | PASS | Production generation tests exercise every 3-history × 2-transform family, determinism, 32-attempt admission, exact allocations and the truthful fallback manifest. No runtime model or unbounded catalogue is present. |
| Gameplay invariants | PASS | Wait pressure causes defeat; blocked and zero-step actions do not advance; movement alone does not award the expedition objective; reward and receipt guards prevent duplicate application; recovery is explicit and carries its intended cost. |
| Location framework | PASS | The refuge uses branching topology, the Glasshouse uses a loop and the Service Court uses a spine through the game-facing campaign construction boundary. Seed sweeps verify topology, continuous networks, occupancy, mounts and circulation; browser and device images verify layering and readability. |
| Persistence/lifecycle | PASS | Campaign uses its own versioned envelope. Tests cover save-before-publish, duplicate commands, ambiguous-write readback, corrupt and incompatible saves, backgrounding, restart and return. The exact APK passed force-stop/cold-Continue, defeat/recovery and return-to-menu. Training-v1 and training-v2 bytes stayed unchanged. |
| Accessibility/input | PASS_WITH_LIMITATIONS | Touch-first semantic controls, keyboard aliases, 2× text, reduced motion and mute are covered by widget/integration tests. Phone captures show no undersized visible semantic controls and no essential color-only state. Manual TalkBack and hardware-controller sessions were not run. |
| Visual quality | PASS_WITH_LIMITATIONS | Browser and Pixel captures were inspected at map overview and interaction detail. Architecture, environmental networks, objects, actors and route layers are coherent and meaningfully different by site. Whole-map glyphs are necessarily compact on a phone; named points and action cards carry readable detail. |
| Placeholder/capability/fallback | PASS | No developer-only surface or promised-but-disabled catalogue appears in the player flow. Capability inventory is `local_only_no_sdk`, with no Android permission and no backend, analytics, ads or network runtime. Corrupt/incompatible saves and history admission fail truthfully. |
| Scope control | PASS | Training is separate; wildlife expansion, endless campaign, backend, analytics, monetization, local runtime model, additional biomes and release work remain absent. Version `0.2.0+6` deliberately has no initialized release state. |

## Remaining product uncertainties

- Whether consequence previews feel sufficiently predictable in unassisted play.
- Whether discoveries feel useful rather than merely descriptive.
- Whether exploration and combat choices feel varied and consequential over a
  10–20 minute first session.
- Whether the resulting journal, progression and unfinished investigations give
  the owner a specific voluntary reason to continue.

Only the non-leading owner playtest in `tester-instructions.md` can resolve
those questions. Automated and agent review must not manufacture that outcome.
