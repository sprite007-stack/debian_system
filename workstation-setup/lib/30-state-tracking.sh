# shellcheck shell=bash
# ============================================================================
# lib/30-state-tracking.sh - State tracking and install history
# ============================================================================
#
# A durable audit trail outside terminal output:
#
#   ~/.workstation_setup/state.json    latest snapshot of every section's status
#
#   ~/.workstation_setup/history.jsonl append-only event log (script_start, section_start, section_end, script_exit)
#
# state_export_bundle packs the state dir into ~/Projects/workstation-state/
# so it can be committed or copied. Surfaced to the user through Section 34
# and menu option 8.
#
# FUNCTIONS
#
#   state_json_escape - Escape a string for JSON (uses python3 if present,
#       sed otherwise).
#   state_init - Create the state dirs/history file and record the
#       "script_start" event + first snapshot.
#   state_record_event - Append one JSON line (timestamp, run id, event,
#       section, result, duration) to history.jsonl.
#   state_write_snapshot - Rewrite state.json with every section's current
#       status and counts (written via a .tmp file).
#   state_export_bundle - Tar+gzip the whole state dir into STATE_EXPORT_DIR
#       for copying to another machine.
#
# Used by: lib/50-prechange-backup.sh, lib/60-section-runner.sh,
# lib/65-cli-and-traps.sh, sections/14-jdownloader.sh,
# sections/34-state-history.sh, ui/30-profiles.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- State Tracking / Install History (v56) ----------
# Purpose:
#   Keep a durable install history outside the live terminal output.
#   This gives you an audit trail showing which sections ran, when they ran,
#   whether they completed, and where the current status snapshot is stored.
# Files:
#   ~/.workstation_setup/state.json   - latest snapshot of section statuses
#   ~/.workstation_setup/history.jsonl - append-only event history
state_json_escape() {
  local value="${1:-}"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json,sys; print(json.dumps(sys.argv[1])[1:-1])' "$value"
  else
    printf '%s' "$value" | sed 's/\\/\\\\/g; s/"/\\"/g'
  fi
}

# Create the state dirs/history file and record the "script_start" event +
# first snapshot.
state_init() {
  mkdir -p "$STATE_DIR" "$STATE_EXPORT_DIR" 2>/dev/null || true
  touch "$HISTORY_FILE" 2>/dev/null || true
  fix_user_file_ownership "$STATE_DIR" 2>/dev/null || true
  fix_user_file_ownership "$HISTORY_FILE" 2>/dev/null || true
  state_record_event "script_start" "" "" "" "" "0"
  state_write_snapshot
}

# Append one JSON line (timestamp, run id, event, section, result, duration)
# to history.jsonl.
state_record_event() {
  local event="$1"
  local section_id="${2:-}"
  local label="${3:-}"
  local category="${4:-}"
  local result="${5:-}"
  local duration="${6:-0}"
  local ts esc_event esc_label esc_category esc_result esc_script esc_run
  ts="$(date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S%z')"
  esc_event="$(state_json_escape "$event")"
  esc_label="$(state_json_escape "$label")"
  esc_category="$(state_json_escape "$category")"
  esc_result="$(state_json_escape "$result")"
  esc_script="$(state_json_escape "$SCRIPT_NAME")"
  esc_run="$(state_json_escape "$RUN_ID")"
  mkdir -p "$STATE_DIR" 2>/dev/null || true
  printf '{"timestamp":"%s","run_id":"%s","script":"%s","event":"%s","section_id":"%s","label":"%s","category":"%s","result":"%s","duration_seconds":%s}\n' \
    "$ts" "$esc_run" "$esc_script" "$esc_event" "$section_id" "$esc_label" "$esc_category" "$esc_result" "${duration:-0}" >> "$HISTORY_FILE" 2>/dev/null || true
  fix_user_file_ownership "$HISTORY_FILE" 2>/dev/null || true
}

# Rewrite state.json with every section's current status and counts (written
# via a .tmp file).
state_write_snapshot() {
  mkdir -p "$STATE_DIR" 2>/dev/null || true
  local tmp="${STATE_FILE}.tmp"
  local now status_complete=0 status_failed=0 status_running=0 status_pending=0 sid status group category first=true
  now="$(date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S%z')"

  for sid in "${SECTION_IDS[@]}"; do
    status="${SECTION_STATUS[$sid]:-pending}"
    case "$status" in
      complete) status_complete=$((status_complete + 1)) ;;
      failed)   status_failed=$((status_failed + 1)) ;;
      running)  status_running=$((status_running + 1)) ;;
      *)        status_pending=$((status_pending + 1)) ;;
    esac
  done

  {
    printf '{\n'
    printf '  "script": "%s",\n' "$(state_json_escape "$SCRIPT_NAME")"
    printf '  "run_id": "%s",\n' "$(state_json_escape "$RUN_ID")"
    printf '  "generated_at": "%s",\n' "$now"
    printf '  "user": "%s",\n' "$(state_json_escape "$STARTING_USER")"
    printf '  "home": "%s",\n' "$(state_json_escape "$STARTING_HOME")"
    printf '  "os": "%s",\n' "$(state_json_escape "$OS_PRETTY_NAME")"
    printf '  "distro_family": "%s",\n' "$(state_json_escape "$DISTRO_FAMILY")"
    printf '  "summary": {"complete": %d, "failed": %d, "running": %d, "pending": %d},\n' "$status_complete" "$status_failed" "$status_running" "$status_pending"
    printf '  "files": {"log": "%s", "report": "%s", "history": "%s"},\n' "$(state_json_escape "$LOG_FILE")" "$(state_json_escape "$REPORT_FILE")" "$(state_json_escape "$HISTORY_FILE")"
    printf '  "sections": {\n'
    first=true
    for sid in "${SECTION_IDS[@]}"; do
      status="${SECTION_STATUS[$sid]:-pending}"
      group="${SECTION_GROUPS[$sid]:-unknown}"
      category="${GROUP_LABELS[$group]:-Misc}"
      if $first; then first=false; else printf ',\n'; fi
      printf '    "%s": {"label": "%s", "category": "%s", "group": "%s", "status": "%s"}' \
        "$sid" "$(state_json_escape "${SECTION_LABELS[$sid]:-}")" "$(state_json_escape "$category")" "$(state_json_escape "$group")" "$(state_json_escape "$status")"
    done
    printf '\n  }\n}\n'
  } > "$tmp" 2>/dev/null || return 0

  mv "$tmp" "$STATE_FILE" 2>/dev/null || true
  fix_user_file_ownership "$STATE_FILE" 2>/dev/null || true
}

# Tar+gzip the whole state dir into STATE_EXPORT_DIR for copying to another
# machine.
state_export_bundle() {
  local ts archive
  ts="$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$STATE_EXPORT_DIR" 2>/dev/null || true
  archive="${STATE_EXPORT_DIR}/workstation_state_${ts}.tar.gz"
  state_write_snapshot
  tar -czf "$archive" -C "$STATE_DIR" . 2>>"$LOG_FILE" && success "State bundle exported: $archive" || warn "Could not export state bundle"
  [[ -f "$archive" ]] && fix_user_file_ownership "$archive"
}
