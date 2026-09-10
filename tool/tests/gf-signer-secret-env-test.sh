#!/usr/bin/env bash
set -euo pipefail

# The canonical factory check may itself run inside the approved credential
# environment. This isolated fixture supplies its own synthetic values below;
# no inherited credential may reach setup commands or guarded assertions.
unset OP_SERVICE_ACCOUNT_TOKEN OP_CONNECT_TOKEN

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_root="$(mktemp -d /tmp/games-factory-release-tools-test.XXXXXXXX)"
fixture_root="$test_root/repo"
fake_bin="$test_root/bin"
sentinel="$test_root/.gf-release-tools-test-sentinel"
leak_log="$test_root/leaks.log"
child_log="$test_root/children.log"
op_log="$test_root/op.log"
direnv_log="$test_root/direnv.log"
game="secret-test"
fingerprint='AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA'

cleanup() {
  local status=$?
  if [[ "$test_root" == /tmp/games-factory-release-tools-test.* && -d "$test_root" ]]; then
    rm -rf -- "$test_root"
  fi
  return "$status"
}
trap cleanup EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_fails() {
  local expected="$1"
  shift
  local output status
  set +e
  output="$("$@" 2>&1)"
  status=$?
  set -e
  ((status != 0)) || fail "command unexpectedly succeeded: $*"
  grep -Fq "$expected" <<<"$output" ||
    fail "failure did not contain '$expected': $output"
}

mkdir -p "$fixture_root/games/$game/docs/releases/1.2.3" \
  "$fixture_root/tool" "$fake_bin"
install -m 0600 /dev/null "$sentinel"
printf '%s\n' 'games-factory-release-tools-test:v1' > "$sentinel"
: > "$leak_log"
: > "$child_log"
: > "$op_log"
: > "$direnv_log"
: > "$fixture_root/.envrc"

cat > "$fixture_root/games/$game/pubspec.yaml" <<'EOF'
name: secret_test
version: 1.2.3+1
EOF

cat > "$fixture_root/games/$game/game.yaml" <<EOF
id: $game
android_application_id: com.polarthread.secrettest
capability_profile: offline
release_signing_configured: true
android_upload_certificate_sha256: "$fingerprint"
android_upload_keystore_ref: "op://vault/item/upload-keystore"
android_upload_store_password_ref: "op://vault/item/store-password"
android_upload_key_password_ref: "op://vault/item/key-password"
android_upload_key_alias_ref: "op://vault/item/key-alias"
android_upload_certificate_ref: "op://vault/item/upload-certificate"
EOF

cat > "$fixture_root/games/$game/docs/releases/1.2.3/release-state.json" <<'EOF'
{"automationContract":null}
EOF

cat > "$fixture_root/tool/gf-release" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' gf-release >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' gf-release >> "$GF_TEST_CHILD_LOG"
[[ "$#" == 3 && "$1" == authorize && "$2" == secret-test &&
  "$3" == build_sign_and_qualify_candidate ]]
EOF

cat > "$fake_bin/guard" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
tool="${0##*/}"
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' "$tool" >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' "$tool" >> "$GF_TEST_CHILD_LOG"
exec "/usr/bin/$tool" "$@"
EOF

for guarded_command in basename dirname grep head id jq mktemp realpath rm \
  sed sha256sum stat tr wc; do
  ln -s guard "$fake_bin/$guarded_command"
done

cat > "$fake_bin/direnv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' direnv >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' "$*" >> "$GF_TEST_DIRENV_LOG"
[[ "$#" -ge 3 && "$1" == exec && "$2" == "$GF_TEST_FIXTURE_ROOT" ]]
shift 2
export OP_SERVICE_ACCOUNT_TOKEN="$GF_TEST_DIRENV_SERVICE_TOKEN"
export OP_CONNECT_TOKEN="$GF_TEST_DIRENV_CONNECT_TOKEN"
exec "$@"
EOF

cat > "$fake_bin/op" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
service_present=false
connect_present=false
[[ -z "${OP_SERVICE_ACCOUNT_TOKEN+x}" ]] || service_present=true
[[ -z "${OP_CONNECT_TOKEN+x}" ]] || connect_present=true
service_token="${OP_SERVICE_ACCOUNT_TOKEN:-}"
connect_token="${OP_CONNECT_TOKEN:-}"
unset OP_SERVICE_ACCOUNT_TOKEN OP_CONNECT_TOKEN
[[ -z "${gf_signer_op_service_account_token+x}" &&
  -z "${gf_signer_op_connect_token+x}" ]] || {
  echo 'signer private token variables were exported to op' >&2
  exit 91
}
[[ "$service_present" == true && "$service_token" == "$GF_TEST_EXPECTED_SERVICE_TOKEN" ]] || {
  echo 'op did not receive the exact service-account token' >&2
  exit 91
}
if [[ "$GF_TEST_EXPECTED_CONNECT_TOKEN" == __ABSENT__ ]]; then
  [[ "$connect_present" == false ]] || {
    echo 'op unexpectedly received a connect token' >&2
    exit 91
  }
else
  [[ "$connect_present" == true && "$connect_token" == "$GF_TEST_EXPECTED_CONNECT_TOKEN" ]] || {
    echo 'op did not receive the exact connect token' >&2
    exit 91
  }
fi
printf '%s\n' "$*" >> "$GF_TEST_OP_LOG"
case "${1:-} ${2:-}" in
  'vault get')
    printf '%s\n' 'Polar Thread'
    ;;
  'read --force')
    output_file=''
    reference=''
    while (($# > 0)); do
      case "$1" in
        --out-file)
          shift
          output_file="$1"
          ;;
        op://*) reference="$1" ;;
      esac
      shift
    done
    [[ -n "$output_file" && -n "$reference" ]]
    case "$reference" in
      */key-alias) printf '%s\n' 'secret-test-upload' > "$output_file" ;;
      *) printf '%s\n' 'offline-secret-fixture' > "$output_file" ;;
    esac
    ;;
  *)
    echo "unexpected fake op invocation" >&2
    exit 92
    ;;
esac
EOF

cat > "$fake_bin/keytool" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' keytool >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' keytool >> "$GF_TEST_CHILD_LOG"
output_file=''
operation=''
while (($# > 0)); do
  case "$1" in
    -list|-exportcert|-certreq) operation="$1" ;;
    -file)
      shift
      output_file="$1"
      ;;
  esac
  shift
done
case "$operation" in
  -list) ;;
  -exportcert|-certreq)
    [[ -n "$output_file" ]]
    printf '%s\n' 'offline-keytool-fixture' > "$output_file"
    ;;
  *) exit 93 ;;
esac
EOF

cat > "$fake_bin/openssl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' openssl >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' openssl >> "$GF_TEST_CHILD_LOG"
[[ "${1:-}" == x509 ]]
printf 'sha256 Fingerprint=%s\n' "$GF_TEST_FINGERPRINT"
EOF

cat > "$fake_bin/kubectl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN+x}" || -n "${OP_CONNECT_TOKEN+x}" ||
  -n "${gf_signer_op_service_account_token+x}" ||
  -n "${gf_signer_op_connect_token+x}" ]]; then
  printf '%s\n' kubectl >> "$GF_TEST_LEAK_LOG"
  exit 90
fi
printf '%s\n' kubectl >> "$GF_TEST_CHILD_LOG"
exit 94
EOF

chmod +x "$fixture_root/tool/gf-release" "$fake_bin/guard" "$fake_bin/direnv" \
  "$fake_bin/op" "$fake_bin/keytool" "$fake_bin/openssl" "$fake_bin/kubectl"

export PATH="$fake_bin:$PATH"
export GF_RELEASE_TOOLS_TEST_SENTINEL="$sentinel"
export GF_SIGNER_REPO_ROOT="$fixture_root"
export GF_GF_RELEASE_COMMAND="$fixture_root/tool/gf-release"
export GF_TEST_FIXTURE_ROOT="$fixture_root"
export GF_TEST_LEAK_LOG="$leak_log"
export GF_TEST_CHILD_LOG="$child_log"
export GF_TEST_OP_LOG="$op_log"
export GF_TEST_DIRENV_LOG="$direnv_log"
export GF_TEST_FINGERPRINT="$fingerprint"

export GF_TEST_EXPECTED_SERVICE_TOKEN='direct-service-token'
export GF_TEST_EXPECTED_CONNECT_TOKEN='direct-connect-token'
direct_result="$(
  OP_SERVICE_ACCOUNT_TOKEN="$GF_TEST_EXPECTED_SERVICE_TOKEN" \
    OP_CONNECT_TOKEN="$GF_TEST_EXPECTED_CONNECT_TOKEN" \
    "$source_root/tool/gf-signer" credential-doctor "$game"
)"
jq -e '.ready == true and .credentialFilesPersisted == false' \
  <<<"$direct_result" >/dev/null || fail 'direct credential doctor failed'

export GF_TEST_EXPECTED_SERVICE_TOKEN='service-only-token'
export GF_TEST_EXPECTED_CONNECT_TOKEN='__ABSENT__'
service_only_result="$(
  env -u OP_CONNECT_TOKEN OP_SERVICE_ACCOUNT_TOKEN="$GF_TEST_EXPECTED_SERVICE_TOKEN" \
    "$source_root/tool/gf-signer" credential-doctor "$game"
)"
jq -e '.ready == true' <<<"$service_only_result" >/dev/null ||
  fail 'service-only credential doctor failed'

export GF_TEST_DIRENV_SERVICE_TOKEN='direnv-service-token'
export GF_TEST_DIRENV_CONNECT_TOKEN='direnv-connect-token'
export GF_TEST_EXPECTED_SERVICE_TOKEN="$GF_TEST_DIRENV_SERVICE_TOKEN"
export GF_TEST_EXPECTED_CONNECT_TOKEN="$GF_TEST_DIRENV_CONNECT_TOKEN"
direnv_result="$(
  env -u OP_SERVICE_ACCOUNT_TOKEN -u OP_CONNECT_TOKEN -u GF_DIRENV_ACTIVE \
    "$source_root/tool/gf-signer" credential-doctor "$game"
)"
jq -e '.ready == true' <<<"$direnv_result" >/dev/null ||
  fail 'direnv credential doctor failed'
[[ "$(wc -l < "$direnv_log" | tr -d ' ')" == 1 ]] ||
  fail 'credential acquisition did not use exactly one controlled direnv re-exec'

assert_fails 'the Kubernetes cluster is unavailable' \
  env OP_SERVICE_ACCOUNT_TOKEN='kubectl-service-token' \
    OP_CONNECT_TOKEN='kubectl-connect-token' \
    "$source_root/tool/gf-signer" doctor

assert_fails 'current release snapshot pointer is missing' \
  env OP_SERVICE_ACCOUNT_TOKEN='authority-service-token' \
    OP_CONNECT_TOKEN='authority-connect-token' \
    "$source_root/tool/gf-signer" prepare-request "$game" \
      --unsigned "$test_root/unsigned.aab" --output "$test_root/signed.aab"

[[ ! -s "$leak_log" ]] || fail "1Password token leaked to: $(tr '\n' ' ' < "$leak_log")"
grep -Fxq kubectl "$child_log" || fail 'kubectl isolation path was not exercised'
grep -Fxq gf-release "$child_log" || fail 'release-authority isolation path was not exercised'
grep -Fxq sha256sum "$child_log" || fail 'hashing isolation path was not exercised'
grep -Fxq keytool "$child_log" || fail 'keytool isolation path was not exercised'
grep -Fxq openssl "$child_log" || fail 'openssl isolation path was not exercised'
[[ "$(wc -l < "$op_log" | tr -d ' ')" == 18 ]] ||
  fail 'credential tests did not reach every expected exact op invocation'

echo 'gf-signer secret environment test passed'
