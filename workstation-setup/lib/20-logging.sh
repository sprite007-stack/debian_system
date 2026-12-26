# shellcheck shell=bash
# ============================================================================
# lib/20-logging.sh - Logging and failure bookkeeping
# ============================================================================
#
# Logging to the console and to LOG_FILE, plus the lists of failed items.
#
# At load time this module creates the log/trace files and EMPTIES the three
# failure lists (FAILED_FILE, REQUIRED_FAILED_FILE, OPTIONAL_FAILED_FILE),
# so failure lists always describe the current run only.
#
# Pattern used everywhere: info/success/warn/error for messages;
# record_failure <item> (required) or record_optional_failure <item> when
# something did not install.
#
# FUNCTIONS
#
#   log - Append a timestamped "[LEVEL] message" line to LOG_FILE (no
#       console output).
#   info - Log + print a blue [INFO] line.
#   success - Log + print a green [OK] line.
#   warn - Log + print a yellow [WARN] line.
#   error - Log + print a red [ERROR] line.
#   record_failure - Add an item to the failed-items files; severity is
#       "required" (default) or "optional".
#   record_optional_failure - Shortcut for record_failure <item> optional.
#
# Used by: nearly every module (58 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). This module also runs statements at load time (see above).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


mkdir -p "$(dirname "$LOG_FILE")"
touch "$LOG_FILE"
touch "$TRACE_FILE"
: > "$FAILED_FILE"
: > "$REQUIRED_FAILED_FILE"
: > "$OPTIONAL_FAILED_FILE"

# ---------- Logging ----------
# Append a timestamped "[LEVEL] message" line to LOG_FILE (no console
# output).
log() {
  local level="$1"
  shift
  local msg="$*"
  printf '%s [%s] %s\n' "$(date '+%F %T')" "$level" "$msg" | tee -a "$LOG_FILE" >/dev/null
}

# Log + print a blue [INFO] line.
info()    { log "INFO" "$*";  printf "${BLUE}[INFO]${NC} %s\n" "$*"; }
# Log + print a green [OK] line.
success() { log "OK" "$*";    printf "${GREEN}[OK]${NC} %s\n" "$*"; }
# Log + print a yellow [WARN] line.
warn()    { log "WARN" "$*";  printf "${YELLOW}[WARN]${NC} %s\n" "$*"; }
# Log + print a red [ERROR] line.
error()   { log "ERROR" "$*"; printf "${RED}[ERROR]${NC} %s\n" "$*"; }

# Add an item to the failed-items files; severity is "required" (default) or
# "optional".
record_failure() {
  local item="$1"
  local severity="${2:-required}"
  echo "$item" >> "$FAILED_FILE"

  if [[ "$severity" == "optional" ]]; then
    echo "$item" >> "$OPTIONAL_FAILED_FILE"
  else
    echo "$item" >> "$REQUIRED_FAILED_FILE"
  fi
}

# Shortcut for record_failure <item> optional.
record_optional_failure() {
  local item="$1"
  record_failure "$item" "optional"
}
