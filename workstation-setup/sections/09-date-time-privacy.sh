# shellcheck shell=bash
# ============================================================================
# sections/09-date-time-privacy.sh - Section 9 - Date/Time and Privacy Preferences
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 9   (legacy section ID 9)
# Entry point   : section_9_date_time()   registered in SECTION_FUNCS[9]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Applies date/time and privacy preferences through gsettings on
# Cinnamon/GNOME. It discovers which schema keys exist and only applies
# those that are valid and writable. Optionally disables "remember recently
# accessed files" and clears the recent-files history
# (~/.local/share/recently-used.xbel).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 9 ----------
section_9_date_time() {
  show_section_header "Section 9 - Date/Time and Privacy Preferences"

  info "Discovering supported Cinnamon/GNOME date, time, and privacy settings..."
  info "Only valid and writable keys will be applied."

  local settings=(
    "org.cinnamon.desktop.interface|clock-use-24h|true"
    "org.cinnamon.desktop.interface|clock-show-date|true"
    "org.cinnamon.desktop.calendar|first-day-of-week|'sunday'"
    "org.gnome.desktop.interface|clock-format|'24h'"
    "org.gnome.desktop.interface|clock-show-date|true"
  )

  local entry schema key value
  local applied_count=0
  local skipped_count=0
  local privacy_applied=0
  local privacy_skipped=0

  for entry in "${settings[@]}"; do
    IFS='|' read -r schema key value <<< "$entry"

    if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
      if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
        success "Set $schema::$key to $value"
        ((applied_count++))
      else
        warn "Could not set $schema::$key"
      fi
    else
      info "Skipping unsupported or non-writable key: $schema::$key"
      ((skipped_count++))
    fi
  done

  echo
  info "Privacy option: disable remembering recently accessed files."
  if confirm "Disable 'Remember recently accessed files' for this user?" "Y"; then
    local privacy_settings=(
      "org.cinnamon.desktop.privacy|remember-recent-files|false"
      "org.gnome.desktop.privacy|remember-recent-files|false"
    )

    for entry in "${privacy_settings[@]}"; do
      IFS='|' read -r schema key value <<< "$entry"

      if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
        if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
          success "Set $schema::$key to $value"
          ((privacy_applied++))
        else
          warn "Could not set $schema::$key"
        fi
      else
        info "Skipping unsupported or non-writable privacy key: $schema::$key"
        ((privacy_skipped++))
      fi
    done

    if [[ -f "${STARTING_HOME}/.local/share/recently-used.xbel" ]]; then
      if confirm "Clear the existing recent files history now?" "Y"; then
        if run_as_user truncate -s 0 "${STARTING_HOME}/.local/share/recently-used.xbel" >>"$LOG_FILE" 2>&1; then
          success "Cleared recent files history: ${STARTING_HOME}/.local/share/recently-used.xbel"
        else
          warn "Could not clear ${STARTING_HOME}/.local/share/recently-used.xbel"
          record_failure "recent-files-history-clear"
        fi
      else
        warn "Existing recent files history was left in place. New recent file tracking should still be disabled."
      fi
    else
      info "No existing recent files history file found at ${STARTING_HOME}/.local/share/recently-used.xbel"
    fi
  else
    warn "Leaving 'Remember recently accessed files' unchanged."
  fi

  echo
  info "Verification:"
  echo "  Cinnamon 24h               : $(get_gsetting_if_available org.cinnamon.desktop.interface clock-use-24h)"
  echo "  Cinnamon show date         : $(get_gsetting_if_available org.cinnamon.desktop.interface clock-show-date)"
  echo "  First day of week          : $(get_gsetting_if_available org.cinnamon.desktop.calendar first-day-of-week)"
  echo "  GNOME clock format         : $(get_gsetting_if_available org.gnome.desktop.interface clock-format)"
  echo "  GNOME show date            : $(get_gsetting_if_available org.gnome.desktop.interface clock-show-date)"
  echo "  Cinnamon recent files      : $(get_gsetting_if_available org.cinnamon.desktop.privacy remember-recent-files)"
  echo "  GNOME recent files         : $(get_gsetting_if_available org.gnome.desktop.privacy remember-recent-files)"

  echo
  info "Section 9 summary:"
  echo "  Applied date/time settings : $applied_count"
  echo "  Skipped date/time settings : $skipped_count"
  echo "  Applied privacy settings   : $privacy_applied"
  echo "  Skipped privacy settings   : $privacy_skipped"

  success "Date/time and privacy preferences section completed."
}
