# shellcheck shell=bash
# ============================================================================
# sections/12-nemo-enhancements.sh - Section 12 - Nemo Enhancements
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 12   (legacy section ID 12)
# Entry point   : section_12_nemo_enhancements()   registered in SECTION_FUNCS[12]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Installs Nemo enhancement dependencies, optionally the nemo-mediainfo-tab
# extension (pinned .deb from GitHub), and offers to restart Nemo ("nemo
# -q"). Skips cleanly when Nemo is not installed.
#
# FUNCTIONS
#
#   install_nemo_mediainfo_tab - Download (via downloads.conf) the nemo-mediainfo-tab .deb
#       from GitHub and install it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: nemo-mediainfo-tab (fixed release; pin it with tools/update-pins.sh).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 12 ----------
# Download (via downloads.conf) the nemo-mediainfo-tab .deb from GitHub and install it.
install_nemo_mediainfo_tab() {
  local tmp_deb

  info "Downloading nemo-mediainfo-tab..."
  # URL and (optional) SHA-256 pin: downloads.conf, id nemo-mediainfo-tab.
  if ! ws_fetch_verified nemo-mediainfo-tab; then
    warn "Download/verification failed for nemo-mediainfo-tab"
    record_failure "nemo-mediainfo-tab-download"
    return 1
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would install the verified nemo-mediainfo-tab package with dpkg"
    return 0
  fi
  if ! ws_stage_for_root "$WS_FETCHED_FILE"; then
    record_failure "nemo-mediainfo-tab-download"
    return 1
  fi
  tmp_deb="$WS_STAGED_FILE"

  info "Installing nemo-mediainfo-tab package..."
  if sudo dpkg -i "$tmp_deb" >>"$LOG_FILE" 2>&1; then
    success "Installed nemo-mediainfo-tab package"
  else
    warn "dpkg reported dependency issues, attempting repair..."
    pkg_fix_broken
    if sudo dpkg -i "$tmp_deb" >>"$LOG_FILE" 2>&1; then
      success "Installed nemo-mediainfo-tab package after dependency repair"
    else
      warn "nemo-mediainfo-tab did not finish installing cleanly"
      record_failure "nemo-mediainfo-tab-install"
      return 1
    fi
  fi

  if dpkg -s nemo-mediainfo-tab >/dev/null 2>&1; then
    success "nemo-mediainfo-tab is installed"
  else
    warn "nemo-mediainfo-tab package is not detected as installed"
    record_failure "nemo-mediainfo-tab-install-verify"
    return 1
  fi

  return 0
}

section_12_nemo_enhancements() {
  show_section_header "Section 12 - Nemo Enhancements"

  if ! nemo_available; then
    warn "Nemo is not installed on this system. Skipping Nemo enhancements."
    return 0
  fi

  local nemo_enhancement_pkgs=(
    nemo-media-columns
    libmediainfo0v5
    libmms0
    libtinyxml2-11
    libzen0t64
    python3-mediainfodll
    python3-pymediainfo
    python3-pypdf
    python3-stopit
    gir1.2-gexiv2-0.10
  )

  info "Installing Nemo enhancement dependencies..."
  if ! pkg_install "${nemo_enhancement_pkgs[@]}"; then
    warn "Some Nemo enhancement dependencies failed to install."
    record_failure "nemo-enhancement-dependencies"
  else
    success "Installed Nemo enhancement dependencies"
  fi

  if confirm "Install Nemo MediaInfo tab enhancement?" "Y"; then
    if install_nemo_mediainfo_tab; then
      success "Nemo enhancement installation complete."
    else
      warn "Nemo enhancement section completed with warnings."
    fi
  else
    warn "Skipped nemo-mediainfo-tab installation."
    success "Nemo enhancement installation complete."
  fi

  echo
  if pgrep -x nemo >/dev/null 2>&1; then
    if confirm "Restart Nemo now to apply enhancements?" "Y"; then
      info "Restarting Nemo..."
      if run_as_user nemo -q >>"$LOG_FILE" 2>&1; then
        success "Nemo restarted successfully"
      else
        warn "Failed to restart Nemo automatically"
        warn "You can restart manually with: nemo -q"
        record_failure "nemo-restart"
      fi
    else
      warn "Skipping Nemo restart."
      warn "Run 'nemo -q' manually to apply changes."
    fi
  else
    info "Nemo is not currently running — no restart needed."
  fi
}
