#!/usr/bin/env bash
# ==============================================================================
# tools/check.sh - self-check for the modular workstation setup script
# ==============================================================================
# Run after every edit:   ./tools/check.sh
#
# 1. Syntax:      bash -n on setup.sh, build.sh and every module in modules.list
# 2. Registry:    loads all modules in a throw-away HOME (touches nothing real) and
#                 verifies the section registry is consistent:
#                   - every section ID has a label, a group and a function
#                   - every function named in SECTION_FUNCS really exists
#                   - NAV_SECTION_IDS lists every section exactly once
#                   - every group is known; every profile lists real sections
#                   - every module file in lib/ sections/ ui/ is in modules.list
# 3. Downloads:   every download id used by a module exists in downloads.conf, and
#                 the offline download tests (tools/test-downloads.sh) pass.
# 4. Prompts:    tools/test-prompts.sh (prompt helpers + no direct "read -p" outside lib/75).
# 5. Assets:     tools/test-assets.sh (bundled files install byte-identical, modular and single-file).
# 6. Apps:       tools/test-apps.sh (fastfetch, tmux config, dialout helpers).
# 7. ShellCheck:  if installed, runs it on the built single file and prints a
#                 summary (informational - older warnings exist).
# Exit code is non-zero if 1-6 fail.
# ==============================================================================
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0

echo "== 1. Syntax =="
while IFS= read -r m; do
  [[ -z "$m" || "$m" == \#* ]] && continue
  bash -n "$ROOT/$m" || { echo "  SYNTAX ERROR: $m"; fail=1; }
done < "$ROOT/modules.list"
bash -n "$ROOT/setup.sh" || fail=1
bash -n "$ROOT/build.sh" || fail=1
[[ $fail -eq 0 ]] && echo "  all files parse"

echo "== 2. Registry consistency =="
# modules present on disk but not listed
while IFS= read -r f; do
  rel="${f#"$ROOT"/}"
  grep -qxF "$rel" "$ROOT/modules.list" || { echo "  NOT IN modules.list: $rel"; fail=1; }
done < <(find "$ROOT/lib" "$ROOT/sections" "$ROOT/ui" -name '*.sh' | sort)

tmp_home="$(mktemp -d)"
out="$(
  HOME="$tmp_home" USER="${USER:-check}" LOGNAME="${USER:-check}" bash -c '
    set -u
    while IFS= read -r m; do
      [[ -z "$m" || "$m" == \#* ]] && continue
      source "'"$ROOT"'/$m"
    done < "'"$ROOT"'/modules.list"
    bad=0
    declare -A seen=()
    for sid in "${NAV_SECTION_IDS[@]}"; do
      [[ -n "${seen[$sid]:-}" ]] && { echo "  duplicate in NAV_SECTION_IDS: $sid"; bad=1; }
      seen[$sid]=1
    done
    for sid in "${SECTION_IDS[@]}"; do
      [[ -n "${SECTION_LABELS[$sid]:-}" ]] || { echo "  section $sid: no label"; bad=1; }
      [[ -n "${SECTION_GROUPS[$sid]:-}" ]] || { echo "  section $sid: no group"; bad=1; }
      [[ -n "${GROUP_LABELS[${SECTION_GROUPS[$sid]:-}]:-}" ]] || { echo "  section $sid: unknown group"; bad=1; }
      fn="${SECTION_FUNCS[$sid]:-}"
      [[ -n "$fn" ]] || { echo "  section $sid: no function"; bad=1; continue; }
      declare -F "$fn" >/dev/null || { echo "  section $sid: function $fn is not defined"; bad=1; }
      [[ -n "${seen[$sid]:-}" ]] || { echo "  section $sid missing from NAV_SECTION_IDS"; bad=1; }
    done
    for p in "${PROFILE_IDS[@]}"; do
      for sid in ${PROFILE_SECTIONS[$p]:-}; do
        [[ -n "${SECTION_FUNCS[$sid]:-}" ]] || { echo "  profile $p references unknown section $sid"; bad=1; }
      done
    done
    echo "  ${#SECTION_IDS[@]} sections, ${#PROFILE_IDS[@]} profiles checked"
    exit $bad
  ' 2>&1
)"
rc=$?
echo "$out"
rm -rf "$tmp_home"
[[ $rc -ne 0 ]] && fail=1

echo "== 3. Downloads =="
# ids referenced by ws_install_apt_key / ws_fetch_verified in the code
ids="$(grep -rhE 'ws_(install_apt_key|fetch_verified|git_checkout) +[A-Za-z0-9${}_"-]+' --exclude=87-secure-downloads.sh \
          "$ROOT/lib" "$ROOT/sections" "$ROOT/ui" | grep -vE '^[[:space:]]*#' \
        | grep -oE 'ws_(install_apt_key|fetch_verified|git_checkout) +[A-Za-z0-9${}_"-]+' | awk '{print $2}' | tr -d '"' | sort -u)"
# the docker id is built from $DOCKER_DISTRO: check both spellings
ids="${ids//docker-key-\$\{DOCKER_DISTRO\}/docker-key-debian
docker-key-ubuntu}"
for id in $ids; do
  [[ "$id" == "\$"* || "$id" == "id" ]] && continue
  if ! grep -qE "^${id}[[:space:]]" "$ROOT/downloads.conf"; then
    echo "  id used in code but missing from downloads.conf: $id"; fail=1
  fi
done
echo "  checked $(echo "$ids" | wc -w) download ids against downloads.conf"
if ! bash "$ROOT/tools/test-downloads.sh" >/tmp/wssetup-test-downloads.$$ 2>&1; then
  tail -25 /tmp/wssetup-test-downloads.$$; fail=1
else
  tail -1 /tmp/wssetup-test-downloads.$$ | sed 's/^/  /'
fi
rm -f /tmp/wssetup-test-downloads.$$

echo "== 4. Prompts =="
if ! bash "$ROOT/tools/test-prompts.sh" >/tmp/wssetup-test-prompts.$$ 2>&1; then
  tail -25 /tmp/wssetup-test-prompts.$$; fail=1
else
  tail -1 /tmp/wssetup-test-prompts.$$ | sed 's/^/  /'
fi
rm -f /tmp/wssetup-test-prompts.$$

echo "== 5. Assets =="
if ! bash "$ROOT/tools/test-assets.sh" >/tmp/wssetup-test-assets.$$ 2>&1; then
  tail -25 /tmp/wssetup-test-assets.$$; fail=1
else
  tail -1 /tmp/wssetup-test-assets.$$ | sed 's/^/  /'
fi
rm -f /tmp/wssetup-test-assets.$$

echo "== 6. App installers =="
if ! bash "$ROOT/tools/test-apps.sh" >/tmp/wssetup-test-apps.$$ 2>&1; then
  tail -25 /tmp/wssetup-test-apps.$$; fail=1
else
  tail -1 /tmp/wssetup-test-apps.$$ | sed 's/^/  /'
fi
rm -f /tmp/wssetup-test-apps.$$

echo "== 7. ShellCheck (informational) =="
if command -v shellcheck >/dev/null 2>&1; then
  bash "$ROOT/build.sh" >/dev/null && \
    shellcheck -f gcc "$ROOT/dist/workstation-setup.sh" 2>&1 | grep -oE ': (warning|note|error):' | sort | uniq -c | sed 's/^/  /'
else
  echo "  shellcheck not installed - skipped"
fi

[[ $fail -eq 0 ]] && echo "RESULT: OK" || echo "RESULT: FAILED"
exit $fail
