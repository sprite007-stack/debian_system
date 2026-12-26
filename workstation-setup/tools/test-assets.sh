#!/usr/bin/env bash
# ============================================================================
# tools/test-assets.sh - tests for install_asset (lib/88) and the build embedding
# ============================================================================
# Checks that a bundled file from assets/ is installed byte-for-byte, both from the
# modular layout (file next to setup.sh) and from the single-file build (embedded copy),
# and that --dry-run installs nothing. sudo is replaced by a stub that drops the
# -o/-g root options and runs the command as the current user.
# Usage: bash tools/test-assets.sh      (exit 0 = all passed)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/wsassets.XXXXXXXX")"
trap 'case "$T" in */wsassets.??*) rm -rf -- "$T";; esac' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  PASS  $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL  $1"; }

mkdir -p "$T/bin" "$T/home"
cat >"$T/bin/sudo" <<'STUB'
#!/usr/bin/env bash
args=(); skip=0
for a in "$@"; do
  if [[ $skip -eq 1 ]]; then skip=0; continue; fi
  case "$a" in -o|-g) skip=1 ;; *) args+=("$a") ;; esac
done
exec "${args[@]}"
STUB
chmod +x "$T/bin/sudo"
export PATH="$T/bin:$PATH" HOME="$T/home" USER=tester

echo "== assets =="
for f in "$HERE"/assets/*; do
  [[ -f "$f" ]] || continue
  n="$(basename "$f")"

  # modular layout
  out="$T/out-mod-$n"
  if bash -c '
      info() { :; }; error() { echo "$*" >&2; }; LOG_FILE=/dev/null; DRY_RUN=false; SETUP_DIR="$1"
      source "$1/lib/88-file-helpers.sh"; install_asset "$2" "$3" 0755' _ "$HERE" "$n" "$out" \
     && cmp -s "$f" "$out" && [[ "$(stat -c %a "$out")" == 755 ]]; then ok "$n installed byte-identical (modular)"; else bad "$n modular install"; fi

  # single-file build
  bash "$HERE/build.sh" >/dev/null 2>&1
  out2="$T/out-single-$n"
  var="WS_ASSET_${n//[^A-Za-z0-9]/_}"
  if bash -c '
      info() { :; }; error() { echo "$*" >&2; }; LOG_FILE=/dev/null; DRY_RUN=false; SETUP_DIR=/nonexistent
      ws_tmpdir_init() { WS_TMP_DIR="$(mktemp -d)"; }
      src="$1"
      # load only the embedded variable and the helper from the built file
      eval "$(sed -n "/^'"$var"'=\$(cat <<.__WS_ASSET_EOF__.\$/,/^)\$/p" "$src")"
      source "$2/lib/88-file-helpers.sh"; install_asset "$3" "$4" 0755' _ "$HERE/dist/workstation-setup.sh" "$HERE" "$n" "$out2" \
     && cmp -s "$f" "$out2"; then ok "$n installed byte-identical (embedded in single file)"; else bad "$n single-file install"; fi

  # dry-run
  out3="$T/out-dry-$n"
  if bash -c '
      info() { :; }; error() { :; }; LOG_FILE=/dev/null; DRY_RUN=true; SETUP_DIR="$1"
      source "$1/lib/88-file-helpers.sh"; install_asset "$2" "$3" 0755' _ "$HERE" "$n" "$out3" && [[ ! -e "$out3" ]]; then
    ok "$n dry-run installs nothing"; else bad "$n dry-run"; fi

  bash -n "$f" && ok "$n parses" || bad "$n syntax"
done
[[ $((PASS+FAIL)) -gt 0 ]] || bad "no assets found"

echo; echo "passed: $PASS  failed: $FAIL"
[[ "$FAIL" -eq 0 ]]
