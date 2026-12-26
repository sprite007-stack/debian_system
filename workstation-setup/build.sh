#!/usr/bin/env bash
# ==============================================================================
# build.sh - concatenate all modules into one self-contained script
# ==============================================================================
# Output: dist/workstation-setup.sh  (run with:  bash dist/workstation-setup.sh)
#
# WHY: the modular layout is easier to maintain, but a single file is easier to
# copy to a fresh machine (scp one file). The build reads modules.list and
# appends each module in the same order setup.sh would source them, so the
# result behaves exactly like ./setup.sh.
#
# The registry downloads.conf is embedded into the output as WS_REGISTRY_EMBEDDED.
#
# USAGE:  ./build.sh            builds dist/workstation-setup.sh and syntax-checks it
# ==============================================================================
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="$SETUP_DIR/dist"
OUT="$OUT_DIR/workstation-setup.sh"
mkdir -p "$OUT_DIR"

{
  echo '#!/usr/bin/env bash'
  echo '# GENERATED FILE - do not edit. Built by build.sh from the modules listed in modules.list.'
  echo '# Edit the module files and run ./build.sh again.'
  echo 'set -u'
  echo 'set -o pipefail'
  echo 'set -E'
  echo
  # Embed downloads.conf so the single file works on a machine that has no copy
  # of it. (A downloads.conf next to the script still takes precedence.)
  echo '# Embedded copy of downloads.conf (see lib/87-secure-downloads.sh)'
  echo "WS_REGISTRY_EMBEDDED=\$(cat <<'__WS_REGISTRY_EOF__'"
  cat "$SETUP_DIR/downloads.conf"
  echo '__WS_REGISTRY_EOF__'
  echo ')'
  # Embed assets/* so the single file can install them (see install_asset in lib/88).
  for asset in "$SETUP_DIR"/assets/*; do
    [[ -f "$asset" ]] || continue
    aname="$(basename "$asset")"
    avar="WS_ASSET_${aname//[^A-Za-z0-9]/_}"
    if grep -q '^__WS_ASSET_EOF__$' "$asset"; then echo "asset contains the embed delimiter: $aname" >&2; exit 1; fi
    echo "# Embedded copy of assets/$aname"
    echo "$avar=\$(cat <<'__WS_ASSET_EOF__'"
    cat "$asset"
    echo '__WS_ASSET_EOF__'
    echo ')'
    echo
  done
  while IFS= read -r module; do
    [[ -z "$module" || "$module" == \#* ]] && continue
    [[ -f "$SETUP_DIR/$module" ]] || { echo "Missing module: $module" >&2; exit 1; }
    echo
    echo "#### >>>>>>>> module: $module"
    cat "$SETUP_DIR/$module"
  done < "$SETUP_DIR/modules.list"
  echo
  echo 'main "$@"'
} > "$OUT"

chmod +x "$OUT"
bash -n "$OUT"
echo "Built $OUT ($(wc -l < "$OUT") lines) - syntax OK"
