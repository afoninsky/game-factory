#!/usr/bin/env python3
"""Compute the existing release-review digest without a subprocess per file."""

import argparse
import hashlib
import os
import re
import subprocess
import sys
from pathlib import Path


def digest(root, game, commit=None, normalize_version=False):
    prefix = os.fsencode(f"games/{game}/")
    scope = [f"games/{game}", "framework", "pubspec.yaml", "pubspec.lock"]

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args])

    if commit:
        entries = []
        for record in git("ls-tree", "-r", "-z", commit, "--", *scope).split(b"\0"):
            if record:
                metadata, path = record.split(b"\t", 1)
                _, kind, oid = metadata.split()
                if kind != b"blob":
                    raise ValueError(f"review source is not a blob: {os.fsdecode(path)}")
                entries.append((path, oid))
    else:
        entries = [(path, None) for path in git(
            "ls-files", "--cached", "--others", "--exclude-standard", "-z", "--", *scope
        ).split(b"\0") if path]

    batch = None
    result = hashlib.sha256()
    try:
        if commit:
            batch = subprocess.Popen(
                ["git", "-C", str(root), "cat-file", "--batch"],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            )
        for path, oid in sorted(entries):
            if path.startswith(prefix + b"docs/releases/"):
                continue
            if normalize_version and (
                any(path.startswith(prefix + directory) for directory in (
                    b"docs/", b"publishing/", b"store-assets/"
                )) or path in (prefix + b"README.md", prefix + b"game.yaml")
            ):
                continue
            if batch:
                batch.stdin.write(oid + b"\n")
                batch.stdin.flush()
                header = batch.stdout.readline().split()
                if len(header) != 3 or header[1] != b"blob":
                    raise ValueError("invalid Git blob response")
                size = int(header[2])
                data = batch.stdout.read(size)
                if len(data) != size or batch.stdout.read(1) != b"\n":
                    raise ValueError("incomplete Git blob response")
            else:
                file = root / os.fsdecode(path)
                if file.is_symlink():
                    raise ValueError(f"independent review source contains a symlink: {file}")
                if not file.is_file():
                    raise ValueError(f"independent review source is not a regular file: {file}")
                data = file.read_bytes()
            normalized = normalize_version and path == prefix + b"pubspec.yaml"
            if normalized:
                # GNU sed preserves whether the final line has a newline.
                data = re.sub(rb"^version:[^\n]*", b"version: 0.0.0+0", data, flags=re.M)
            sha = hashlib.sha256(data).hexdigest().encode()
            # The old local sha256sum/awk pipeline retains GNU's escape marker.
            if not commit and not normalized and any(char in path for char in (b"\\", b"\n", b"\r")):
                sha = b"\\" + sha
            result.update(sha + b"  " + path + b"\n")
    finally:
        if batch:
            batch.stdin.close()
            batch.stdout.close()
            if batch.wait() != 0:
                raise ValueError("Git blob reader failed")
    return result.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("game")
    parser.add_argument("--commit")
    parser.add_argument("--normalize-version", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", args.game):
        parser.error("invalid game slug")
    try:
        print(digest(args.root, args.game, args.commit, args.normalize_version))
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
