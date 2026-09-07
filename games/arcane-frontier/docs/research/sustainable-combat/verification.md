# Investigation verification

Completed 2026-09-07. This verifies a design investigation, not a playable revision.

- Production and research behavior were independently audited at source baseline
  `c6891ca46b43e7e083f108084cc041ffb7ea4924`. The inherited roster pointer alone
  was aligned with already committed wildlife evidence at `812ca19`.
- The canonical proposal resolves once by stable ID, has one active mutable body,
  and passes `./tool/gf knowledge verify arcane-frontier --json` with
  `VALID_CURRENT`. Final body SHA-256:
  `bf8f6945bf1189c495bfdb74215cfabd84341ce70bc74d36c09ffc524867d62d`.
- Local links and note/pointer hashes agree; the original source-body provenance
  is preserved through review edits. The initial pointer/frontmatter status
  validation errors were repaired before downstream review.
- Historical microarena numbers were extracted directly from the retained
  1,728-trial JSON. See `historical-summary.json` for input checksum and the
  selected aggregates. No new simulation was represented by that extraction.
- Resource alternatives use primary developer/rules sources linked in the
  canonical proposal. They support design precedents, not claims of Arcane
  balance. No third-party recommendation was treated as game evidence.
- Three independent research/review roles challenged the rules, strategy and
  progression. `independent-review.json` records findings, corrections,
  reviewed hashes and the final parent-verified wording fixes.
- Repository changes are README/pointers and research evidence only.
  `git diff --check` passes. No production source, dependency, old rule
  contract, save, artifact, preview or external release state was modified.
- Product tests, analysis and platform builds were not run: no executable
  behavior changed. The prototype's required real-reducer and runtime checks
  are specified but unexecuted.
- The active shared workflow remains owned by the concurrent environment asset
  task. No goal was stopped/replaced, no approval was manufactured, and no
  playable-verification transition was recorded.

Outcome: complete reviewed proposal for owner consideration. Selection of the
exact new mechanic/prototype contract is the next product decision; numerical
balance and human understanding remain unknown.
