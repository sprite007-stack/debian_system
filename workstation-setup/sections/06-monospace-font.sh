# shellcheck shell=bash
# ============================================================================
# sections/06-monospace-font.sh - Section 6 - Set Monospace Font
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 6   (legacy section ID 6)
# Entry point   : section_6_set_monospace_font()   registered in SECTION_FUNCS[6]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Finds the installed Meslo font family through fontconfig and sets it as
# the desktop monospace font (gsettings), then prints verification. Run
# Section 5 first. A terminal profile can override the system font - the
# section reminds you to check that.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 6 ----------
section_6_set_monospace_font() {
  show_section_header "Section 6 - Set Monospace Font"

  local chosen_font=""
  local fc_meslo=""
  local actual_font=""

  info "Detecting installed Meslo font family..."

  fc_meslo="$(run_as_user fc-list 2>/dev/null | grep -i "Meslo" || true)"

  if [[ -z "$fc_meslo" ]]; then
    warn "Meslo font family was not detected by fontconfig."
    warn "Run Section 5 first, then retry."
    record_failure "meslo-font-detect"
    return 1
  fi

  printf '%s\n' "$fc_meslo" >>"$LOG_FILE"

  if grep -Fqi "MesloLGS Nerd Font Mono" <<< "$fc_meslo"; then
    chosen_font="MesloLGS Nerd Font Mono 14"
  elif grep -Fqi "MesloLGS Nerd Font" <<< "$fc_meslo"; then
    chosen_font="MesloLGS Nerd Font 14"
  else
    chosen_font="$(printf '%s\n' "$fc_meslo" | head -n1 | sed 's/.*: \(.*\):.*/\1/' | awk -F, '{print $1 " 14"}')"
  fi

  info "Using detected monospace font: $chosen_font"

  if ! gsettings_key_exists org.gnome.desktop.interface monospace-font-name; then
    error "GNOME monospace-font-name key is not available"
    record_failure "gnome-monospace-key"
    return 1
  fi

  if ! run_as_user gsettings set org.gnome.desktop.interface monospace-font-name "$chosen_font" >>"$LOG_FILE" 2>&1; then
    error "Could not set org.gnome.desktop.interface::monospace-font-name"
    record_failure "gnome-monospace-font"
    return 1
  fi

  actual_font="$(get_gsetting_if_available org.gnome.desktop.interface monospace-font-name)"

  echo
  info "Verification:"
  echo "  GNOME monospace   : $actual_font"

  echo
  info "Installed Meslo-related fonts detected by fontconfig:"
  printf '%s\n' "$fc_meslo" | tee -a "$LOG_FILE"

  if [[ "$actual_font" == "'$chosen_font'" ]]; then
    success "Verified org.gnome.desktop.interface::monospace-font-name = $chosen_font"
  else
    error "Font setting did not stick. Expected '$chosen_font' but found $actual_font"
    record_failure "gnome-monospace-font-verify"
    warn "Your terminal profile may also have its own font override."
    return 1
  fi

  warn "If your terminal profile overrides the system font, set the terminal profile font manually."
}
