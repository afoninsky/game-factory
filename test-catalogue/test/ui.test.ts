import { expect, test } from "bun:test";
import { renderGame } from "../src/ui.ts";
import type { Catalogue, CatalogueGame, CatalogueVersion } from "../src/model.ts";

test("collapsed changelog keeps the newest game commit visible", () => {
  const version: CatalogueVersion = { version: "1.2.3", versionCode: 7, lifecycle: "TESTING", availability: "unpublished" };
  const game: CatalogueGame = { slug: "test-game", name: "Test Game", status: "testing", versions: [version] };
  const catalogue: Catalogue = { games: [game] };
  const body = renderGame(catalogue, game, version, [{
    hash: "1234567890abcdef",
    subject: "fix(game): keep the route stable",
    author: "Tester",
    date: "2026-01-01T00:00:00Z",
  }]);
  expect(body).toContain('<details class="card changes-card">');
  expect(body).not.toContain('<details class="card changes-card" open>');
  expect(body).toContain("12345678</code> fix(game): keep the route stable");
});
