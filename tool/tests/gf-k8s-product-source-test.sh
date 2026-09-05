#!/usr/bin/env bash
set -euo pipefail

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixture="$(mktemp -d /tmp/gf-product-source-test.XXXXXXXX)"
trap 'find "$fixture" -depth -delete' EXIT
mkdir -p "$fixture/tool" "$fixture/games/alpha/lib" "$fixture/games/alpha/web" \
  "$fixture/games/alpha/android" \
  "$fixture/games/beta/lib" "$fixture/framework/core/lib" "$fixture/tools/k8s"
cp "$source_root/tool/gf-k8s" "$fixture/tool/gf-k8s"
chmod +x "$fixture/tool/gf-k8s"
printf '3.35.0\n' >"$fixture/.flutter-version"
printf 'name: workspace\n' >"$fixture/pubspec.yaml"
printf 'packages: {}\n' >"$fixture/pubspec.lock"
printf 'name: alpha\nversion: 0.1.0+1\nresolution: workspace\n' \
  >"$fixture/games/alpha/pubspec.yaml"
printf 'publishing_eligible: false\n' >"$fixture/games/alpha/game.yaml"
printf 'metadata\n' >"$fixture/games/alpha/.metadata"
printf 'void main() {}\n' >"$fixture/games/alpha/lib/main.dart"
printf '<!doctype html>\n' >"$fixture/games/alpha/web/index.html"
printf 'android wrapper\n' >"$fixture/games/alpha/android/wrapper.txt"
printf 'name: beta\n' >"$fixture/games/beta/pubspec.yaml"
printf 'void beta() {}\n' >"$fixture/games/beta/lib/main.dart"
printf 'void sharedRule() {}\n' >"$fixture/framework/core/lib/core.dart"
printf 'initial readme\n' >"$fixture/README.md"
printf 'runner image\n' >"$fixture/tools/k8s/runner.yaml"
printf 'pool\n' >"$fixture/tools/k8s/runner-pool.yaml"
printf 'resources\n' >"$fixture/tools/k8s/kustomization.yaml"
printf '#!/bin/sh\n' >"$fixture/tools/k8s/bootstrap.sh"
printf '#!/bin/sh\n' >"$fixture/tool/gf"
printf '#!/bin/sh\n' >"$fixture/tool/gf-game"

git -C "$fixture" init -q
git -C "$fixture" add .
printf 'void extra() {}\n' >"$fixture/games/alpha/lib/z.dart"
untracked_source="$("$fixture"/tool/gf-k8s product-source-sha alpha web)"
git -C "$fixture" add games/alpha/lib/z.dart
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" == "$untracked_source" ]]
web_base="$("$fixture"/tool/gf-k8s product-source-sha alpha web)"
product_base="$("$fixture"/tool/gf-k8s product-source-sha alpha product)"

printf 'documentation only\n' >>"$fixture/README.md"
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" == "$web_base" ]]
printf 'void beta() { print("changed"); }\n' >"$fixture/games/beta/lib/main.dart"
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" == "$web_base" ]]
printf 'android-only packaging change\n' >"$fixture/games/alpha/android/wrapper.txt"
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" == "$web_base" ]]
android_product="$("$fixture"/tool/gf-k8s product-source-sha alpha product)"
[[ "$android_product" != "$product_base" ]]
printf 'publishing_eligible: true\n' >"$fixture/games/alpha/game.yaml"
printf 'changed metadata\n' >"$fixture/games/alpha/.metadata"
sed -i 's/^version:.*/version: 0.1.1+2/' "$fixture/games/alpha/pubspec.yaml"
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" == "$web_base" ]]
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha product)" == "$android_product" ]]

printf 'dependency_overrides:\n  flame: 1.0.0\n' \
  >>"$fixture/games/alpha/pubspec.yaml"
game_dependencies_changed="$("$fixture"/tool/gf-k8s product-source-sha alpha web)"
[[ "$game_dependencies_changed" != "$web_base" ]]
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha product)" != "$android_product" ]]

printf 'void sharedRule() { print("changed"); }\n' >"$fixture/framework/core/lib/core.dart"
framework_changed="$("$fixture"/tool/gf-k8s product-source-sha alpha web)"
[[ "$framework_changed" != "$game_dependencies_changed" ]]

printf 'packages: {flame: 1.0.0}\n' >"$fixture/pubspec.lock"
lock_changed="$("$fixture"/tool/gf-k8s product-source-sha alpha web)"
[[ "$lock_changed" != "$framework_changed" ]]
printf 'void main() { print("changed"); }\n' >"$fixture/games/alpha/lib/main.dart"
[[ "$("$fixture"/tool/gf-k8s product-source-sha alpha web)" != "$lock_changed" ]]

echo 'gf product-source fingerprint tests passed'
