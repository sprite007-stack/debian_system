# shellcheck shell=bash
# ============================================================================
# lib/60-section-runner.sh - Running sections
# ============================================================================
#
# Everything that actually executes a section. run_section is the single
# wrapper every section goes through: offer the pre-change backup, mark the
# section "running", record history events, call the section function,
# record complete/failed and the duration. The other functions find a
# section in the registry and run one, a category, or all of them.
#
# FUNCTIONS
#
#   run_section - Run one section function with the full bookkeeping: backup
#       prompt, status=running, history events, call,
#       status=complete/failed, duration.
#   section_exists - True if a legacy section ID is registered in
#       SECTION_FUNCS.
#   run_registered_section - Look up a section ID in SECTION_FUNCS and run
#       it through run_section.
#   run_group_sections - Walk a menu category, asking Y/n for each section,
#       and run the chosen ones.
#   run_all_sections - Walk every section in menu order, asking before each
#       one.
#
# Used by: sections/26-docker-stack-installer.sh, ui/00-menus.sh,
# ui/10-search.sh, ui/20-favorites.sh, ui/30-profiles.sh,
# ui/40-first-run-wizard.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Run one section function with the full bookkeeping: backup prompt,
# status=running, history events, call, status=complete/failed, duration.
run_section() {
  local section_number="$1"
  local function_name="$2"
  local label="${SECTION_LABELS[$section_number]:-$function_name}"
  local group="${SECTION_GROUPS[$section_number]:-unknown}"
  local category="${GROUP_LABELS[$group]:-Misc}"
  local start_epoch end_epoch duration result rc=0

  maybe_create_prechange_backup "$section_number"

  start_epoch="$(date +%s)"
  SECTION_STATUS["$section_number"]="running"
  save_section_status
  state_record_event "section_start" "$section_number" "$label" "$category" "running" "0"
  state_write_snapshot

  if "$function_name"; then
    result="complete"
    rc=0
  else
    result="failed"
    rc=1
  fi

  end_epoch="$(date +%s)"
  duration=$((end_epoch - start_epoch))
  SECTION_STATUS["$section_number"]="$result"
  save_section_status
  state_record_event "section_end" "$section_number" "$label" "$category" "$result" "$duration"
  state_write_snapshot

  return "$rc"
}

# ---------- Menu ----------
# True if a legacy section ID is registered in SECTION_FUNCS.
section_exists() {
  [[ -n "${SECTION_FUNCS[$1]:-}" ]]
}

# Look up a section ID in SECTION_FUNCS and run it through run_section.
run_registered_section() {
  local section_id="$1"
  if ! section_exists "$section_id"; then
    warn "Unknown section: $section_id"
    return 1
  fi
  run_section "$section_id" "${SECTION_FUNCS[$section_id]}"
}

# Walk a menu category, asking Y/n for each section, and run the chosen
# ones.
run_group_sections() {
  local group="$1"
  local sid nav_id
  for sid in "${NAV_SECTION_IDS[@]}"; do
    [[ "${SECTION_GROUPS[$sid]:-}" == "$group" ]] || continue
    nav_id="$(section_display_id "$sid")"
    if confirm "Run ${nav_id}) ${SECTION_LABELS[$sid]} (legacy Section ${sid})?" "Y"; then
      run_registered_section "$sid"
    fi
  done
}

# Walk every section in menu order, asking before each one.
run_all_sections() {
  local sid
  for sid in "${NAV_SECTION_IDS[@]}"; do
    if confirm "Run $(section_display_id "$sid")) ${SECTION_LABELS[$sid]} (legacy Section ${sid})?" "Y"; then
      run_registered_section "$sid"
    fi
  done
}
