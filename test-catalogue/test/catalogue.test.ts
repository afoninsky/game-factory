import { afterEach, describe, expect, test } from "bun:test";
import { mkdir, mkdtemp, rm, symlink, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { tmpdir } from "node:os";
import { loadCatalogue } from "../src/catalogue.ts";
import { sha256File, treeSha256 } from "../src/integrity.ts";
import { existingRegularFileInside, resolveInside } from "../src/paths.ts";

const temporaryRoots: string[] = [];

afterEach(async () => {
  await Promise.all(temporaryRoots.splice(0).map((path) => rm(path, { recursive: true, force: true })));
});

async function fixture(): Promise<{ repo: string; catalogue: string; apk: string; manifest: string }> {
  const root = await mkdtemp(join(tmpdir(), "gf-catalogue-test-"));
  temporaryRoots.push(root);
  const repo = join(root, "repo");
  const catalogue = join(repo, ".gf", "catalogue", "v1");
  const game = join(repo, "games", "test-game");
  const web = join(catalogue, "blobs", "web", "a".repeat(64), "web");
  const apk = join(catalogue, "blobs", "apk", `${"b".repeat(64)}.apk`);
  const manifest = join(catalogue, "games", "test-game", "1.2.3", "manifest.json");
  await mkdir(join(game, "docs", "releases", "1.2.3"), { recursive: true });
  await mkdir(join(game, "publishing", "play"), { recursive: true });
  await mkdir(web, { recursive: true });
  await mkdir(join(catalogue, "blobs", "apk"), { recursive: true });
  await mkdir(join(catalogue, "games", "test-game", "1.2.3"), { recursive: true });
  await writeFile(join(game, "game.yaml"), "id: test-game\nstatus: testing\nplay_app_name: Test Game\n");
  await writeFile(join(game, "publishing", "play", "store.json"), JSON.stringify({ assets: { icon: "icon.png" } }));
  await writeFile(join(game, "icon.png"), "png");
  await writeFile(join(game, "docs", "releases", "1.2.3", "release-state.json"), JSON.stringify({ game: "test-game", versionName: "1.2.3", versionCode: 7, state: "TESTING" }));
  await Promise.all([
    writeFile(join(web, "index.html"), '<base href="/">'),
    writeFile(join(web, "flutter_bootstrap.js"), "bootstrap"),
    writeFile(join(web, "main.dart.js"), "main"),
    writeFile(join(web, "version.json"), JSON.stringify({ app_name: "test_game", version: "1.2.3", build_number: "7" })),
    writeFile(apk, "apk"),
  ]);
  const webTree = await treeSha256(web);
  const apkSha = new Bun.CryptoHasher("sha256").update("apk").digest("hex");
  await writeFile(manifest, JSON.stringify({
    schemaVersion: 1,
    game: "test-game",
    version: "1.2.3",
    android: { versionCode: 7, packageName: "example.test" },
    gitCommit: "c".repeat(40),
    publishedAt: "2026-01-01T00:00:00Z",
    web: { archiveSha256: "a".repeat(64), treeSha256: webTree, contentPath: `blobs/web/${"a".repeat(64)}/web` },
    apk: { sha256: apkSha, size: 3, path: `blobs/apk/${"b".repeat(64)}.apk`, filename: "test-game-1.2.3.apk" },
  }));
  return { repo, catalogue, apk, manifest };
}

async function addFilesystemWeb(repo: string): Promise<void> {
  const sourceSha = "d".repeat(64);
  const source = join(repo, ".web-source");
  const web = join(source, "web");
  const artifactDirectory = join(repo, ".gf", "artifacts", "test-game", sourceSha, "web");
  const archive = join(artifactDirectory, "web-release.tar.gz");
  await mkdir(web, { recursive: true });
  await mkdir(artifactDirectory, { recursive: true });
  await Promise.all([
    writeFile(join(web, "index.html"), '<base href="/">'),
    writeFile(join(web, "flutter_bootstrap.js"), "bootstrap"),
    writeFile(join(web, "main.dart.js"), "main"),
    writeFile(join(web, "version.json"), JSON.stringify({ app_name: "test_game", version: "1.2.3", build_number: "7" })),
  ]);
  const result = Bun.spawnSync(["tar", "-czf", archive, "-C", source, "web"], { stdout: "pipe", stderr: "pipe" });
  if (result.exitCode !== 0) throw new Error(result.stderr.toString());
  const sha = await sha256File(archive);
  await writeFile(`${archive}.sha256`, `${sha}  .gf/artifacts/test-game/${sourceSha}/web/web-release.tar.gz\n`);
}

describe("catalogue integrity", () => {
  test("exposes a complete and verified version", async () => {
    const value = await fixture();
    const catalogue = await loadCatalogue(value.repo, value.catalogue, join(value.repo, ".runtime"));
    expect(catalogue.games).toHaveLength(1);
    expect(catalogue.games[0]?.versions[0]?.availability).toBe("available");
    expect(catalogue.games[0]?.versions[0]?.generatedAt).toBeString();
    expect(catalogue.games[0]?.icon).toMatchObject({ root: "repository", path: "games/test-game/icon.png" });
  });

  test("quarantines a changed APK", async () => {
    const value = await fixture();
    await writeFile(value.apk, "corrupt");
    const catalogue = await loadCatalogue(value.repo, value.catalogue, join(value.repo, ".runtime"));
    expect(catalogue.games[0]?.versions[0]).toMatchObject({
      availability: "quarantined",
      problem: "APK checksum mismatch",
    });
  });

  test("keeps an unpublished release visible", async () => {
    const value = await fixture();
    await rm(value.manifest);
    const catalogue = await loadCatalogue(value.repo, value.catalogue, join(value.repo, ".runtime"));
    expect(catalogue.games[0]?.versions[0]?.availability).toBe("unpublished");
  });

  test("makes a version playable from a verified filesystem web archive alone", async () => {
    const value = await fixture();
    await rm(value.manifest);
    await addFilesystemWeb(value.repo);
    const catalogue = await loadCatalogue(value.repo, value.catalogue, join(value.repo, ".runtime"));
    expect(catalogue.games[0]?.versions[0]).toMatchObject({
      version: "1.2.3",
      versionCode: 7,
      availability: "available",
      generatedAt: expect.any(String),
      filesystemWeb: { sourceSha256: "d".repeat(64) },
    });
  });
});

test("catalogue paths cannot escape their root", () => {
  expect(() => resolveInside("/catalogue", "../secret")).toThrow();
  expect(resolveInside("/catalogue", "games/test")).toBe("/catalogue/games/test");
});

test("catalogue symlinks cannot escape their root", async () => {
  const root = await mkdtemp(join(tmpdir(), "gf-catalogue-path-test-"));
  temporaryRoots.push(root);
  const outside = join(root, "..", `${root.split("/").pop()}-outside`);
  temporaryRoots.push(outside);
  await mkdir(outside);
  await writeFile(join(outside, "secret"), "secret");
  await symlink(outside, join(root, "linked"));
  await expect(existingRegularFileInside(root, "linked/secret")).rejects.toThrow();
});
