# shellcheck shell=bash
# ============================================================================
# sections/11-nemo-preferences.sh - Section 11 - Nemo File Manager Preferences
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 11   (legacy section ID 11)
# Entry point   : section_11_nemo_preferences()   registered in SECTION_FUNCS[11]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Nemo (Cinnamon file manager) preferences via gsettings, discovering which
# keys exist first and reporting applied/skipped keys. Intentionally
# Nemo-only: on Nautilus systems (Ubuntu/Zorin) the section exits safely.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 11 ----------
section_11_nemo_preferences() {
  show_section_header "Section 11 - Nemo File Manager Preferences"

  detect_desktop_environment
  info "Detected desktop/file manager: $DESKTOP_ENVIRONMENT / $FILE_MANAGER"
  # v45 note: this section is intentionally Nemo-only. On Zorin/Ubuntu
  # systems that use Nautilus, the section exits safely instead of applying
  # Cinnamon/Nemo keys that do not exist.
  if ! nemo_available; then
    warn "Nemo is not installed on this system. Skipping Nemo preferences."
    return 0
  fi

  info "Discovering supported Nemo settings on this build..."
  info "Only valid and writable keys will be applied."

  local settings=(
    "org.nemo.preferences|default-folder-viewer|'list-view'"
    "org.nemo.preferences|click-policy|'double'"
    "org.nemo.preferences|executable-text-activation|'display'"
    "org.nemo.window-state|start-with-toolbar|true"
    "org.nemo.window-state|start-with-sidebar|true"
    "org.nemo.window-state|start-with-status-bar|true"
    "org.nemo.preferences|show-full-path-titles|true"
    "org.nemo.preferences|show-location-entry|true"
    "org.nemo.preferences|show-open-in-terminal-toolbar|true"
    "org.nemo.preferences|show-new-folder-toolbar|true"
    "org.nemo.preferences|show-search-icon-toolbar|true"
    "org.nemo.preferences|show-icon-view|true"
    "org.nemo.preferences|show-list-view|true"
    "org.nemo.preferences|show-open-in-new-tab|true"
    "org.nemo.preferences|show-open-in-new-window|true"
    "org.nemo.preferences|show-open-in-terminal|true"
    "org.nemo.preferences|show-edit-icon-toolbar|true"
    "org.nemo.preferences|show-home-icon-toolbar|true"
    "org.nemo.preferences|show-computer-icon-toolbar|true"
    "org.nemo.preferences|show-up-icon-toolbar|true"
    "org.nemo.preferences|show-reload-icon-toolbar|true"
    "org.nemo.preferences|show-back-icon-toolbar|true"
    "org.nemo.preferences|show-forward-icon-toolbar|true"
    "org.nemo.preferences|show-hidden-files|true"
    "org.nemo.preferences|sort-directories-first|true"
  )

  local entry schema key value
  local applied_count=0
  local skipped_count=0
  local skipped_keys=()

  for entry in "${settings[@]}"; do
    IFS='|' read -r schema key value <<< "$entry"

    if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
      set_gsetting_if_supported "$schema" "$key" "$value"
      ((applied_count++))
    else
      skipped_keys+=("$schema::$key")
      ((skipped_count++))
    fi
  done

  echo
  info "Verification:"
  echo "  default-folder-viewer: $(get_gsetting_if_available org.nemo.preferences default-folder-viewer)"
  echo "  click-policy         : $(get_gsetting_if_available org.nemo.preferences click-policy)"
  echo "  executable-text-act. : $(get_gsetting_if_available org.nemo.preferences executable-text-activation)"
  echo "  show-location-entry  : $(get_gsetting_if_available org.nemo.preferences show-location-entry)"
  echo "  show-hidden-files    : $(get_gsetting_if_available org.nemo.preferences show-hidden-files)"
  echo "  sort-directories-first: $(get_gsetting_if_available org.nemo.preferences sort-directories-first)"
  echo "  start-with-toolbar   : $(get_gsetting_if_available org.nemo.window-state start-with-toolbar)"

  echo
  info "Section 11 summary:"
  echo "  Applied settings : $applied_count"
  echo "  Skipped settings : $skipped_count"
  section_result_summary "Section 11" "0" "0" "$skipped_count"

  if ((${#skipped_keys[@]} > 0)); then
    info "Skipped Nemo keys (${#skipped_keys[@]}):"
    printf '  - %s
' "${skipped_keys[@]}"
  fi

  run_as_user_shell "nemo -q >/dev/null 2>&1 || true"
  success "Nemo preferences section completed."
}
