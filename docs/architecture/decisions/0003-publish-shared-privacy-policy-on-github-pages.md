# ADR 0003: Publish the shared privacy policy on an isolated GitHub Pages branch

- Status: Accepted
- Date: 2026-09-02

## Context

Google Play requires a public privacy-policy URL for games that include children
in their target audience, including games that collect no personal data. The
publisher needs one stable URL that can be used by every game without exposing
the private Games Factory repository or coupling the policy to one release.

The repository's `main` branch also carries internal implementation and release
evidence. Publishing the whole `docs/` tree from `main` would expose unrelated
material and would make the public surface depend on the private repository
layout.

## Decision

Use this publisher-wide canonical URL:

`https://afoninsky.github.io/game-factory/privacy/`

The editable static source lives under `site/`. GitHub Pages publishes only the
root of an isolated `gh-pages` branch produced from that subtree. The public
branch contains no game source, release evidence, credentials, or internal
documentation.

`config/release-automation.json` owns the canonical URL. Release and Play
listing validation reject a game store manifest that omits it or uses a
different URL. Each covered game must have an explicit section in the policy
before its store manifest points at the shared page.

## Consequences

- The Play URL remains stable while the policy can add game-specific sections.
- Updating the public page requires committing `site/`, publishing its subtree
  to `gh-pages`, and checking the live HTTPS response.
- The GitHub Pages host may process request metadata under GitHub's own privacy
  statement; the policy discloses that separately from in-game data practices.
- A shared store URL does not by itself satisfy any platform requirement for an
  in-app privacy-policy link. Each game must expose the URL in its shipped UI
  when its audience or platform policy requires one.
