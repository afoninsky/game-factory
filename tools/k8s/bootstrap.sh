#!/usr/bin/env bash
set -euo pipefail

umask 0027

runner_uid="10001"
runner_gid="10001"
flutter_version="3.47.2"
flutter_commit="d3b14c876900e553bc736ca19295fc09e3853e8e"
flutter_sha256="447878859d01ca9bfdb99a85f245af07ed8a15fedcd9d189c4749e8e92d1f185"
flutter_url="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${flutter_version}-stable.tar.xz"
bundletool_version="1.18.3"
bundletool_sha256="a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29"

state_root="${GF_STATE_ROOT:-/state}"
toolchain_root="${GF_TOOLCHAIN_ROOT:-$state_root/toolchain}"
cache_root="${GF_CACHE_ROOT:-$state_root/cache}"
workspace_root="${GF_WORKSPACE_ROOT:-/workspace}"
runtime_root="$toolchain_root/runtime"
flutter_root="$toolchain_root/flutter/$flutter_version"
android_root="$toolchain_root/android-sdk"
bundletool_jar="$toolchain_root/bundletool/$bundletool_version/bundletool.jar"
debug_keystore="$cache_root/home/.android/debug.keystore"
runtime_contract="ubuntu-24.04-v2"

export ANDROID_HOME="$android_root"
export ANDROID_SDK_ROOT="$android_root"
export FLUTTER_ROOT="$flutter_root"
export GRADLE_USER_HOME="$cache_root/gradle"
export HOME="$cache_root/home"
export PUB_CACHE="$cache_root/pub"
export XDG_CACHE_HOME="$cache_root/xdg"
export PATH="$toolchain_root/bin:$flutter_root/bin:$flutter_root/bin/cache/dart-sdk/bin:$runtime_root/usr/bin:$runtime_root/usr/lib/llvm-18/bin:$android_root/cmdline-tools/latest/bin:$android_root/platform-tools:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export LD_LIBRARY_PATH="$runtime_root/usr/lib/x86_64-linux-gnu:$runtime_root/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="$runtime_root/usr/lib/x86_64-linux-gnu/pkgconfig:$runtime_root/usr/share/pkgconfig:/usr/lib/x86_64-linux-gnu/pkgconfig:/usr/share/pkgconfig"
export PKG_CONFIG_SYSROOT_DIR="$runtime_root"

fail() {
  echo "runner bootstrap error: $*" >&2
  exit 1
}

prepare_state() {
  [[ "$(id -u)" == "0" ]] || fail "prepare must run as root"
  install -d -o "$runner_uid" -g "$runner_gid" -m 0750 \
    "$state_root" \
    "$state_root/cache" \
    "$state_root/toolchain"
}

install_runtime() {
  local marker="$runtime_root/.contract" apt_root stage deb
  if [[ -f "$marker" ]] && [[ "$(<"$marker")" == "$runtime_contract" ]]; then
    return
  fi

  apt_root="$cache_root/bootstrap/apt"
  rm -rf "$apt_root"
  mkdir -p \
    "$apt_root/lists/partial" \
    "$apt_root/archives/partial" \
    "$apt_root/cache"

  local -a apt_options=(
    -o "Dir::State::lists=$apt_root/lists"
    -o "Dir::Cache=$apt_root/cache"
    -o "Dir::Cache::archives=$apt_root/archives"
    -o "Debug::NoLocking=1"
    -o "APT::Sandbox::User="
  )
  apt-get "${apt_options[@]}" update
  apt-get "${apt_options[@]}" --download-only --yes install \
    binutils \
    clang \
    cmake \
    libgtk-3-dev \
    liblzma-dev \
    ninja-build \
    pkg-config \
    rsync \
    tini \
    xvfb
  # The base image already has GTK's runtime packages, so APT otherwise omits
  # them and leaves the extracted development symlinks dangling.
  apt-get "${apt_options[@]}" --download-only --reinstall --yes install \
    libatk1.0-0t64 \
    libcairo-gobject2 \
    libcairo2 \
    libgdk-pixbuf-2.0-0 \
    libglib2.0-0t64 \
    libgtk-3-0t64 \
    libharfbuzz0b \
    libpango-1.0-0 \
    libpangocairo-1.0-0

  stage="$(mktemp -d "$toolchain_root/.runtime.XXXXXX")"
  trap 'rm -rf "${stage:-}"' EXIT
  while IFS= read -r -d '' deb; do
    dpkg-deb --extract "$deb" "$stage"
  done < <(find "$apt_root/archives" -maxdepth 1 -type f -name '*.deb' -print0)
  printf '%s\n' "$runtime_contract" > "$stage/.contract"

  rm -rf "$runtime_root"
  mv -f -- "$stage" "$runtime_root"
  trap - EXIT
  rm -rf "$apt_root"
}

install_flutter() {
  local download extract_dir

  if [[ ! -x "$flutter_root/bin/flutter" ]] ||
    [[ "$(git -C "$flutter_root" rev-parse HEAD 2>/dev/null || true)" != "$flutter_commit" ]]; then
    download="$(mktemp "$cache_root/flutter-${flutter_version}.XXXXXX.tar.xz")"
    extract_dir="$(mktemp -d "$toolchain_root/.flutter-${flutter_version}.XXXXXX")"
    trap 'rm -f "${download:-}"; rm -rf "${extract_dir:-}"' EXIT
    curl --fail --location --retry 5 --retry-all-errors \
      --output "$download" "$flutter_url"
    printf '%s  %s\n' "$flutter_sha256" "$download" |
      sha256sum --check --status
    tar -xJf "$download" -C "$extract_dir"

    rm -rf "$flutter_root"
    mkdir -p "$(dirname "$flutter_root")"
    mv -f -- "$extract_dir/flutter" "$flutter_root"
    rm -f "$download"
    rmdir "$extract_dir"
    trap - EXIT
  fi

  [[ -d "$flutter_root/bin/cache" ]] || fail "Flutter cache is missing"
  [[ "$(git -C "$flutter_root" rev-parse HEAD)" == "$flutter_commit" ]] ||
    fail "unexpected Flutter commit"
}

install_android() {
  local debug_keystore_source
  if [[ ! -x "$android_root/cmdline-tools/latest/bin/sdkmanager" ]]; then
    mkdir -p "$android_root/cmdline-tools"
    cp -a /opt/android-sdk-linux/cmdline-tools/latest \
      "$android_root/cmdline-tools/latest"
  fi
  mkdir -p "$HOME/.android"
  debug_keystore_source="${GF_DEBUG_KEYSTORE_SOURCE:?GF_DEBUG_KEYSTORE_SOURCE is required}"
  [[ -f "$debug_keystore_source" ]] || fail "pinned Android debug keystore is missing"
  [[ "$(stat -Lc %s -- "$debug_keystore_source")" =~ ^[1-9][0-9]{0,6}$ ]] ||
    fail "pinned Android debug keystore has an invalid size"
  install -m 0600 -- "$debug_keystore_source" "$debug_keystore"
  touch "$HOME/.android/repositories.cfg"

  yes | sdkmanager --sdk_root="$android_root" --licenses >/dev/null 2>&1 || true
  sdkmanager --sdk_root="$android_root" \
    "platform-tools" \
    "platforms;android-36" \
    "build-tools;36.0.0" \
    "build-tools;36.1.0" \
    "ndk;28.2.13676358" \
    "cmake;3.22.1"
}

install_bundletool() {
  local download launcher
  mkdir -p "$toolchain_root/bin" "$(dirname "$bundletool_jar")"
  if [[ ! -f "$bundletool_jar" ]] ||
    ! printf '%s  %s\n' "$bundletool_sha256" "$bundletool_jar" |
      sha256sum --check --status; then
    download="$(mktemp "$cache_root/bundletool-${bundletool_version}.XXXXXX.jar")"
    curl --fail --location --retry 5 --retry-all-errors \
      --output "$download" \
      "https://github.com/google/bundletool/releases/download/${bundletool_version}/bundletool-all-${bundletool_version}.jar"
    printf '%s  %s\n' "$bundletool_sha256" "$download" |
      sha256sum --check --status
    mv -f -- "$download" "$bundletool_jar"
  fi
  launcher="$(mktemp "$toolchain_root/bin/.bundletool.XXXXXX")"
  cat > "$launcher" <<EOF
#!/usr/bin/env bash
set -euo pipefail
toolchain_root="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")/.." && pwd -P)"
exec java -jar "\$toolchain_root/bundletool/$bundletool_version/bundletool.jar" "\$@"
EOF
  chmod 0555 "$launcher"
  mv -f "$launcher" "$toolchain_root/bin/bundletool"
}

install_launchers() {
  local flutter_launcher dart_launcher
  mkdir -p "$toolchain_root/bin"
  flutter_launcher="$(mktemp "$toolchain_root/bin/.flutter.XXXXXX")"
  dart_launcher="$(mktemp "$toolchain_root/bin/.dart.XXXXXX")"
cat > "$flutter_launcher" <<EOF
#!/usr/bin/env bash
set -euo pipefail
launcher_path="\$(readlink -f "\${BASH_SOURCE[0]}")"
toolchain_root="\$(cd "\$(dirname "\$launcher_path")/.." && pwd -P)"
canonical_flutter_root="\$toolchain_root/flutter/$flutter_version"
flutter_root="\$canonical_flutter_root"
if [[ -n "\${GF_FLUTTER_SDK_VIEW:-}" ]]; then
  flutter_root="\$(cd "\$GF_FLUTTER_SDK_VIEW" && pwd -P)"
  case "\$flutter_root" in
    /workspace/*) ;;
    *) echo "error: Flutter SDK view must be inside /workspace" >&2; exit 1 ;;
  esac
  marker="\$(<"\$flutter_root/.gf-writable-sdk-view")"
  [[ "\$marker" == "\$canonical_flutter_root" ]] || {
    echo "error: Flutter SDK view does not match the pinned toolchain" >&2
    exit 1
  }
fi
export FLUTTER_ROOT="\$flutter_root"
exec "\$canonical_flutter_root/bin/cache/dart-sdk/bin/dart" \
  --packages="\$canonical_flutter_root/packages/flutter_tools/.dart_tool/package_config.json" \
  "\$canonical_flutter_root/bin/cache/flutter_tools.snapshot" "\$@"
EOF
  cat > "$dart_launcher" <<EOF
#!/usr/bin/env bash
set -euo pipefail
launcher_path="\$(readlink -f "\${BASH_SOURCE[0]}")"
toolchain_root="\$(cd "\$(dirname "\$launcher_path")/.." && pwd -P)"
exec "\$toolchain_root/flutter/$flutter_version/bin/cache/dart-sdk/bin/dart" "\$@"
EOF
  chmod 0555 "$flutter_launcher" "$dart_launcher"
  mv -f "$flutter_launcher" "$toolchain_root/bin/flutter"
  mv -f "$dart_launcher" "$toolchain_root/bin/dart"
}

install_linux_ios_cache_sentinels() {
  local relative
  # Flutter 3.47.2 registers macOS USB tools as universal artifacts on Linux.
  # Its updater correctly skips the macOS download, but its freshness check
  # still requires these filenames and otherwise attempts read-only stamp
  # writes on every command. They are never executed by the Linux workflow.
  for relative in \
    libimobiledevice/idevicescreenshot \
    libimobiledevice/idevicesyslog \
    libusbmuxd/iproxy; do
    [[ -e "$flutter_root/bin/cache/artifacts/$relative" ]] ||
      install -D -m 0444 /dev/null \
        "$flutter_root/bin/cache/artifacts/$relative"
  done
}

source_revision() {
  sed -n 's/^Pkg\.Revision[[:space:]]*=[[:space:]]*//p' \
    "$1/source.properties" | head -1
}

usage_percent() {
  df -P "$1" | awk 'NR == 2 { value=$5; sub(/%$/, "", value); print value }'
}

verify_contract() {
  local command_name cache_usage workspace_kib workspace_limit_kib
  [[ "$(id -u)" == "$runner_uid" ]] || fail "runner must use UID $runner_uid"
  [[ -f "$runtime_root/.contract" ]] || fail "runtime contract is missing"
  [[ "$(<"$runtime_root/.contract")" == "$runtime_contract" ]] ||
    fail "runtime contract does not match"

  [[ "$(git -C "$flutter_root" rev-parse HEAD 2>/dev/null)" == "$flutter_commit" ]] ||
    fail "Flutter commit does not match $flutter_commit"
  git -C "$flutter_root" diff --quiet --ignore-submodules -- ||
    fail "Flutter SDK tracked files were modified"
  [[ "$(flutter --version | sed -n '1s/^Flutter \([^ ]*\).*/\1/p')" == "$flutter_version" ]] ||
    fail "Flutter version does not match $flutter_version"
  printf '%s  %s\n' "$bundletool_sha256" "$bundletool_jar" |
    sha256sum --check --status || fail "bundletool checksum does not match"
  [[ "$(bundletool version)" == "$bundletool_version" ]] ||
    fail "bundletool version does not match $bundletool_version"
  [[ "$(command -v flutter)" == "$toolchain_root/bin/flutter" ]] ||
    fail "immutable Flutter launcher is not active"
  [[ "$(command -v dart)" == "$toolchain_root/bin/dart" ]] ||
    fail "immutable Dart launcher is not active"

  [[ -f "$android_root/platforms/android-36/android.jar" ]] ||
    fail "Android API 36 is missing"
  [[ "$(source_revision "$android_root/build-tools/36.0.0")" == "36.0.0" ]] ||
    fail "Android Build Tools 36.0.0 are missing"
  [[ "$(source_revision "$android_root/build-tools/36.1.0")" == "36.1.0" ]] ||
    fail "Android Build Tools 36.1.0 are missing"
  [[ "$(source_revision "$android_root/ndk/28.2.13676358")" == "28.2.13676358" ]] ||
    fail "Android NDK 28.2.13676358 is missing"
  [[ "$(source_revision "$android_root/cmake/3.22.1")" == "3.22.1" ]] ||
    fail "Android CMake 3.22.1 is missing"
  [[ -f "$debug_keystore" && "$(stat -c %a -- "$debug_keystore")" == "600" ]] ||
    fail "pinned Android debug keystore is missing or has unsafe permissions"

  for command_name in clang cmake ninja pkg-config readelf rsync tini xvfb-run; do
    command -v "$command_name" >/dev/null 2>&1 ||
      fail "$command_name is missing from the runner"
  done

  cache_usage="$(usage_percent "$cache_root")"
  ((cache_usage < 90)) || fail "runner state volume is ${cache_usage}% full"
  if [[ -d "$workspace_root" ]]; then
    workspace_kib="$(du -skx "$workspace_root" | awk '{print $1}')"
    workspace_limit_kib="${GF_WORKSPACE_LIMIT_KIB:-18874368}"
    ((workspace_kib < workspace_limit_kib)) ||
      fail "workspace usage exceeds ${workspace_limit_kib} KiB"
  fi
  if [[ "${GF_REQUIRE_READ_ONLY_TOOLCHAIN:-false}" == "true" ]]; then
    [[ ! -w "$toolchain_root" ]] || fail "toolchain root must be read-only"
  fi
}

bootstrap() {
  [[ "$(id -u)" == "$runner_uid" ]] || fail "bootstrap must run as UID $runner_uid"
  mkdir -p \
    "$cache_root/bootstrap" \
    "$cache_root/gradle" \
    "$cache_root/home" \
    "$cache_root/locks" \
    "$cache_root/pub" \
    "$cache_root/xdg" \
    "$toolchain_root"

  install_runtime
  install_flutter
  install_android
  install_bundletool

  "$flutter_root/bin/flutter" config \
    --no-analytics --enable-linux-desktop --enable-web
  "$flutter_root/bin/flutter" precache --android --web --linux
  install_linux_ios_cache_sentinels
  install_launchers
  verify_contract
  echo "Games Factory runner toolchain ready at Flutter $flutter_version ($flutter_commit)"
}

case "${1:-}" in
  prepare) prepare_state ;;
  bootstrap) bootstrap ;;
  verify) verify_contract ;;
  serve)
    verify_contract
    touch /tmp/games-factory-runner-ready
    exec sleep infinity
    ;;
  *) fail "usage: bootstrap.sh <prepare|bootstrap|verify|serve>" ;;
esac
