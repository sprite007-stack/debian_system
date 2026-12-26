#!/usr/bin/env bash
# ============================================================================
# tools/test-prompts.sh - tests for the prompt helpers in lib/75 and a guard that
#                         no other module reads from the keyboard directly
# ============================================================================
# Usage: bash tools/test-prompts.sh      (exit 0 = all passed)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  PASS  $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL  $1"; }

# run BODY with the prompt helpers loaded; stdin comes from the caller
run() {
  bash -c '
    info() { echo "INFO: $*"; }; warn() { echo "WARN: $*"; }
    NON_INTERACTIVE="$1"; source "'"$HERE"'/lib/75-prompts-and-display.sh"
    eval "$2"' _ "$1" "$2"
}
check() { # name expected-stdout-regex NI body [stdin]
  local out; out="$(printf '%b' "${5:-}" | run "$3" "$4" 2>/dev/null)"
  [[ "$out" =~ $2 ]] && ok "$1" || { bad "$1 (got: $out)"; }
}

echo "== prompt helpers =="
check "ask non-interactive returns default"       '^DEFAULT=nfs$'  true  'ask "x: " nfs >/dev/null; echo "DEFAULT=$ASK_REPLY"'
check "ask interactive returns typed value"       '^GOT=smb$'      false 'ask "x: " nfs; echo "GOT=$ASK_REPLY"' 'smb\n'
check "ask at end-of-input falls back to default" '^GOT=nfs$'      false 'ask "x: " nfs; echo "GOT=$ASK_REPLY"' ''
check "ask_secret non-interactive is empty"       '^SECRET=\[\]$'  true  'ask_secret "pw: " >/dev/null; echo "SECRET=[$ASK_REPLY]"'
check "ask_menu reads piped input even with --yes" '^M=7$'         true  'ask_menu "m: " && echo "M=$ASK_REPLY"' '7\n'
check "ask_menu fails at end-of-input (no loop)"  'EOF$'          false 'ask_menu "m: " || echo EOF' ''
check "ask_menu fails at end-of-input with --yes" 'EOF$'          true  'ask_menu "m: " || echo EOF' ''
check "confirm default Y at end-of-input"         '^YES$'          false 'confirm "ok?" Y && echo YES || echo NO' ''
check "confirm default N at end-of-input"         '^NO$'           false 'confirm "ok?" N && echo YES || echo NO' ''
check "confirm non-interactive uses default"      '^YES$'          true  'confirm "ok?" Y >/dev/null && echo YES || echo NO'

echo "== no direct keyboard reads outside lib/75 =="
hits="$(grep -rnE '\bread +(-[a-z]+ +)*-p\b|\bread +-[a-z]*s[a-z]* ' "$HERE/lib" "$HERE/sections" "$HERE/ui" --include=*.sh \
         | grep -v '/lib/75-prompts-and-display.sh' | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' || true)"
# sections/33 embeds a separate generated helper script with its own --accept flow
hits="$(printf '%s\n' "$hits" | grep -v 'sections/33-ageless-linux.sh:100:' | sed '/^$/d')"
if [[ -z "$hits" ]]; then ok "no 'read -p' outside lib/75"; else bad "direct read found:"; echo "$hits" | sed 's/^/        /'; fi

echo; echo "passed: $PASS  failed: $FAIL"
[[ "$FAIL" -eq 0 ]]
