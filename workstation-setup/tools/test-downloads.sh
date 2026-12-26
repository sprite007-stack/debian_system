#!/usr/bin/env bash
# shellcheck disable=SC2034
# ============================================================================
# tools/test-downloads.sh - offline tests for lib/87-secure-downloads.sh
# ============================================================================
# Runs without network and without touching the real system:
#   * curl is replaced by a stub that serves local fixture files (and records
#     every URL it was asked for),
#   * sudo is replaced by a stub that runs the command as the current user,
#   * PGP test keys are generated in a throwaway GNUPGHOME.
# Each test runs in its own `bash -c` so global arrays (declare -A) really are
# global, exactly as when setup.sh sources the modules at top level.
# Usage: bash tools/test-downloads.sh        (exit 0 = all passed)
# ============================================================================
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/wstest.XXXXXXXX")"
PASS=0; FAIL=0
trap 'case "$T" in */wstest.??*) rm -rf -- "$T";; esac' EXIT

mkdir -p "$T/bin" "$T/fix" "$T/home" "$T/gen" "$T/conf" "$T/out"
export CURL_LOG="$T/curl.log"; : >"$CURL_LOG"
export FIXTURE_DIR="$T/fix"

# ---- stubs ----------------------------------------------------------------
cat >"$T/bin/curl" <<'STUB'
#!/usr/bin/env bash
out="" url=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --output) out="$2"; shift ;;
    --proto|--proto-redir|--retry|--connect-timeout|--max-time|--max-filesize) shift ;;
    --*) ;;
    *) url="$1" ;;
  esac
  shift
done
echo "$url" >>"$CURL_LOG"
f="$FIXTURE_DIR/$(printf '%s' "$url" | tr '/:?&=' '_____')"
[[ -f "$f" ]] || { echo "stub curl: no fixture for $url" >&2; exit 22; }
cp "$f" "$out"
STUB
cat >"$T/bin/sudo" <<'STUB'
#!/usr/bin/env bash
[[ "${1:-}" == "-n" ]] && shift
exec "$@"
STUB
chmod +x "$T/bin/curl" "$T/bin/sudo"
export PATH="$T/bin:$PATH"

fix() { printf '%s' "$1" | tr '/:?&=' '_____'; }   # URL -> fixture file name

# ---- throwaway PGP keys -----------------------------------------------------
export GNUPGHOME="$T/gen/gnupg"; mkdir -p -m 700 "$GNUPGHOME"
mkkey() { gpg --batch --quiet --passphrase '' --quick-generate-key "$1 <$1@example.test>" ed25519 sign "${2:-never}" 2>/dev/null; }
fpr_of() { gpg --with-colons --list-keys "$1@example.test" 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}'; }
mkkey good; mkkey other; mkkey shortlived "1d"
GOOD="$(fpr_of good)"; OTHER="$(fpr_of other)"; SHORT="$(fpr_of shortlived)"
gpg --armor --export good@example.test  >"$T/gen/good.asc"
gpg --armor --export other@example.test >"$T/gen/other.asc"
gpg --armor --export shortlived@example.test >"$T/gen/short.asc"
cat "$T/gen/good.asc" "$T/gen/other.asc" >"$T/gen/both.asc"
gpg --export good@example.test >"$T/gen/good.bin"
unset GNUPGHOME

# ---- prelude sourced by every test (top level, so declare -A is global) -----
cat >"$T/prelude.sh" <<PRE
set -u
export HOME="$T/home" USER=tester
LOG_FILE="$T/test.log"; : >"\$LOG_FILE"
info() { echo "INFO: \$*"; }; warn() { echo "WARN: \$*"; }
error() { echo "ERROR: \$*"; }; success() { echo "OK: \$*"; }
command_exists() { command -v "\$1" >/dev/null 2>&1; }
fix_user_file_ownership() { :; }
CONFIRM_ANSWER=n
confirm() { echo "CONFIRM: \$1"; [[ "\$CONFIRM_ANSWER" == y ]]; }
STARTING_USER=""
source "$HERE/lib/00-config.sh" >/dev/null 2>&1
DRY_RUN=false; NON_INTERACTIVE=false
STATE_DIR="$T/home/state"; APPROVALS_FILE="\$STATE_DIR/approved-downloads.tsv"
LOG_FILE="$T/test.log"; SETUP_DIR="$T/conf"; WS_DOWNLOADS_CONF=""
source "$HERE/lib/87-secure-downloads.sh"
PRE

# t NAME EXPECT(0|1)  <body on stdin>
t() {
  local name="$1" expect="$2" body out rc
  body="$(cat)"
  out="$(bash -c 'source "$1"; eval "$2"' _ "$T/prelude.sh" "$body" 2>&1)"; rc=$?
  if { [[ "$expect" == 0 && $rc -eq 0 ]] || [[ "$expect" == 1 && $rc -ne 0 ]]; }; then
    PASS=$((PASS+1)); echo "  PASS  $name"
  else
    FAIL=$((FAIL+1)); echo "  FAIL  $name (rc=$rc, expected $expect)"
    printf '%s\n' "$out" | sed 's/^/        /' | tail -12
  fi
}

SHA_A="$(printf 'hello' | sha256sum | cut -d' ' -f1)"
for pair in "a.bin:hello" "b.bin:HELLO"; do
  printf '%s' "${pair#*:}" >"$T/fix/$(fix "https://example.test/${pair%%:*}")"
done
cp "$T/gen/good.asc"  "$T/fix/$(fix https://example.test/good.asc)"
cp "$T/gen/good.bin"  "$T/fix/$(fix https://example.test/good.bin)"
cp "$T/gen/both.asc"  "$T/fix/$(fix https://example.test/both.asc)"
cp "$T/gen/short.asc" "$T/fix/$(fix https://example.test/short.asc)"

echo "== registry =="
t "valid pinned file entry accepted" 0 <<EOF
printf 'a-file file https://example.test/a.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
ws_registry_get a-file file && [[ "\$WS_ENTRY_PIN" == "$SHA_A" ]]
EOF
t "http URL rejected" 1 <<'EOF'
printf 'x file http://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get x file
EOF
t "short sha pin rejected" 1 <<'EOF'
printf 'x file https://example.test/a.bin abc123\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get x file
EOF
t "shell metacharacters in URL rejected" 1 <<'EOF'
printf 'x file https://example.test/a;rm\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get x file
EOF
t "wrong kind rejected" 1 <<'EOF'
printf 'x file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get x key
EOF
t "unknown id rejected" 1 <<'EOF'
printf 'x file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get nope file
EOF
t "comments and blank lines ignored" 0 <<'EOF'
printf '# c\n\nx file https://example.test/a.bin -   # trailing\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get x file
EOF
t "embedded registry used when no file" 0 <<'EOF'
rm -f "$SETUP_DIR/downloads.conf"
WS_REGISTRY_EMBEDDED='x file https://example.test/a.bin -'
ws_registry_get x file
EOF
t "shipped downloads.conf parses with no malformed entries" 0 <<EOF
WS_DOWNLOADS_CONF="$HERE/downloads.conf"
out="\$(ws_registry_load 2>&1)"; [[ "\$out" != *malformed* ]] || exit 1
ws_registry_get microsoft-key key
EOF

echo "== download =="
t "non-https refused" 1 <<'EOF'
ws_tmpdir_init; ws_download http://example.test/a.bin "$WS_TMP_DIR/a"
EOF
t "https download works" 0 <<'EOF'
ws_tmpdir_init; ws_download https://example.test/a.bin "$WS_TMP_DIR/a" && [[ "$(cat "$WS_TMP_DIR/a")" == hello ]]
EOF
t "oversize download refused" 1 <<'EOF'
ws_tmpdir_init; ws_download https://example.test/a.bin "$WS_TMP_DIR/a" 2
EOF
t "temp dir is private (0700)" 0 <<'EOF'
ws_tmpdir_init; [[ "$(stat -c %a "$WS_TMP_DIR")" == 700 ]]
EOF
t "cleanup removes temp dir" 0 <<'EOF'
ws_tmpdir_init; d="$WS_TMP_DIR"; ws_cleanup_tmp; [[ ! -e "$d" ]]
EOF
t "cleanup refuses a dir outside our naming pattern" 0 <<'EOF'
d="$(mktemp -d)"; WS_TMP_DIR="$d"; ws_cleanup_tmp; [[ -d "$d" ]]
EOF

echo "== pinned files =="
t "matching pin passes" 0 <<EOF
printf 'f file https://example.test/a.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
ws_fetch_verified f && [[ -f "\$WS_FETCHED_FILE" ]]
EOF
t "mismatching pin fails" 1 <<EOF
printf 'f file https://example.test/b.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
ws_fetch_verified f
EOF
t "upper-case pin in registry still matches" 0 <<EOF
printf 'f file https://example.test/a.bin ${SHA_A^^}\n' >"\$SETUP_DIR/downloads.conf"
ws_fetch_verified f
EOF
t "stage_for_root refuses an unverified file" 1 <<'EOF'
ws_tmpdir_init; echo x >"$WS_TMP_DIR/z"; ws_stage_for_root "$WS_TMP_DIR/z"
EOF
t "stage_for_root copies, re-hashes, and cleanup removes the stage" 0 <<EOF
printf 'f file https://example.test/a.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
ws_fetch_verified f && ws_stage_for_root "\$WS_FETCHED_FILE" && [[ "\$(cat "\$WS_STAGED_FILE")" == hello ]] || exit 1
r="\$WS_ROOT_STAGE"; ws_cleanup_tmp; [[ ! -e "\$r" ]]
EOF
t "file swapped after verification is detected" 1 <<EOF
printf 'f file https://example.test/a.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
ws_fetch_verified f || exit 0
printf evil >"\$WS_FETCHED_FILE"
ws_stage_for_root "\$WS_FETCHED_FILE"
EOF
t "dry-run: no network, empty result, success" 0 <<EOF
printf 'f file https://example.test/a.bin $SHA_A\n' >"\$SETUP_DIR/downloads.conf"
DRY_RUN=true; : >"\$CURL_LOG"
ws_fetch_verified f && [[ -z "\$WS_FETCHED_FILE" && ! -s "\$CURL_LOG" ]]
EOF

echo "== review tier (no pin) =="
t "non-interactive refuses unapproved" 1 <<'EOF'
printf 'f file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
NON_INTERACTIVE=true; ws_fetch_verified f
EOF
t "--allow-unverified-downloads lets it through" 0 <<'EOF'
printf 'f file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
NON_INTERACTIVE=true; ALLOW_UNVERIFIED_DOWNLOADS=true; ws_fetch_verified f
EOF
t "interactive 'no' refuses" 1 <<'EOF'
printf 'f file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
CONFIRM_ANSWER=n; ws_fetch_verified f
EOF
t "interactive 'yes' is remembered; later non-interactive run passes" 0 <<'EOF'
printf 'f file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
CONFIRM_ANSWER=y; ws_fetch_verified f || exit 1
NON_INTERACTIVE=true; CONFIRM_ANSWER=n
ws_fetch_verified f
EOF
t "content changed after approval is flagged and refused non-interactively" 1 <<'EOF'
printf 'f file https://example.test/a.bin -\n' >"$SETUP_DIR/downloads.conf"
CONFIRM_ANSWER=y; ws_fetch_verified f || exit 0
printf 'f file https://example.test/b.bin -\n' >"$SETUP_DIR/downloads.conf"; WS_REG_LOADED=false
NON_INTERACTIVE=true; ws_fetch_verified f
EOF

echo "== PGP keys =="
t "pinned key (armored -> .gpg) installs as binary" 0 <<EOF
printf 'k key https://example.test/good.asc $GOOD\n' >"\$SETUP_DIR/downloads.conf"
ws_install_apt_key k "$T/out/k.gpg" && [[ -s "$T/out/k.gpg" ]] && ! grep -q 'BEGIN PGP' "$T/out/k.gpg"
EOF
t "pinned key (binary source -> .gpg) installs" 0 <<EOF
printf 'k key https://example.test/good.bin $GOOD\n' >"\$SETUP_DIR/downloads.conf"
ws_install_apt_key k "$T/out/kb.gpg" && [[ -s "$T/out/kb.gpg" ]]
EOF
t ".asc destination keeps armor" 0 <<EOF
printf 'k key https://example.test/good.asc $GOOD\n' >"\$SETUP_DIR/downloads.conf"
ws_install_apt_key k "$T/out/k.asc" && grep -q 'BEGIN PGP PUBLIC KEY BLOCK' "$T/out/k.asc"
EOF
t "wrong fingerprint refused, nothing installed" 0 <<EOF
printf 'k key https://example.test/good.asc $OTHER\n' >"\$SETUP_DIR/downloads.conf"
if ws_install_apt_key k "$T/out/never.gpg"; then exit 1; fi
[[ ! -e "$T/out/never.gpg" ]]
EOF
t "extra key smuggled into the file refused" 0 <<EOF
printf 'k key https://example.test/both.asc $GOOD\n' >"\$SETUP_DIR/downloads.conf"
if ws_install_apt_key k "$T/out/never2.gpg"; then exit 1; fi
[[ ! -e "$T/out/never2.gpg" ]]
EOF
t "allow-list with both keys accepts the two-key file" 0 <<EOF
printf 'k key https://example.test/both.asc $GOOD,$OTHER\n' >"\$SETUP_DIR/downloads.conf"
ws_install_apt_key k "$T/out/two.gpg"
EOF
t "unpinned key: non-interactive refuses" 1 <<EOF
printf 'k key https://example.test/good.asc -\n' >"\$SETUP_DIR/downloads.conf"
NON_INTERACTIVE=true; ws_install_apt_key k "$T/out/u.gpg"
EOF
t "unpinned key: approve once, then silent" 0 <<EOF
printf 'k key https://example.test/good.asc -\n' >"\$SETUP_DIR/downloads.conf"
CONFIRM_ANSWER=y; ws_install_apt_key k "$T/out/u2.gpg" || exit 1
NON_INTERACTIVE=true; ws_install_apt_key k "$T/out/u3.gpg"
EOF
t "dry-run key: no network, nothing written" 0 <<EOF
printf 'k key https://example.test/good.asc $GOOD\n' >"\$SETUP_DIR/downloads.conf"
DRY_RUN=true; : >"\$CURL_LOG"
ws_install_apt_key k "$T/out/dry.gpg" && [[ ! -e "$T/out/dry.gpg" && ! -s "\$CURL_LOG" ]]
EOF
t "expired key detected (clock moved 2 days ahead)" 1 <<EOF
ws_tmpdir_init
ws_download https://example.test/short.asc "\$WS_TMP_DIR/s.asc" || exit 0
date() { if [[ "\$1" == "+%s" ]]; then command date -d '+2 days' +%s; else command date "\$@"; fi; }
ws_verify_key_file "\$WS_TMP_DIR/s.asc" "$SHORT"
EOF
t "same key not expired today" 0 <<EOF
ws_tmpdir_init
ws_download https://example.test/short.asc "\$WS_TMP_DIR/s.asc" || exit 1
ws_verify_key_file "\$WS_TMP_DIR/s.asc" "$SHORT"
EOF

echo "== GitHub release parser =="
OTHER_SHA="$(printf 'x' | sha256sum | cut -d' ' -f1)"
cat >"$T/fix/$(fix https://api.github.com/repos/o/r/releases/latest)" <<EOF
{"tag_name":"v1.2.3","assets":[{"name":"r-1.2.3-x86_64.AppImage","browser_download_url":"https://github.com/o/r/releases/download/v1.2.3/r-1.2.3-x86_64.AppImage","digest":"sha256:$OTHER_SHA"},{"name":"r_1.2.3_amd64.deb","browser_download_url":"https://github.com/o/r/releases/download/v1.2.3/r_1.2.3_amd64.deb","digest":"sha256:$SHA_A"}]}
EOF
DEB_FIX="$T/fix/$(fix https://github.com/o/r/releases/download/v1.2.3/r_1.2.3_amd64.deb)"
printf 'hello' >"$DEB_FIX"
t "asset picked by regex, digest read" 0 <<'EOF'
ws_github_release_asset o/r 'amd64\.deb$' && [[ "$WS_GH_TAG" == v1.2.3 && "$WS_GH_NAME" == r_1.2.3_amd64.deb && ${#WS_GH_SHA256} -eq 64 ]]
EOF
t "download matching GitHub digest passes" 0 <<'EOF'
ws_fetch_github_release id o/r 'amd64\.deb$' && [[ -f "$WS_FETCHED_FILE" ]]
EOF
printf 'tampered' >"$DEB_FIX"
t "download NOT matching GitHub digest fails" 1 <<'EOF'
ws_fetch_github_release id o/r 'amd64\.deb$'
EOF
printf 'hello' >"$DEB_FIX"
t "no matching asset fails" 1 <<'EOF'
ws_github_release_asset o/r 'arm64\.rpm$'
EOF
cat >"$T/fix/$(fix https://api.github.com/repos/o/nodigest/releases/latest)" <<'EOF'
{"tag_name":"v9","assets":[{"name":"n_amd64.deb","browser_download_url":"https://github.com/o/nodigest/releases/download/v9/n_amd64.deb"}]}
EOF
printf 'hello' >"$T/fix/$(fix https://github.com/o/nodigest/releases/download/v9/n_amd64.deb)"
t "missing digest falls back to review (non-interactive refuses)" 1 <<'EOF'
NON_INTERACTIVE=true; ws_fetch_github_release nd o/nodigest 'amd64\.deb$'
EOF
cat >"$T/fix/$(fix https://api.github.com/repos/o/evil/releases/latest)" <<'EOF'
{"tag_name":"v1","assets":[{"name":"e_amd64.deb","browser_download_url":"https://evil.example/o/evil/e_amd64.deb"}]}
EOF
t "asset URL outside the repo's release path rejected" 1 <<'EOF'
ws_github_release_asset o/evil 'amd64\.deb$'
EOF

echo "== git repositories =="
# a local repo with one tagged commit, reachable under a pretend https URL via insteadOf
G="$T/gitrepo"; mkdir -p "$G"
( cd "$G" && git init -q -b main . && git config user.email t@t && git config user.name t \
  && echo one >f && git add f && git commit -qm one && git tag v1 && echo two >f && git commit -qam two ) >/dev/null 2>&1
C1="$(git -C "$G" rev-parse v1)"
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.$G.insteadOf" GIT_CONFIG_VALUE_0="https://example.test/repo.git"
GP='run_as_user() { "$@"; }'
t "tag-only pin clones that tag" 0 <<EOT
$GP
printf 'r git https://example.test/repo.git v1\n' >"\$SETUP_DIR/downloads.conf"
ws_git_checkout r "$T/out/g1" && [[ "\$(cat "$T/out/g1/f")" == one ]]
EOT
t "matching commit pin installs" 0 <<EOT
$GP
printf 'r git https://example.test/repo.git v1@$C1\n' >"\$SETUP_DIR/downloads.conf"
ws_git_checkout r "$T/out/g2"
EOT
t "wrong commit pin refused, nothing left behind" 0 <<EOT
$GP
printf 'r git https://example.test/repo.git v1@0000000000000000000000000000000000000000\n' >"\$SETUP_DIR/downloads.conf"
if ws_git_checkout r "$T/out/g3"; then exit 1; fi
[[ ! -e "$T/out/g3" ]]
EOT
t "existing clone on another commit is moved to the tag" 0 <<EOT
$GP
git clone -q "$G" "$T/out/g4" && [[ "\$(cat "$T/out/g4/f")" == two ]] || exit 1
printf 'r git https://example.test/repo.git v1@$C1\n' >"\$SETUP_DIR/downloads.conf"
ws_git_checkout r "$T/out/g4" && [[ "\$(cat "$T/out/g4/f")" == one ]]
EOT
t "missing tag fails" 1 <<EOT
$GP
printf 'r git https://example.test/repo.git nope\n' >"\$SETUP_DIR/downloads.conf"
ws_git_checkout r "$T/out/g5"
EOT
t "dry-run clones nothing" 0 <<EOT
$GP
printf 'r git https://example.test/repo.git v1\n' >"\$SETUP_DIR/downloads.conf"
DRY_RUN=true; ws_git_checkout r "$T/out/g6" && [[ ! -e "$T/out/g6" ]]
EOT
t "bad git pin rejected by the registry" 1 <<'EOT'
printf 'r git https://example.test/repo.git v1@abc\n' >"$SETUP_DIR/downloads.conf"
ws_registry_get r git
EOT
unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0

echo
echo "passed: $PASS  failed: $FAIL"
[[ "$FAIL" -eq 0 ]]
