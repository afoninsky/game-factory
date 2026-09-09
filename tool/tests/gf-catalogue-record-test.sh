#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-catalogue-record.XXXXXXXX)"
trap 'rm -rf -- "$fixture"' EXIT
repo="$fixture/repo"
worktree="$fixture/game-worktree"

mkdir -p "$repo/tool" "$repo/games/test-game"
cp "$source_root/tool/gf-catalogue-record" "$repo/tool/gf-catalogue-record"
printf 'id: test-game\nstatus: prototype\nplay_app_name: Test Game\n' > "$repo/games/test-game/game.yaml"
printf 'name: test_game\nversion: 1.2.3+7\n' > "$repo/games/test-game/pubspec.yaml"
git -C "$repo" init -q
git -C "$repo" config user.name "Catalogue Test"
git -C "$repo" config user.email catalogue@example.test
git -C "$repo" add .
git -C "$repo" commit -qm "fixture"
git -C "$repo" worktree add -q -b feature/catalogue "$worktree"

"$worktree/tool/gf-catalogue-record" bind test-game
common="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)"
key="$(printf '%s' "$worktree" | sha256sum | awk '{print $1}')"
record="$common/games-factory/catalogue-worktrees/$key.json"
jq -e --arg path "$worktree" '
  .schemaVersion == 1 and .registeredPath == $path and .game == "test-game" and
  .name == "Test Game" and .branch == "feature/catalogue" and .releases == []
' "$record" >/dev/null

web_source="$fixture/web-source"
web_artifacts="$worktree/.gf/artifacts/test-game/$(printf d%.0s {1..64})/web"
mkdir -p "$web_source/web" "$web_artifacts"
printf '{"version":"1.2.3","build_number":"7"}\n' > "$web_source/web/version.json"
tar -C "$web_source" -czf "$web_artifacts/web-release.tar.gz" web
"$worktree/tool/gf-catalogue-record" artifact test-game web "$web_artifacts/web-release.tar.gz"

apk_artifacts="$worktree/.gf/artifacts/test-game/$(printf d%.0s {1..64})/android"
mkdir -p "$apk_artifacts"
printf apk > "$apk_artifacts/app-debug.apk"
printf '{"versionName":"1.2.3","versionCode":7,"qualifiedAt":"2026-09-09T12:00:00Z"}\n' > "$apk_artifacts/app-debug.apk.receipt.json"
"$worktree/tool/gf-catalogue-record" artifact test-game android "$apk_artifacts/app-debug.apk"

jq -e '
  (.releases | length) == 1 and .releases[0].version == "1.2.3" and
  .releases[0].versionCode == 7 and .releases[0].platforms == ["apk","web"]
' "$record" >/dev/null

echo "gf catalogue record tests passed"
