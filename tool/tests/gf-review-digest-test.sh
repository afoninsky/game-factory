#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
python3 -B - "$repo_root/tool/gf-review-digest.py" <<'PY'
import importlib.util
import pathlib
import subprocess
import sys
import tempfile

spec = importlib.util.spec_from_file_location("review_digest", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

with tempfile.TemporaryDirectory(prefix="gf-review-digest-test.") as temporary:
    root = pathlib.Path(temporary)

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args], stderr=subprocess.PIPE)

    def write(path, content):
        file = root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_bytes(content)

    git("init", "-q")
    git("config", "user.name", "Digest Fixture")
    git("config", "user.email", "fixture@example.invalid")
    files = {
        "games/test-game/lib/main.dart": b"game\x00bytes\xff\n",
        "games/test-game/lib/a space.dart": b"space",
        "games/test-game/lib/é.dart": b"unicode",
        "games/test-game/lib/a\\b.dart": b"backslash",
        "games/test-game/lib/a\nb.dart": b"newline",
        "games/test-game/lib/a\rb.dart": b"carriage return",
        "games/test-game/pubspec.yaml": b"name: test_game\nversion: 1.2.3+4",
        "games/test-game/docs/brief.md": b"reviewed decision",
        "games/test-game/docs/releases/1.2.3/release-state.json": b"excluded receipt",
        "framework/rules.dart": b"shared",
        "pubspec.yaml": b"root manifest\n",
        "games/another-game/lib/main.dart": b"another game",
        ".gitignore": b"*.ignored\n",
    }
    for path, data in files.items():
        write(path, data)
    git("add", ".")
    git("commit", "-qm", "fixture")
    commit = git("rev-parse", "HEAD").decode().strip()

    # Independent legacy shell oracle fixes compatibility with retained receipts.
    oracle = r'''
set -euo pipefail
cd "$1"
if [[ "$2" == current ]]; then
  git ls-files --cached --others --exclude-standard -z -- games/test-game framework pubspec.yaml pubspec.lock
else
  git ls-tree -r -z --name-only "$2" -- games/test-game framework pubspec.yaml pubspec.lock
fi | LC_ALL=C sort -z | while IFS= read -r -d '' path; do
  [[ "$path" != games/test-game/docs/releases/* ]] || continue
  if [[ "$3" == true ]]; then
    case "$path" in games/test-game/docs/*|games/test-game/publishing/*|games/test-game/store-assets/*|games/test-game/README.md|games/test-game/game.yaml) continue;; esac
  fi
  if [[ "$3" == true && "$path" == games/test-game/pubspec.yaml ]]; then
    if [[ "$2" == current ]]; then cat -- "$path"; else git show "$2:$path"; fi |
      sed 's/^version:.*/version: 0.0.0+0/' | sha256sum | awk '{print $1}'
  elif [[ "$2" == current ]]; then sha256sum -- "$path" | awk '{print $1}'
  else git show "$2:$path" | sha256sum | awk '{print $1}'; fi | {
    read -r sha
    printf '%s  %s\n' "$sha" "$path"
  }
done | sha256sum | awk '{print $1}'
'''

    def compare():
        for revision in (None, commit):
            for normalized in (False, True):
                expected = subprocess.check_output([
                    "bash", "-c", oracle, "legacy-oracle", str(root),
                    revision or "current", str(normalized).lower(),
                ]).decode().strip()
                actual = module.digest(root, "test-game", revision, normalized)
                assert actual == expected, (revision, normalized, actual, expected)

    compare()
    original = module.digest(root, "test-game", commit)
    write("games/test-game/lib/main.dart", b"dirty source")
    write("games/test-game/lib/new.dart", b"untracked source")
    write("games/test-game/lib/cache.ignored", b"ignored")
    write("games/test-game/docs/releases/1.2.3/release-state.json", b"new receipt")
    compare()
    assert module.digest(root, "test-game", commit) == original
    assert module.digest(root, "test-game") != original
    source = root / "games/test-game/lib/main.dart"
    source.unlink()
    for symlink in (False, True):
        if symlink:
            source.symlink_to("new.dart")
        try:
            module.digest(root, "test-game")
        except ValueError:
            pass
        else:
            raise AssertionError("missing source or symlink was accepted")
print("PASS: batched review digests preserve legacy current/historical receipts and reject unsafe source")
PY
