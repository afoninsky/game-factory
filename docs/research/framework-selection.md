# Framework selection for agent-built Android games

Status: research complete; owner decision recorded 2026-08-31 after reviewing the GamesFactory strategy and applying a strict zero-hidden-payment gate.

This document is retained as implementation-decision evidence from the original
research task. It is not a second source of generic portfolio policy. Current
product, monetization, and release guidance remains available in the read-only
Obsidian project `Work/GamesFactory`. Those documents are inputs, not authority
over framework-specific implementation or workflow ordering.

## Outcome

Use **Flutter + Flame**. The owner selected it because it matches native Android's
agentic-development score closely while preserving source reuse for future web,
desktop, and iOS targets. Native Kotlin/Compose was rejected as the portfolio
framework because its Android-only scope conflicts with that requirement.

The original Android-first research ranking is retained below as evidence:

1. Native Android — Kotlin + Jetpack Compose/Canvas
2. Flutter + Flame
3. libGDX

That ranking optimized for the currently planned Android products and did not
treat future platform adoption as a hard requirement. The owner's product
constraint legitimately changes the final choice. [ADR 0001](../architecture/decisions/0001-use-flutter-and-flame.md)
is now authoritative; the first vertical slice must still prove the complete
agent-only development and release path.

## Strategy reviewed

The following Obsidian sources were reviewed:

- `Work/GamesFactory/GamesFactory.md`
- `Work/GamesFactory/01 Reusable monetization strategy.md`
- `Work/GamesFactory/02 Clone experiment - candidate ranking.md`
- `Work/GamesFactory/03 Niche experiment - candidate ranking.md`
- `Work/GamesFactory/04 Agentic game delivery runbook.md`
- `Work/GamesFactory/05 Game release execution runbook template.md`

They describe a bounded validation experiment rather than a content factory. Only two prototypes are initially planned:

- **Endless block placement**: grid placement, drag input, seeded piece generation, local scoring, and simple vector or sprite presentation.
- **Checkout Blitz**: a 60-second route-selection game driven by finite local arithmetic.

The next-ranked concepts—arrow tap-away, water sort, Signal Flags Sprint, and Beta Recall—have the same technical shape: deterministic state machines, grids, taps/drags/swipes, timers, procedural generators or solvers, simple audio/haptics, and local persistence.

The current portfolio does **not** require 3D, complex physics, cinematic tools, visual scene authoring, multiplayer, accounts, a game backend, user-generated content, or a live-ops content treadmill. A rich general-purpose game editor therefore carries little value for the initial products.

The reusable production shell is Android-specific:

- AdMob and the User Messaging Platform;
- Google Play Billing;
- Firebase Analytics, Crashlytics, and Remote Config;
- rewarded ads first, with automatic interstitials off by default;
- one permanent `remove_interrupting_ads` entitlement;
- provider-neutral interfaces and fakes so platform SDKs never own gameplay transitions;
- injectable clocks and random sources for deterministic tests.

The runbooks propose that code, tests, builds, emulator/device control, evidence capture, and documentation belong to AI agents. Their durable, artifact-linked evidence and explicit human boundaries are useful checklist inputs. The repository may reorder their steps to reduce wasted work while preserving those outcomes. The human owner remains responsible for product intent and material external account, legal, financial, and production-publication decisions—not for operating an IDE or the test device.

That paragraph records the original research boundary. The current repository
workflow supersedes its physical-device and per-mutation approval language:
agents own the always-on Pixel and contract-authorized signing/internal/closed
work. Normal product interaction is limited to design approval and prototype
GO/PIVOT/KILL; unavailable account authentication or Console controls are
access assistance, not new product decisions.

## Current host baseline

The research was checked against the actual host on 2026-08-31: Debian 13 (x86-64), headless with no `DISPLAY`, OpenJDK 21 and Node.js 22 available, and Xvfb installed. Android SDK command-line tools, `adb`, bundletool, Flutter/Dart, and Godot were not installed. Installation state did not add or subtract score; it defines what the fresh-host spike must reproduce. No framework, SDK, IDE, or project scaffold was installed during this research.

## Non-negotiable eligibility gates

A candidate is selectable only if all of the following are true.

1. **Unconditionally free local production path**
   - No engine seat, subscription, royalty, runtime fee, or revenue-dependent licence.
   - No framework-imposed paid Android export, cloud build, commercial editor, essential plugin, MCP server, hosted AI credits, development account, or authoring/build backend.
   - Optional paid products are acceptable only when the documented standard path remains complete, local, and free.
2. **Linux and no-user-IDE path**
   - Agents can format, analyze, test, build, install, run, inspect, inject input, capture evidence, and generate an AAB through commands.
   - A GUI may be an optional agent-launched diagnostic under a virtual display. It may not be a required authoring or release step.
3. **Current Android production path**
   - The stack can produce a current AAB, target the required Android API, support 64-bit devices and 16 KB page-size validation, and integrate ads, consent, billing, analytics, crash reporting, and remote configuration.
4. **Agent-verifiable behavior**
   - Rules can be tested without a display or vendor SDK.
   - Runtime state, logs, screenshots or layout data, and touch input are accessible to automation.
   - Repository state is primarily text and produces useful source-located diagnostics.

“Has an MCP” is not itself a gate. No evaluated game stack has a proven, free, production-grade engine-specific MCP that should be placed on the critical path. Stable CLIs, build tools, test APIs, device automation, and official skills are more important; MCPs remain optional accelerators.

Owner-approved Google Play, AdMob, and Firebase accounts are explicit product distribution, monetization, and observability requirements—not framework-imposed development services. They enter only after the repository workflow reaches the relevant production phase; ordinary local build and game testing must work without them or any mandatory bill.

## What “free” includes—and does not include

The gate covers the framework and the mandatory local development, test, debug, and build path.

It does not make the business free. These framework-independent costs remain:

- Google Play charges a [US$25 one-time developer registration fee](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en).
- Monetized digital purchases are subject to [Google Play service fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en-GB), whose rate depends on program, market, transaction, and revenue.
- Tax, refunds, payment operations, marketing, art/audio acquisition, devices, CI capacity, and AI-agent model usage may cost money.
- [AdMob is free to use](https://support.google.com/admob/answer/7356092?hl=en), but revenue depends on auction and policy economics.
- Firebase Analytics and Crashlytics have no-cost use documented on the [Firebase pricing page](https://firebase.google.com/pricing). Beginning 2026-09-01, Remote Config's Spark plan allows up to 100,000 direct fetches per project per day and then eventually throttles; Blaze bills excess usage under the [Remote Config pricing policy](https://firebase.google.com/docs/remote-config/pricing). Games must keep safe local defaults and must not require Blaze.

Those costs must be budgeted separately; they are not hidden framework charges and do not change the relative engine ranking.

## Evaluation method

Every candidate receives a diagnostic score from 1 to 5 on six criteria, but gate state determines selectability and ordering before the score is considered:

| Criterion | Weight | Meaning |
| --- | ---: | --- |
| Agent-only workflow and observability (`A`) | 30% | CLI completeness, structured diagnostics, deterministic tests, runtime inspection, screenshots, and input automation |
| Zero-cost independence and governance (`C`) | 20% | Durable free development/build path without required paid tools, quotas, royalties, or framework accounts |
| Android production and monetization (`P`) | 20% | AAB and lifecycle maturity plus ads, consent, billing, Firebase, and native SDK maintenance |
| Exact GamesFactory fit (`F`) | 15% | Suitability for the selected deterministic 2D/UI/vector games without unnecessary machinery |
| Current Linux/headless path (`L`) | 10% | Support on the current Linux host without user-operated GUI tooling |
| Documentation and maintenance (`D`) | 5% | First-party documentation, release activity, ecosystem depth, and upgrade clarity |

The normalized score is:

`score = 6A + 4C + 4P + 3F + 2L + D`

Scores compare these candidates for this project; they are not general engine-quality ratings. A failed gate takes precedence over a higher raw score.

## Historical research ranking

The ranks and candidate narratives in this section preserve the original
Android-first evaluation. They explain the evidence but are superseded as a
framework decision by the owner outcome and ADR 0001 above.

| Rank | Candidate | Gate | A | C | P | F | L | D | Score | Project-specific result |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | Native Android: Kotlin + Compose/Canvas | Pass | 5 | 5 | 5 | 5 | 5 | 5 | **100** | Smallest stack, direct Android SDKs, strongest first-party command and inspection path |
| 2 | Flutter + Flame | Pass | 5 | 5 | 4 | 5 | 5 | 5 | **96** | Best cross-platform fallback and excellent code-first 2D/UI workflow |
| 3 | libGDX | Pass | 4 | 5 | 4 | 5 | 5 | 4 | **89** | Static JVM/Gradle/JUnit workflow fits agents better than a scene editor |
| 4 | Defold | Conditional on local Extender | 4 | 5 | 4 | 5 | 4 | 4 | **87** | Strong engine automation, but monetization extensions require a proven self-hosted native-extension build path |
| 5 | Godot + typed GDScript | Pass | 3 | 5 | 4 | 5 | 5 | 5 | **84** | Mature free engine, but editor/scene value is largely unused and Android plugins add risk |
| 6 | Phaser + Capacitor | Pass with free path only | 4 | 4 | 3 | 5 | 5 | 5 | **82** | Strong web automation; native bridges and paid official agent products weaken the fit |
| 7 | MonoGame | Pass | 4 | 5 | 3 | 4 | 4 | 4 | **80** | Free and code-first, but requires more game and Android platform infrastructure |
| 8 | Bevy | Pass | 4 | 5 | 2 | 3 | 5 | 3 | **74** | Excellent Rust/ECS tooling; mobile integration and release churn are disproportionate |
| 9 | KorGE | Pass with material risk | 3 | 5 | 3 | 4 | 4 | 2 | **72** | Kotlin is attractive, but documentation and ecosystem maturity are weaker |
| 10 | GDevelop source-only path | Conditional | 2 | 3 | 3 | 5 | 4 | 4 | **63** | Open-source core can be free, but its strongest hosted/AI paths have limits and its visual workflow is a poor agent baseline |

Three additional contenders were evaluated but fail a hard gate:

| Candidate | Raw score | Failed gate | Result |
| --- | ---: | --- | --- |
| Cocos Creator | 69 | Stable Creator editor is Windows/macOS-oriented; the newer CLI/MCP path is alpha, not a proven Linux production path | Not selectable |
| Solar2D | 64 | Free licence, but no supported Linux-to-Android production build path was established | Not selectable |
| Unity 6 | 58 | Personal is revenue-capped, Pro becomes mandatory above the threshold, and the current headless Debian host is outside the documented editor baseline | Not selectable |

GDevelop remains in the ranked table only as an audit candidate. It becomes selectable only if a spike proves an account-free, source-driven, local Android pipeline with no visual authoring dependency. It is not a recommended fallback.

## Top three

### 1. Native Android: Kotlin + Jetpack Compose/Canvas

Why it was chosen:

- **It exactly matches the products.** Compose Canvas can render grids, symbols, paths, shapes, text, sprites, and simple effects. Compose handles menus, settings, consent surfaces, responsive layout, and accessibility semantics. Pure Kotlin owns deterministic rules, generators, solvers, scoring, persistence state, clocks, and randomness.
- **It removes integration layers.** AdMob, UMP, Play Billing, Firebase, Android lifecycle, process-death handling, haptics, audio, API-level changes, and packaging are consumed directly rather than through an engine bridge plus community plugin.
- **It has the strongest no-IDE agent path.** Gradle, Android command-line tools, managed emulators, `adb`, `logcat`, UI/layout inspection, screenshots, input injection, tests, and bundle tooling cover the whole loop. Google's [Android CLI](https://developer.android.com/tools/agents/android-cli) is explicitly agent-first and adds project creation, SDK/emulator management, deployment, JSON layout, annotated screenshots, documentation access, and skills. [Stable version 1.0 first shipped in May 2026](https://developer.android.com/tools/agents/android-cli/release-notes), followed by 1.0.x updates.
- **It has official agent guidance.** Google publishes [Android skills documentation](https://developer.android.com/tools/agents/android-skills) and an [official skills repository](https://github.com/android/skills), including Codex packaging.
- **The free baseline is durable.** Android development tools have a no-charge local path under the [Android legal terms](https://developer.android.com/legal); AndroidX is [Apache-2.0 licensed](https://github.com/androidx/androidx/blob/androidx-main/LICENSE.txt); and Kotlin is [free, open source, and Apache-2.0](https://kotlinlang.org/docs/faq.html).

Important cautions:

- Android CLI is new. It is an accelerator, not the foundation of reproducibility. The stable fallback remains Gradle plus the SDK command-line tools, emulator, `adb`, and bundletool.
- The separate `android studio ...` commands in Android CLI are preview features that require the IDE; they must not enter the required workflow.
- Compose is not a game engine. The spike must prove frame pacing, gesture handling, animation, audio, suspend/resume, and rendering performance for the endless-block prototype.
- [Compose screenshot testing](https://developer.android.com/studio/preview/compose-screenshot-testing) is still experimental. Runtime screenshots plus semantic/layout assertions must remain available independently.

Primary implementation evidence:

- [Command-line build and AAB generation](https://developer.android.com/build/building-cmdline)
- [Command-line Android tests](https://developer.android.com/studio/test/command-line)
- [Gradle-managed devices](https://developer.android.com/studio/test/managed-devices)
- [Compose Canvas drawing](https://developer.android.com/develop/ui/compose/graphics/draw/overview)
- [Compose semantics and testing](https://developer.android.com/develop/ui/compose/testing/semantics)

Recommendation: use a small GamesFactory framework over native Android, not a home-grown general game engine. Keep gameplay as pure Kotlin state transitions; make Compose/Canvas a presentation and input adapter; keep vendor SDKs behind the capability interfaces already defined by the monetization strategy.

### 2. Flutter + Flame (historical rank; selected afterward)

Why it was chosen:

- Flutter and Flame are unusually well matched to small 2D/UI games, deterministic Dart logic, widget tests, golden tests, hot reload, DevTools, and command-line Android builds.
- Flutter explicitly advertises [no seat charges or usage fees](https://flutter.dev/games), and Flame uses the [MIT licence](https://github.com/flame-engine/flame/blob/main/LICENSE).
- Flutter publishes [official AI-development guidance](https://docs.flutter.dev/ai/get-started) and the Dart ecosystem has official [agent skills](https://github.com/dart-lang/skills).
- Google maintains Flutter integration paths for [Mobile Ads](https://developers.google.com/admob/flutter/quick-start), while Play purchases are exposed through the Flutter team's [`in_app_purchase` package](https://pub.dev/packages/in_app_purchase).
- It preserves an excellent Linux/text-first workflow and would make future iOS or web delivery easier.

Why it ranked second in the original Android-only model:

- Cross-platform abstraction was not treated as required by that model; the
  owner's later requirement is why Flutter + Flame was selected.
- Ads, billing, consent, Firebase, lifecycle, and packaging add a Flutter plugin layer without reducing the native Android obligations.
- The official Dart MCP server is still described as [experimental/work in progress](https://github.com/dart-lang/ai/blob/main/pkgs/dart_mcp_server/README.md); it cannot be treated as production infrastructure.
- At research time the host did not yet have Flutter/Dart installed. The pinned
  toolchain and build path have since been installed and verified.

Decision: select Flutter + Flame for the vertical slice. Its portability and
game-loop/rendering abstractions justify the plugin layer for this portfolio.

### 3. libGDX

Why it was chosen:

- **It is fully free and locally buildable.** [libGDX is Apache-2.0 and charges no licence fees](https://libgdx.com/funding/). Its generated projects use Gradle, and its [deployment documentation](https://libgdx.com/wiki/deployment/deploying-your-application) covers Android artifacts without a commercial editor or hosted build.
- **It fits autonomous code work.** Java or Kotlin supplies strong compiler diagnostics; pure rules use ordinary JUnit tests; Gradle gives machine-readable failures; and desktop render/input smoke tests do not require an engine editor.
- **It keeps Android integration direct.** The Android launcher module can implement the same provider-neutral interfaces for AdMob, UMP, Billing, Firebase, lifecycle, haptics, and storage instead of depending on engine-specific native-extension marketplaces. libGDX explicitly documents [platform-specific interface injection](https://libgdx.com/wiki/app/interfacing-with-platform-specific-code).
- **It supplies the useful part of a game framework.** The [application framework](https://libgdx.com/wiki/app/the-application-framework) covers rendering, input, audio, files, and lifecycle across backends without imposing visual scene authoring.
- **Project state stays reviewable.** The official [project-generation path](https://libgdx.com/wiki/start/project-generation) produces text-based Gradle modules that agents can inspect and change from Linux.

Why it is third:

- It provides no mature official game-specific MCP or first-party agent skill set; the workflow succeeds through Gradle, JVM tooling, and Android automation instead.
- It requires more UI, accessibility, layout, and product-shell code than Flutter, and more rendering infrastructure than Compose for UI-shaped games.
- Ads, billing, consent, and Firebase still require project-owned Android adapters and release testing.
- Its cross-platform abstraction is unnecessary today, so native Android remains the smaller choice.

Recommendation: use libGDX only if the Flutter vertical slice exposes a
material runtime or plugin constraint while the project still prioritizes
static diagnostics, local builds, and a portable game-loop abstraction over a
scene editor.

## Remaining ranked candidates

### 4. Defold

Defold is a compact 2D engine with a strong asset pipeline, animation, input, audio, scene model, [Bob command-line tooling](https://defold.com/manuals/bob/), [official AI-agent guidance](https://defold.com/manuals/ai-agents/), and documented [Android bundling](https://defold.com/manuals/android/). The Defold Foundation promises no subscription, royalty, or licence fee under its [free-use commitment](https://defold.com/open/) and [source-available licence](https://defold.com/license/). The licence permits commercial games but requires its licence/copyright notice to accompany derived distributions; that is a publishing obligation, not a fee.

Defold is now conditional rather than top three. Games that use native extensions are compiled by Defold's Extender build service by default; the [native-extension documentation](https://defold.com/manuals/extensions/) permits a self-hosted Extender, but the project must pin and prove that local path. The official [AdMob extension](https://defold.com/extension-admob/) is not sufficient evidence for the complete AdMob/UMP/Billing/Firebase shell; UMP guidance currently includes [community-maintained integration](https://forum.defold.com/t/admob-ump/78541). Until a fallback spike proves those extensions and a self-hosted build from a fresh Linux checkout, Defold does not satisfy the no-mandatory-cloud-build gate.

### 5. Godot

[Godot is MIT-licensed and permits commercial use](https://godotengine.org/license/), with capable [command-line and headless operation](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html). It has the strongest open conventional-engine ecosystem in the lower ranks. For this portfolio, scene-editor richness adds little; GDScript diagnostics, import state, user-script test conventions, and community-maintained Android monetization plugins increase autonomous-maintenance risk.

### 6. Phaser + Capacitor

[Phaser's core is MIT-licensed](https://phaser.io/download/license), and TypeScript plus browser automation is highly agent-friendly. The free baseline must use local source tooling, Playwright-style browser tests, and Capacitor without paid Phaser services. The [Phaser Editor costs $12 per month](https://www.phaser.io/pricing), and the hosted [Game Agent MCP is usage-billed](https://www.phaser.io/news/2026/07/phaser-game-agent-mcp-setup); both are explicitly excluded. WebView/native bridges for ads, billing, consent, Firebase, lifecycle, and performance keep it below native stacks.

### 7. MonoGame

[MonoGame is free and open source](https://monogame.net/) and offers a deterministic, code-first C# loop. Its lower-level framework, Android platform glue, UI/accessibility work, and smaller agent-specific ecosystem make it less economical for these UI-heavy products.

### 8. Bevy

[Bevy is free under MIT or Apache-2.0](https://bevy.org/learn/quick-start/introduction/) and Rust provides excellent compiler feedback. Bevy's own introduction warns that it is still early, documentation can be sparse, and breaking releases are frequent. Android monetization bridges and mobile production maturity are a poor trade for these simple games.

### 9. KorGE

[KorGE is permissively licensed](https://github.com/korlibs/korge) and Kotlin/Gradle aligns with the native shell. Its smaller ecosystem and its own [documentation caveats](https://docs.korge.org/faq/) make long-term autonomous maintenance less predictable than native Android or libGDX.

### 10. GDevelop source-only path

GDevelop's open-source core is attractive for simple 2D games, but its [official pricing](https://gdevelop.io/pricing) applies quotas to cloud Android builds and AI, and account users above its stated revenue threshold need Pro. A strictly free evaluation must avoid accounts, hosted builds, AI credits, and paid services entirely. That leaves a less-proven source/manual tooling route and a visual-editor-centered data model, so it is conditional and not recommended.

## Hard-gate failures

### Cocos Creator

Game use is currently free, but the stable Creator editor's documented host path is Windows/macOS rather than this Linux environment; see the [Creator introduction](https://docs.cocos.com/creator/3.8/manual/en/getting-started/introduction/index.html). The newer [Cocos CLI releases](https://github.com/cocos/cocos-cli/releases) are still alpha. That is not a production-ready, no-IDE Linux path.

### Solar2D

Solar2D truthfully advertises [MIT licensing with no hidden fees, charges, or royalties](https://solar2d.com/). It fails for a different reason: its [official system requirements](https://docs.coronalabs.com/guide/start/systemReqs/index.html) do not establish a supported Linux-to-Android build path. Free licensing cannot compensate for a missing host workflow.

### Unity 6

Unity has mature tooling, but it violates the unconditional-cost requirement. [Unity Personal is limited by a $200,000 revenue/funding threshold and Pro is paid](https://unity.com/products/pricing-updates). Its current [Linux editor requirements](https://docs.unity3d.com/6000.0/Documentation/Manual/system-requirements.html) also do not cover this headless Debian baseline. Core MCP/CLI access may exist in Personal, but integrated AI capabilities are subscription/credit-limited; none of that overrides the licence gate.

## Agent-tooling reality

The tooling ranking differs from the project recommendation:

- Unity has the broadest mature proprietary/community agent ecosystem, but the cost and host gates disqualify it.
- Godot has strong headless CLI, LSP/DAP, and community MCP options, but those do not remove Android plugin maintenance.
- Flutter has strong official Dart/Flutter skills and runtime tooling, but its MCP is experimental.
- Phaser has superb generic browser automation, while its official editor and hosted Game Agent are paid.
- Defold has unusually good official agent documentation and HTTP/automation surfaces, but some editor-side capabilities remain experimental.
- Native Android has the strongest stable underlying CLI/device/test platform and newly official agent-first tools; it does not need an engine MCP to be automatable.

Accordingly, the mandatory workflow should use stable framework CLIs and machine-readable test/device interfaces. Skills and MCP servers can shorten work, but every essential operation must remain possible without them and without payment.

## Required vertical-slice validation gate

Build only an **endless-block-placement** gameplay spike in Flutter + Flame.
Before its behavioral gate, agents must prove:

1. owner-approved core mechanic and behavioral success/kill criteria;
2. pinned, documented local tool bootstrap on Linux without Android Studio or a cloud account;
3. deterministic seeded gameplay tests against plain Dart, fake storage, fake clock, and fake platform capabilities;
4. responsive Flame rendering, Flutter overlays, drag/tap input, animation, audio/haptics, pause/resume, process death, and save recovery;
5. formatting, static analysis, unit tests, UI tests, and debug artifacts through root commands;
6. emulator/device creation, install, launch, input injection, `logcat` collection, semantic/layout inspection, and screenshot evidence through commands;
7. API 36 targeting, ARM64 inclusion, and static 16 KB bundle/ELF evidence from a debug AAB;
8. reproducibility without paid MCPs, paid IDEs, cloud builds, hosted AI credits, or optional Firebase billing.

The scaffold may use a proposed publisher-prefix package/name locally so the
device-reviewed APK needs no later identity migration, but it remains
publishing-ineligible and externally inactive. Only after the gameplay
prototype passes its behavioral gate should production commitment activate
that exact identity and prove release signing, a release AAB, Play-generated APK
delivery, and 16 KB runtime behavior. After the
MVP gate, the production capability slice may add approved test-mode AdMob/UMP,
Play Billing sandbox and fake contract tests, Firebase event/crash validation,
and failure-safe offline behavior.

Signing credentials remain outside the repository. After prototype GO binds the
release contract, agents may provision and use them through the isolated signer
for the exact internal/closed candidate without another product approval.

Re-score the evidence rather than forcing Flutter through a failed spike. Prefer
libGDX if Flutter's plugin/runtime boundary creates a material production
constraint while local static diagnostics and a portable game loop remain
priorities.

## Final recommendation

Proceed to a bounded Flutter + Flame capability spike. The expected production
stack is:

- plain Dart deterministic domain/gameplay modules;
- Flame for the playable surface, input components, and temporal feedback;
- Flutter widgets and overlays for screens and accessibility-heavy controls;
- provider-neutral Flutter capability contracts with Android vendor adapters;
- Flutter CLI, Dart analyzer/tests, `flame_test`, Android SDK tools,
  emulator/`adb`, and runtime screenshots/logs for agent execution and evidence.

This decision preserves the no-seat, no-royalty, no-paid-export, no-user-IDE path
while satisfying the owner's future cross-platform requirement. Store, service,
and platform-host costs remain explicit and framework-independent.
