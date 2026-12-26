# shellcheck shell=bash
# ============================================================================
# lib/90-gsettings.sh - Desktop settings (gsettings) helpers
# ============================================================================
#
# Defensive gsettings wrappers. Cinnamon, GNOME and Zorin have different
# schemas, so sections never assume a key exists: set_gsetting_if_supported
# checks that the key exists and is writable and otherwise skips quietly.
# All calls run as the real user through run_as_user.
#
# FUNCTIONS
#
#   gsettings_key_exists - True if a gsettings schema has the given key.
#   gsettings_key_writable - True if that gsettings key can be written.
#   set_gsetting_if_supported - gsettings set, but skip quietly when the key
#       does not exist or is not writable on this desktop.
#   get_gsetting_if_available - gsettings get that returns
#       <unavailable>/<read-failed> instead of failing.
#
# Used by: sections/06-monospace-font.sh, sections/09-date-time-privacy.sh,
# sections/11-nemo-preferences.sh, sections/31-desktop-environment.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- GSettings Helpers ----------
# True if a gsettings schema has the given key.
gsettings_key_exists() {
  local schema="$1"
  local key="$2"
  run_as_user gsettings list-keys "$schema" 2>/dev/null | grep -Fxq "$key"
}

# True if that gsettings key can be written.
gsettings_key_writable() {
  local schema="$1"
  local key="$2"
  run_as_user gsettings writable "$schema" "$key" 2>/dev/null | grep -Fxq true
}

# gsettings set, but skip quietly when the key does not exist or is not
# writable on this desktop.
set_gsetting_if_supported() {
  local schema="$1"
  local key="$2"
  local value="$3"

  if ! gsettings_key_exists "$schema" "$key"; then
    info "Skipping unsupported gsettings key: $schema::$key"
    return 0
  fi

  if ! gsettings_key_writable "$schema" "$key"; then
    info "Skipping non-writable gsettings key: $schema::$key"
    return 0
  fi

  if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
    success "Set $schema::$key to $value"
  else
    warn "Could not set $schema::$key"
  fi
}

# gsettings get that returns <unavailable>/<read-failed> instead of failing.
get_gsetting_if_available() {
  local schema="$1"
  local key="$2"

  if gsettings_key_exists "$schema" "$key"; then
    run_as_user gsettings get "$schema" "$key" 2>/dev/null || echo "<read-failed>"
  else
    echo "<unavailable>"
  fi
}
