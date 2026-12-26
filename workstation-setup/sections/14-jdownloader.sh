# shellcheck shell=bash
# ============================================================================
# sections/14-jdownloader.sh - Section 14 - JDownloader
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 15   (legacy section ID 14)
# Entry point   : section_14_jdownloader()   registered in SECTION_FUNCS[14]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# Installs JDownloader either from Flathub or with the official no-JRE
# installer into ~/JDownloader (Java is installed first if needed). Creates
# a desktop launcher for the official install. The profile variable
# JD_INSTALL_MODE (flatpak|official) can pre-select the method. Warns when
# running as root because desktop apps should be installed for the normal
# user.
#
# FUNCTIONS
#
#   ensure_jdownloader_java - Make sure a Java runtime exists (installs
#       JAVA_PKG) for the official installer.
#   install_jdownloader_flatpak_method - Install JDownloader from Flathub.
#   create_jdownloader_desktop_launcher - Write
#       ~/.local/share/applications/jdownloader.desktop for the official
#       install.
#   install_jdownloader_official_method - Download and run the official
#       no-JRE installer into ~/JDownloader.
#   choose_jdownloader_install_method - Pick flatpak vs official
#       (JD_INSTALL_MODE override, otherwise ask).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: jdownloader-flatpakref and jdownloader-installer (review and approve once); a local installer in Downloads is copied to the private temp dir and its SHA-256 is logged.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- JDownloader Helpers (v61) ----------
# These helpers support two JDownloader install styles:
#   1) Flatpak: safest and easiest for most desktops.
#   2) Official no-JRE installer: better for power users who want the classic
#      JDownloader installation under ~/JDownloader with fewer sandbox limits.
# The official installer requires Java, so we verify/install Java first.
# Make sure a Java runtime exists (installs JAVA_PKG) for the official
# installer.
ensure_jdownloader_java() {
  if command_exists java; then
    success "Java runtime detected: $(java -version 2>&1 | head -n1)"
    return 0
  fi

  info "Java runtime not detected. Installing ${JAVA_PKG:-default-jre} for JDownloader..."
  if pkg_install "${JAVA_PKG:-default-jre}"; then
    success "Installed Java runtime for JDownloader"
    return 0
  fi

  warn "Primary Java package failed. Trying default-jre fallback..."
  pkg_install default-jre
}

# Install JDownloader from Flathub.
install_jdownloader_flatpak_method() {
  local app_id="org.jdownloader.JDownloader"

  if ! ensure_flatpak_flathub; then
    error "Flatpak/Flathub setup failed; cannot install JDownloader via Flatpak."
    record_failure "jdownloader-flatpak-setup"
    return 1
  fi

  if flatpak_app_installed "$app_id"; then
    success "JDownloader is already installed via Flatpak"
  else
    info "Installing JDownloader from Flathub..."
    if sudo flatpak install --system -y flathub "$app_id" >>"$LOG_FILE" 2>&1; then
      success "Installed JDownloader via Flatpak"
    else
      warn "Flatpak install from Flathub failed. Trying .flatpakref fallback..."
      # URL in downloads.conf (id: jdownloader-flatpakref). The file is small, so
      # the review shows its full content before you approve it.
      if ws_fetch_verified jdownloader-flatpakref; then
        if $DRY_RUN; then
          info "[DRY-RUN] Would install JDownloader from the verified .flatpakref"
        elif ws_stage_for_root "$WS_FETCHED_FILE"; then
          if sudo flatpak install --system -y "$WS_STAGED_FILE" >>"$LOG_FILE" 2>&1; then
            success "Installed JDownloader from .flatpakref"
          else
            error "Failed to install JDownloader from .flatpakref"
            record_failure "jdownloader-flatpakref-install"
            return 1
          fi
        else
          record_failure "jdownloader-flatpakref-download"
          return 1
        fi
      else
        error "Failed to download/verify JDownloader .flatpakref file"
        record_failure "jdownloader-flatpakref-download"
        return 1
      fi
    fi
  fi

  if sudo flatpak info --system "$app_id" >/dev/null 2>&1; then
    success "Verified JDownloader Flatpak installation"
    state_record_event "jdownloader_install" "14" "JDownloader" "Applications and Productivity" "flatpak" "0" 2>/dev/null || true
    return 0
  fi

  error "JDownloader Flatpak installation could not be verified"
  record_failure "jdownloader-verify"
  return 1
}

# Write ~/.local/share/applications/jdownloader.desktop for the official
# install.
create_jdownloader_desktop_launcher() {
  local jd_dir="$1"
  local launcher_dir="${STARTING_HOME}/.local/share/applications"
  local desktop_file="${launcher_dir}/jdownloader.desktop"
  local exec_cmd="${jd_dir}/JDownloader2"

  run_as_user mkdir -p "$launcher_dir" >>"$LOG_FILE" 2>&1 || true

  # Some official installer builds create JDownloader2; others primarily use
  # JDownloader.jar. Prefer the native launcher if present and fallback to Java.
  if [[ ! -x "$exec_cmd" && -f "${jd_dir}/JDownloader.jar" ]]; then
    exec_cmd="java -jar ${jd_dir}/JDownloader.jar"
  fi

  if run_as_user bash -c 'cat > "$1" <<EOF
[Desktop Entry]
Name=JDownloader
Comment=JDownloader Download Manager
Exec=$2
Icon=jdownloader
Terminal=false
Type=Application
Categories=Network;FileTransfer;
StartupNotify=true
EOF' _ "$desktop_file" "$exec_cmd" >>"$LOG_FILE" 2>&1; then
    run_as_user chmod 0644 "$desktop_file" >>"$LOG_FILE" 2>&1 || true
    success "Created desktop launcher: $desktop_file"
  else
    warn "Could not create JDownloader desktop launcher"
    record_optional_failure "jdownloader-desktop-launcher"
  fi
}

# Download and run the official no-JRE installer into ~/JDownloader.
install_jdownloader_official_method() {
  local jd_dir="${STARTING_HOME}/JDownloader"
  local local_installer="${DOWNLOAD_DIR}/JDownloader2Setup_unix_nojre.sh"
  local installer=""

  ensure_jdownloader_java || {
    error "Java is required for the official JDownloader installer."
    record_failure "jdownloader-java"
    return 1
  }

  ensure_dir "$DOWNLOAD_DIR"

  if [[ -s "$local_installer" ]]; then
    # A copy you downloaded yourself: it is used as-is (you chose it), but it is
    # copied into the private temp dir first, its SHA-256 is logged, and a file
    # that other users can modify is called out.
    info "Using local installer: $local_installer"
    if $DRY_RUN; then
      info "[DRY-RUN] Would run the local installer as ${STARTING_USER}"
      return 0
    fi
    ws_tmpdir_init || return 1
    installer="${WS_TMP_DIR}/JDownloader2Setup_unix_nojre.sh"
    cp -- "$local_installer" "$installer" || return 1
    info "Local installer SHA-256: $(ws_sha256 "$installer")"
    if [[ -n "$(find "$local_installer" -maxdepth 0 -perm /022 2>/dev/null)" ]]; then
      warn "The local installer is writable by group/others; make sure nobody else could have changed it."
    fi
  else
    info "Downloading official JDownloader no-JRE installer..."
    # URL in downloads.conf (id: jdownloader-installer): approve its SHA-256 once.
    if ! ws_fetch_verified jdownloader-installer; then
      error "Failed to download/verify JDownloader official installer"
      record_failure "jdownloader-official-download"
      return 1
    fi
    if $DRY_RUN; then
      info "[DRY-RUN] Would run the verified installer as ${STARTING_USER}"
      return 0
    fi
    installer="$WS_FETCHED_FILE"
  fi

  chmod +x "$installer"
  run_as_user mkdir -p "$jd_dir" >>"$LOG_FILE" 2>&1 || true

  info "Running official JDownloader installer into: $jd_dir"
  warn "The installer may still open an interactive wizard depending on the current upstream installer behavior."

  if run_as_user bash "$installer" -q -dir "$jd_dir" >>"$LOG_FILE" 2>&1; then
    success "Official JDownloader installer completed in quiet mode"
  else
    warn "Quiet install did not complete. Starting interactive installer as ${STARTING_USER}."
    if ! run_as_user bash "$installer" >>"$LOG_FILE" 2>&1; then
      error "Official JDownloader installer failed"
      record_failure "jdownloader-official-install"
      return 1
    fi
  fi

  if [[ -d "$jd_dir" ]]; then
    fix_user_file_ownership "$jd_dir"
    create_jdownloader_desktop_launcher "$jd_dir"
    success "JDownloader official install path: $jd_dir"
    state_record_event "jdownloader_install" "14" "JDownloader" "Applications and Productivity" "official:${jd_dir}" "0" 2>/dev/null || true
  else
    warn "JDownloader install directory was not found after installer run: $jd_dir"
    record_failure "jdownloader-official-verify"
    return 1
  fi

  if confirm "Create JDownloader autostart entry for ${STARTING_USER}?" "N"; then
    local autostart_dir="${STARTING_HOME}/.config/autostart"
    run_as_user mkdir -p "$autostart_dir" >>"$LOG_FILE" 2>&1 || true
    if run_as_user cp "${STARTING_HOME}/.local/share/applications/jdownloader.desktop" "${autostart_dir}/jdownloader.desktop" >>"$LOG_FILE" 2>&1; then
      success "Created JDownloader autostart entry"
    else
      warn "Could not create JDownloader autostart entry"
      record_optional_failure "jdownloader-autostart"
    fi
  fi

  return 0
}

# Pick flatpak vs official (JD_INSTALL_MODE override, otherwise ask).
# NOTE: this function is called as method="$(...)", so everything except the final
# printf (the chosen method) goes to stderr; otherwise the menu text would end up in the variable.
choose_jdownloader_install_method() {
  local method=""

  # Profile-aware default: the Media / Download Workstation profile can set
  # JD_INSTALL_MODE=official to prefer the classic installer automatically.
  case "${JD_INSTALL_MODE:-}" in
    flatpak)  printf '%s\n' "flatpak"; return 0 ;;
    official) printf '%s\n' "official"; return 0 ;;
  esac

  echo >&2
  info "Choose JDownloader install method:" >&2
  echo "  1) Flatpak (recommended for most users)" >&2
  echo "  2) Official installer - JDownloader2Setup_unix_nojre.sh (classic install under ~/JDownloader)" >&2
  echo "  3) Skip install and only show notes" >&2
  ask "Select method [1/2/3, default 1]: " "1" >&2
  method="$ASK_REPLY"
  case "${method:-1}" in
    2) printf '%s\n' "official" ;;
    3) printf '%s\n' "skip" ;;
    *) printf '%s\n' "flatpak" ;;
  esac
}

# ---------- Section 14 ----------
section_14_jdownloader() {
  show_section_header "Section 14 - JDownloader"

  detect_os

  if [[ "$STARTING_USER" == "root" ]]; then
    warn "The script is currently using STARTING_USER=root."
    warn "Desktop apps should normally be installed for your desktop user."
    warn "Best practice: run this script with sudo from your normal user session, not from a root shell."
  fi

  ensure_dir "$DOWNLOAD_DIR"

  local method=""
  method="$(choose_jdownloader_install_method)"

  case "$method" in
    official)
      install_jdownloader_official_method || return 1
      ;;
    flatpak)
      install_jdownloader_flatpak_method || return 1
      ;;
    skip)
      warn "Skipped JDownloader installation."
      ;;
  esac

  echo
  info "JDownloader integration notes:"
  echo "  - Flatpak launch command : flatpak run org.jdownloader.JDownloader"
  echo "  - Official install path  : ${STARTING_HOME}/JDownloader"
  echo "  - MyJDownloader browser extension is recommended for Brave/Chrome link handoff."
  echo "  - Real-Debrid can be added under JDownloader > Settings > Account Manager."
  echo "  - FlareSolverr is available from your Docker stack if you installed it, commonly at http://localhost:8192."

  if [[ "$method" == "flatpak" ]] && confirm "Launch JDownloader now?" "Y"; then
    if run_as_user flatpak run org.jdownloader.JDownloader >>"$LOG_FILE" 2>&1 & then
      success "Launched JDownloader"
    else
      warn "Could not launch JDownloader automatically"
      record_optional_failure "jdownloader-launch"
    fi
  elif [[ "$method" == "official" ]] && confirm "Launch JDownloader now?" "N"; then
    if [[ -x "${STARTING_HOME}/JDownloader/JDownloader2" ]]; then
      run_as_user "${STARTING_HOME}/JDownloader/JDownloader2" >>"$LOG_FILE" 2>&1 &
      success "Launched JDownloader official install"
    elif [[ -f "${STARTING_HOME}/JDownloader/JDownloader.jar" ]]; then
      run_as_user java -jar "${STARTING_HOME}/JDownloader/JDownloader.jar" >>"$LOG_FILE" 2>&1 &
      success "Launched JDownloader official install with Java"
    else
      warn "Could not find official JDownloader launcher under ${STARTING_HOME}/JDownloader"
    fi
  fi

  success "JDownloader section completed."
}
