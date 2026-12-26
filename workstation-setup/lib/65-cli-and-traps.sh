# shellcheck shell=bash
# ============================================================================
# lib/65-cli-and-traps.sh - Command-line arguments, error traps and sudo check
# ============================================================================
#
# Startup/shutdown plumbing used only by main():
#
#   parse_args   --dry-run, --non-interactive (alias --yes), --allow-unverified-downloads, -h/--help
#
#   on_error_trap / on_exit_trap   ERR and EXIT trap handlers (trace file, exit event, final snapshot)
#
#   require_sudo   one "sudo -v" at start; every later "sudo" relies on that cached credential
#
# FUNCTIONS
#
#   parse_args - Handle --dry-run, --non-interactive/--yes and -h/--help
#       (unknown arguments are warned about and ignored).
#   on_error_trap - ERR trap handler: appends exit code, line number and
#       failing command to TRACE_FILE.
#   on_exit_trap - EXIT trap handler: logs clean/failed exit, records the
#       exit event and writes a final state snapshot.
#   require_sudo - Validate sudo credentials once at startup (sudo -v); exit
#       if authentication fails.
#
# Used by: sections/33-ageless-linux.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only, except the hardened download code) ----


# Handle --dry-run, --non-interactive/--yes and -h/--help (unknown arguments
# are warned about and ignored).
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN=true
        ;;
      --non-interactive|--yes)
        NON_INTERACTIVE=true
        ;;
      --allow-unverified-downloads)
        ALLOW_UNVERIFIED_DOWNLOADS=true
        ;;
      -h|--help)
        cat <<EOF
Usage: $SCRIPT_NAME [--dry-run] [--non-interactive] [--allow-unverified-downloads]

  --dry-run          Show commands that would run for config-changing steps
  --non-interactive  Use default answers for prompts and skip pause prompts
  --allow-unverified-downloads
                     Accept downloads that have no pin in downloads.conf and were
                     never approved (otherwise --non-interactive refuses them)
EOF
        exit 0
        ;;
      *)
        warn "Ignoring unknown argument: $1"
        ;;
    esac
    shift
  done
}

# ERR trap handler: appends exit code, line number and failing command to
# TRACE_FILE.
on_error_trap() {
  local exit_code="$1"
  local line_no="$2"
  local cmd="${3:-<unknown>}"
  printf '%s [TRACE] exit=%s line=%s cmd=%s
' "$(date '+%F %T')" "$exit_code" "$line_no" "$cmd" >> "$TRACE_FILE"
}

# EXIT trap handler: logs clean/failed exit, records the exit event and
# writes a final state snapshot.
on_exit_trap() {
  local exit_code="$?"
  if [[ "$exit_code" -eq 0 ]]; then
    log "INFO" "Script exited cleanly."
  else
    log "ERROR" "Script exited with code $exit_code. Review $LOG_FILE and $TRACE_FILE."
  fi
  state_record_event "script_exit" "" "" "" "$exit_code" "0" 2>/dev/null || true
  state_write_snapshot 2>/dev/null || true
  ws_cleanup_tmp 2>/dev/null || true
}

# ---------- Core Helpers ----------
# Validate sudo credentials once at startup (sudo -v); exit if
# authentication fails.
require_sudo() {
  if ! sudo -v; then
    error "Sudo authentication failed."
    exit 1
  fi
}
