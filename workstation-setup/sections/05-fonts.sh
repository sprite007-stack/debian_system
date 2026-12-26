# shellcheck shell=bash
# ============================================================================
# sections/05-fonts.sh - Section 5 - Fonts Installation
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 5   (legacy section ID 5)
# Entry point   : section_5_install_fonts()   registered in SECTION_FUNCS[5]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Installs fonts: pre-accepts the Microsoft core-fonts EULA and installs
# ttf-mscorefonts-installer, then downloads and installs the Meslo Nerd Font
# (needed by Powerlevel10k). May need contrib/multiverse repos enabled.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: meslo-font (floating URL: review and approve once).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 5 ----------
section_5_install_fonts() {
  show_section_header "Section 5 - Fonts Installation"

  local zip_file="(downloaded archive)"   # real path is set by ws_fetch_verified
  local fonts_dir="/usr/local/share/fonts/MesloLGNerdFont"

  info "Pre-accepting Microsoft core fonts EULA for automated install..."
  if command_exists debconf-set-selections; then
    echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | sudo debconf-set-selections
    echo "ttf-mscorefonts-installer msttcorefonts/present-mscorefonts-eula note" | sudo debconf-set-selections
  fi

  if pkg_installed ttf-mscorefonts-installer; then
    success "Already installed: ttf-mscorefonts-installer"
  else
    info "Installing Microsoft core fonts..."
    if sudo DEBIAN_FRONTEND=noninteractive apt-get install -y ttf-mscorefonts-installer 2>&1 | tee -a "$LOG_FILE"; then
      success "Installed: ttf-mscorefonts-installer"
    else
      warn "Failed to install ttf-mscorefonts-installer. On some systems this requires contrib/multiverse repositories."
      record_failure "ttf-mscorefonts-installer"
    fi
  fi

  info "Installing Meslo Nerd Font..."
  # The URL lives in downloads.conf (id: meslo-font). It is a floating "latest"
  # URL, so it cannot be pinned: you review/approve the SHA-256 once, and a later
  # change is flagged. The archive is then handed to root via a root-owned copy.
  if ! ws_fetch_verified meslo-font; then
    record_failure "Meslo Nerd Font"
    return 1
  fi
  if [[ -n "$WS_FETCHED_FILE" ]]; then
    ws_stage_for_root "$WS_FETCHED_FILE" || {
      record_failure "Meslo Nerd Font"
      return 1
    }
    zip_file="$WS_STAGED_FILE"
  fi
  sudo_run "Create Meslo font directory" mkdir -p "$fonts_dir"
  sudo_run "Extract Meslo Nerd Font archive" unzip -o "$zip_file" -d "$fonts_dir"
  sudo_run "Refresh font cache" fc-cache -fv
  success "Fonts installation section completed."
}
