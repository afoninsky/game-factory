# P0 implementation verification

Date: 2026-09-05. Outcome: technically verified private browser feedback slice.
Owner comprehension, appeal, voluntary replay and longer-term balance remain
unobserved. This report grants no P1/P2 or release authority.

## Exact artifact

- Goal: `arcane-frontier-1ac629f67ebf9790` (`web-feedback-ready`).
- Approved criteria: `d607e7f7302e5be4f2ed21136bafad4c5b6ada1fd1c90b89f63deaf10fcb97aa`.
- Product fingerprint: `78b5eeac2b36506585a9ac0cf63f7238add7b874ae0794c53dde9b48c376aa29`.
- Web fingerprint: `6f0ba32c4950a6bb2a5d54d56a9beea9426aeeb3590001c2a1dcebea888020fa`.
- Build source archive: `5ada9ff0b1e59e787c36d755061335a878b87ddcf0936fc58c9c54c5b7976dd6`.
- Web archive SHA-256: `37030014ce9cba61e5458121b0cdb69dfcbdfec2fc011099ee70513011ec654b`.
- Android debug APK SHA-256: `8d0c98cb1f43ec62d67210a6b8d0bc6b8087b5f9ab0beb4eef08a0619f02cac2`.
- Private preview: <http://192.168.1.110:48591/>. Managed status reports running,
  healthy, verified artifact and current product source. Later evidence-only
  commits may change the repository archive hash without changing this product.

Artifacts are retained beneath `.gf/artifacts/arcane-frontier/<build-source>/`.
The Android artifact compiled successfully; it has not been installed or
exercised on a physical device in this P0 browser handoff.

## Claim-to-evidence map

| Implemented claim | Distinguishing evidence | Result and limit |
| --- | --- | --- |
| Shared step has defined displacement, movement, impact and hazard ordering | `test/game/laboratory_test.dart`: A–D traces, contested movement with reversed actor storage, moving Heat target, Cold on simultaneous entry, overkill, carried sample and posthumous pickup | Pass; finite P0 vocabulary only |
| Situations call for different useful plans | Browser UI playthrough of all eight studies | Briar 9 steps/11 focus; protected ember 8/10; frozen crossing 11/10; Force/water 3/11; Force/wall fails but retreat/Heat succeeds in 3/8 |
| Observable motion conflicts match rules | Browser UI: departing target, contested cell, final strike | Heat Touch misses a moving target; competing moves both stop; lethal Heat does not erase the committed strike |
| Free preparation/inspection and deliberate commitment | Widget tests, browser hints/idle, independent review | No time/resource change until commitment; long press supported; invalid and repeated action IDs cannot advance |
| Durable complete state and recovery | `test/session_test.dart`: write failures before/after commit, uncertain readback, serialization and corrupt save; browser fresh application tab resumes and finishes a saved study | Pass for Dart/session and real browser storage; Android interruption/fault injection not yet exercised |
| Accessible control activation and preview | Widget tests for long press, textual blocked Force, focused Notes+Space and Inspect+Enter; independent review | Pass for those behaviors; no claim of comprehensive TalkBack evaluation |
| Responsive illustrated surface | Actual Chromium screenshots at 1200×900 and 390×844; widget test at 360×800 with 2× text | No observed overflow; narrow screens scroll to additional controls/logs |
| Concurrent visual feedback and reduced motion | Renderer review; browser runs with reduced motion and with animation enabled | Shared spell/strike/terrain pulses, movement and reactions implemented; no audio in P0 |

`./tool/gf verify arcane-frontier --profile prototype` returned READY after
manifest, lockfile, formatting, clean static analysis and all **24 tests**.
Final scoped check log: `.gf/runs/gf-20260905T182019Z-3185321-21250.log`, SHA-256
`8fbef82e280a0a7a2b23d00aa6b7a3e8d33ff7e1bf2cee5126e8aec11890e60d`.
Both platform builds ran on the Kubernetes runners.

Browser evidence is retained under `.gf/evidence/arcane-frontier/p0-browser/`:
`runtime-checks.json`, reproducible controller `runtime-check.cjs`, current
preview status, and screenshots. All 11 runtime assertions passed with zero
browser page errors. Runtime result SHA-256:
`2c78bbd3509e3b15e3bae495162dff805a97dc303637c63413418f020d4b5242`.
The controller activates Flutter semantics and performs actual UI actions;
it reads the saved value to assert outcomes without injecting gameplay state.

## Independent review disposition

The independent P0 reviewer checked the resolver, save adapters and session,
then the interface against the exact contract. Addressed findings: native save
acknowledgement, malformed saved intentions/outcomes, missing miss explanations,
recovery serialization, long-press inspection, semantic Force destinations,
concurrent impact presentation, playable conflict probes, optional introductory
experiments, and focused keyboard activation. The final focused review confirmed
the material keyboard defect is fixed.

Accepted minor limitation: the ancestor key-repeat guard also suppresses held
arrow scrolling in ordinary UI; pointer/touch scrolling and individual key
presses remain available. This does not change world rules or block feedback.

Next evidence is owner play of this exact slice: can the shared-step outcome be
predicted after the optional hints, and does a surprising result invite another
experiment? Expansion remains contingent on that observation.
