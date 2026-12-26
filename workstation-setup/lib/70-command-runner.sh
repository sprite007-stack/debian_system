# shellcheck shell=bash
# ============================================================================
# lib/70-command-runner.sh - Command execution helpers (dry-run aware)
# ============================================================================
#
# The engine that runs shell commands. run_step does the real work (apt-lock
# wait, dry-run preview, sudo, live vs logged output, OK/ERROR message) and
# run_cmd / sudo_run / run_cmd_live / sudo_run_live are thin wrappers.
# run_as_user and run_as_user_shell run something as the REAL user with HOME
# and the D-Bus session variables set, which is required for gsettings and
# desktop apps when the script itself runs under sudo.
#
# DRY_RUN support lives here: in dry-run mode commands are printed, never
# executed.
#
# FUNCTIONS
#
#   run_or_preview - Run a command, or in dry-run mode only print/log it.
#   run_as_user - Run a command as STARTING_USER (not root) with HOME, USER
#       and the desktop D-Bus session variables set.
#   run_as_user_shell - Same as run_as_user but runs a string through "bash
#       -lc" (login shell).
#   log_dry_run_command - Format a command with printf %q and log it as a
#       [DRY-RUN CMD] line.
#   run_step - Core command runner: waits for apt locks, honors DRY_RUN,
#       optionally uses sudo and shows live output, logs to LOG_FILE, prints
#       OK/ERROR. All run_cmd/sudo_run wrappers call this.
#   run_cmd - run_step wrapper: normal user, output only to the log.
#   sudo_run - run_step wrapper: with sudo, output only to the log.
#   run_cmd_live - run_step wrapper: normal user, output shown live and
#       logged.
#   sudo_run_live - run_step wrapper: with sudo, output shown live and
#       logged (used for apt operations).
#
# Used by: nearly every module (29 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Run a command, or in dry-run mode only print/log it.
run_or_preview() {
  local desc="$1"
  shift

  if $DRY_RUN; then
    info "[DRY-RUN] $desc"
    printf '[DRY-RUN CMD] %q ' "$@" | tee -a "$LOG_FILE" >/dev/null
    echo | tee -a "$LOG_FILE" >/dev/null
    return 0
  fi

  "$@"
}

# Run a command as STARTING_USER (not root) with HOME, USER and the desktop
# D-Bus session variables set.
run_as_user() {
  local uid
  uid="$(id -u "$STARTING_USER")"
  sudo -u "$STARTING_USER" \
    env \
      HOME="$STARTING_HOME" \
      USER="$STARTING_USER" \
      LOGNAME="$STARTING_USER" \
      XDG_RUNTIME_DIR="/run/user/$uid" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
    "$@"
}

# Same as run_as_user but runs a string through "bash -lc" (login shell).
run_as_user_shell() {
  local uid
  uid="$(id -u "$STARTING_USER")"
  sudo -u "$STARTING_USER" \
    env \
      HOME="$STARTING_HOME" \
      USER="$STARTING_USER" \
      LOGNAME="$STARTING_USER" \
      XDG_RUNTIME_DIR="/run/user/$uid" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
    bash -lc "$*"
}

# Format a command with printf %q and log it as a [DRY-RUN CMD] line.
log_dry_run_command() {
  local prefix="$1"
  shift
  printf '%s' "$prefix" | tee -a "$LOG_FILE" >/dev/null
  printf '%q ' "$@" | tee -a "$LOG_FILE" >/dev/null
  echo | tee -a "$LOG_FILE" >/dev/null
}

# Core command runner: waits for apt locks, honors DRY_RUN, optionally uses
# sudo and shows live output, logs to LOG_FILE, prints OK/ERROR. All
# run_cmd/sudo_run wrappers call this.
run_step() {
  local desc="$1"
  local use_sudo="${2:-false}"
  local live_output="${3:-false}"
  shift 3

  if [[ $# -eq 0 ]]; then
    error "run_step called without a command for: $desc"
    return 1
  fi

  if [[ "$use_sudo" == "true" ]]; then
    case "$1" in
      apt|apt-get|nala|dpkg)
        wait_for_apt_lock || return 1
        ;;
    esac
  fi

  info "$desc"
  [[ "$live_output" == "true" ]] && echo "------------------------------------------------------------"

  if $DRY_RUN; then
    info "[DRY-RUN] Skipping execution for: $desc"
    if [[ "$use_sudo" == "true" ]]; then
      log_dry_run_command '[DRY-RUN CMD] sudo ' "$@"
    else
      log_dry_run_command '[DRY-RUN CMD] ' "$@"
    fi
    [[ "$live_output" == "true" ]] && echo "------------------------------------------------------------"
    success "$desc"
    return 0
  fi

  local -a cmd=("$@")
  local rc=0

  if [[ "$live_output" == "true" ]]; then
    if [[ "$use_sudo" == "true" ]]; then
      sudo DEBIAN_FRONTEND=noninteractive "${cmd[@]}" 2>&1 | tee -a "$LOG_FILE"
      rc=${PIPESTATUS[0]}
    else
      "${cmd[@]}" 2>&1 | tee -a "$LOG_FILE"
      rc=${PIPESTATUS[0]}
    fi
    echo "------------------------------------------------------------"
  else
    if [[ "$use_sudo" == "true" ]]; then
      sudo DEBIAN_FRONTEND=noninteractive "${cmd[@]}" >>"$LOG_FILE" 2>&1
      rc=$?
    else
      "${cmd[@]}" >>"$LOG_FILE" 2>&1
      rc=$?
    fi
  fi

  if (( rc == 0 )); then
    success "$desc"
    return 0
  fi

  error "$desc"
  return 1
}

# run_step wrapper: normal user, output only to the log.
run_cmd() {
  local desc="$1"
  shift
  run_step "$desc" false false "$@"
}

# run_step wrapper: with sudo, output only to the log.
sudo_run() {
  local desc="$1"
  shift
  run_step "$desc" true false "$@"
}

# run_step wrapper: normal user, output shown live and logged.
run_cmd_live() {
  local desc="$1"
  shift
  run_step "$desc" false true "$@"
}

# run_step wrapper: with sudo, output shown live and logged (used for apt
# operations).
sudo_run_live() {
  local desc="$1"
  shift
  run_step "$desc" true true "$@"
}
