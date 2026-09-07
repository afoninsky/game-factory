# Game knowledge storage

This document defines the repository-facing contract for high-level Games
Factory Markdown. Use
`.agents/skills/games-factory-knowledge/SKILL.md` for the agent workflow.

## Responsibility split

Obsidian owns high-level material that benefits from owner review and direct
editing. Each game has one folder:

`Work/GamesFactory/Games/<slug>/`

Notes may use nested lowercase kebab-case folders, for example
`Work/GamesFactory/Games/<slug>/world/history.md`. Pointers retain the full
vault-relative path. Traversal, empty path segments and symlinks are rejected;
stable-ID uniqueness is checked across the entire game folder.

The verifier uses `/home/codex/vaults/obsidian` on the current agent host. When
the `obsidian-vault` discovery process finds the accessible vault at another
canonical absolute path, set `GF_KNOWLEDGE_VAULT_ROOT` for the workflow and
verification commands. A missing configured root means the vault is genuinely
unavailable and permits the filesystem fallback; a relative, symlinked, or
non-directory root is rejected rather than treated as an outage.

Qualifying material includes game briefs, player and experience decisions,
mechanic contracts, visual direction, normalized feedback, playtest
conclusions, naming/commercial research, high-level reviews, and owner-facing
game ADRs.

The repository owns everything executable or machine-consumed: source, tests,
schemas, technical configuration and documentation, workflow/release state,
receipts, binaries, generated web output, screenshots, logs, and asset
provenance. Infrastructure, security, signing, framework, and tooling ADRs also
remain in the repository.

Obsidian never replaces `release-state.json`, Git history, or retained
evidence. A note may describe a decision's rationale, but only the appropriate
machine receipt can authorize a transition.

## Identity and frontmatter

Use a permanent ID independent of the filename:

`games-factory:<slug>:<document-purpose>`

A canonical vault note or active fallback has at least:

```yaml
---
type: game-design-brief
status: active
project: GamesFactory
game: example-game
gf_note_id: "games-factory:example-game:design-brief"
gf_repository_pointer: "games/example-game/docs/design/brief.md"
gf_source_content_sha256: "<initial-source-or-first-body-sha256>"
gf_sync_base_sha256: "<last-common-markdown-body-sha256>"
updated: 2026-09-04
---
```

`gf_source_content_sha256` is immutable provenance. During migration it is the
SHA-256 of the full pre-migration repository file. For a new note it is the
initial Markdown-body hash. `gf_sync_base_sha256` is the last body known to be
identical across the active storage boundary and advances only after a
successful verified create, edit, or promotion.

When a body hash differs from the recorded base, first classify the changed
facts and invalidate their workflow dependency closure. Advance the base in the
vault note and repository pointer only after that classification is durable;
updating it earlier would hide an unclassified semantic edit from the read
barrier.

Calculate a body hash over UTF-8 bytes beginning with the first content line
after frontmatter, excluding the frontmatter and its single separating blank
line. Preserve LF line endings and the final newline. Do not hash generated
timestamps or mutable frontmatter.

An established repository design path may become a locator with:

```yaml
---
type: games-factory-note-pointer
status: migrated
game: example-game
gf_note_id: "games-factory:example-game:design-brief"
vault_path: "Work/GamesFactory/Games/example-game/brief.md"
gf_source_content_sha256: "<immutable-provenance-sha256>"
gf_sync_base_sha256: "<last-common-markdown-body-sha256>"
gf_migrated_body_sha256: "<initial-migrated-markdown-body-sha256>"
---
```

Keep the pointer concise. It must not contain a second editable summary of the
design. `gf_migrated_body_sha256` is immutable and appears only on migrated
pointers as migration provenance. Release receipts under the current contract
bind the exact pointer-file bytes; pre-pointer body hashes are not accepted as
substitutes.

## Filesystem fallback

If the configured vault cannot be accessed, use:

`games/<slug>/docs/knowledge-fallback/<document>.md`

The fallback is for the same high-level Markdown, not low-level evidence. It
uses the same `gf_note_id` and frontmatter fields and should record
`storage_status: fallback-active`. Never create a fallback merely because a
search was too narrow; first confirm that the configured vault is unavailable.

An existing vault-only note cannot be reconstructed from a pointer. If its body
is required and no cached fallback exists, report the vault dependency. Other
work may continue when that material is not needed.

## Conflict-safe reconciliation

Search by stable ID across the expected vault game folder, the repository
pointer, and the fallback folder. Reject duplicate IDs within one storage root.
Compare a computed body hash for each full copy with its recorded common base.

| Vault body | Fallback body | Action |
| --- | --- | --- |
| equals base | equals base | Reuse the vault note; no write |
| changed | equals base | Keep the vault edit, classify its workflow impact, then update the verified base |
| equals base | changed | Promote fallback into the vault, verify it, then update the verified base |
| changed | changed | Preserve both and require an explicit merge resolution |
| missing | available | Continue fallback-only; promote when the vault returns |
| available | missing | Continue vault-primary; do not create a duplicate unless an outage requires new work |

“Missing” in the fallback-only row means the vault is unavailable, not merely
that the expected note was deleted. If the vault is accessible while only a
fallback exists, verification reports promotion required and does not treat the
fallback as current until it is promoted and verified.

When both copies changed, do not choose by timestamp. Present the differing
headings and a concise semantic difference. Direct Obsidian edits are
authoritative high-level input, but they are not permission to discard
concurrent fallback work. Never silently overwrite or delete either copy.

After a successful promotion, keep the fallback until both content and hashes
have been verified. Mark it reconciled; delete it only on explicit request.

## Workflow impact

A direct note edit can change the implementation contract. Before downstream
work resumes, report changed facts to the Games Factory router for one
classification:

- defect/presentation;
- balance/content;
- minor mechanic;
- core mechanic; or
- release-contract change.

The router owns evidence invalidation and next-state selection. This storage
contract never interprets edited prose as a `HUMAN_DECISION`, owner play
evidence, release authorization, or completion receipt.

## Safety and verification

Run `./tool/gf knowledge verify <game> --json` before consuming high-level
game knowledge. The command is a read-only barrier: it resolves every Markdown
file under the game's repository design directory as a pointer by stable
`gf_note_id`, verifies the vault note or active fallback and its body hash, and
fails closed on changed bodies, conflicts, missing copies, duplicates, unsafe
paths, or frontmatter drift. A `VALID_CURRENT` result is the only result that
permits downstream work to treat the note body as current. `CHANGED` requires
workflow-impact classification; `CONFLICT` requires reconciliation; `INVALID`
requires repairing the storage contract. The command never performs those
actions itself.

- Never store credentials, tokens, MFA data, tester identity/PII, or private
  diagnostics in vault or fallback notes.
- Keep observation, interpretation, and requested outcome distinguishable in
  feedback notes.
- Label claims as agent simulation/review, owner play, or
  target-player/telemetry evidence.
- Validate frontmatter, re-read the changed path, resolve relative links, and
  search for duplicate `gf_note_id` values.
- Let the environment's existing Obsidian sync adapter observe filesystem
  changes. Do not start another sync process or claim remote synchronization
  without evidence.
