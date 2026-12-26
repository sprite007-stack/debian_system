# shellcheck shell=bash
# ============================================================================
# sections/13-winboat.sh - Section 13 - WinBoat
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 16   (legacy section ID 13)
# Entry point   : section_13_winboat()   registered in SECTION_FUNCS[13]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# WinBoat (Windows apps in a container/VM). Validates prerequisites - KVM
# available, Docker Engine and Docker Compose v2 installed, daemon running
# and enabled at boot, user in the docker group - offering to fix each. Then
# downloads and installs the latest WinBoat .deb from GitHub releases and
# optionally launches it. Requires Section 4 first.
#
# FUNCTIONS
#
#   install_latest_winboat_deb - Query the GitHub API for the latest WinBoat
#       release, download the amd64 .deb and install it with dpkg.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh; the .deb is checked against the SHA-256 GitHub publishes
# for the release asset (ws_fetch_github_release, id winboat-deb).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# Query the GitHub API for the latest WinBoat release, download the amd64
# .deb and install it with dpkg.
install_latest_winboat_deb() {
  local deb_file=""
  local staged=""

  info "Fetching latest WinBoat release and checking it against GitHub's published SHA-256..."
  # GitHub publishes a SHA-256 digest for every release asset; the download must
  # match it (mismatch = hard failure). See ws_fetch_github_release in
  # lib/87-secure-downloads.sh. This proves the file is what GitHub holds for the
  # release, not that the project is trustworthy.
  if ! ws_fetch_github_release winboat-deb TibixDev/winboat 'winboat[-_].*amd64\.deb$'; then
    error "Could not obtain a verified WinBoat package"
    record_failure "winboat-download"
    return 1
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would keep a copy in ${DOWNLOAD_DIR} and install it with dpkg"
    return 0
  fi

  # Keep a copy in the Downloads folder, as before (the verified file stays private).
  ensure_dir "$DOWNLOAD_DIR"
  deb_file="${DOWNLOAD_DIR}/${WS_GH_NAME}"
  if cp -f -- "$WS_FETCHED_FILE" "$deb_file"; then
    fix_user_file_ownership "$deb_file" 2>/dev/null || true
  else
    warn "Could not copy the package to ${DOWNLOAD_DIR}; installing from the private copy only"
  fi

  if ! ws_stage_for_root "$WS_FETCHED_FILE"; then
    record_failure "winboat-download"
    return 1
  fi
  staged="$WS_STAGED_FILE"

  info "Installing WinBoat package..."
  if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
    success "Installed WinBoat package"
  else
    warn "dpkg reported dependency issues, attempting repair..."
    pkg_fix_broken
    if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
      success "Installed WinBoat package after dependency repair"
    else
      warn "WinBoat package install may require manual review"
      record_failure "winboat-install"
      return 1
    fi
  fi

  return 0
}

# ---------- Section 13 ----------
section_13_winboat() {
  show_section_header "Section 13 - WinBoat"

  detect_os

  info "Validating WinBoat prerequisites..."

  if kvm_available; then
    success "KVM device detected: /dev/kvm"
  else
    warn "KVM device not detected. WinBoat requires virtualization/KVM support."
    warn "Check BIOS/UEFI virtualization settings and that your system supports KVM."
    record_failure "winboat-kvm"
  fi

  if command_exists docker; then
    success "Docker is installed"
  else
    warn "Docker is not installed. Run Section 4 first."
    record_failure "winboat-docker"
  fi

  if docker compose version >>"$LOG_FILE" 2>&1; then
    success "Docker Compose v2 is available"
  else
    warn "Docker Compose v2 is not available. Run Section 4 first."
    record_failure "winboat-docker-compose"
  fi

  if systemctl is-active --quiet docker; then
    success "Docker daemon is running"
  else
    warn "Docker daemon is not running"
    if confirm "Start Docker now?" "Y"; then
      if sudo systemctl start docker >>"$LOG_FILE" 2>&1; then
        success "Docker daemon started"
      else
        warn "Could not start Docker daemon"
        record_failure "winboat-docker-start"
      fi
    fi
  fi

  if systemctl is-enabled --quiet docker 2>/dev/null; then
    success "Docker service is enabled at boot"
  else
    warn "Docker service is not enabled at boot"
    if confirm "Enable Docker at boot now?" "Y"; then
      sudo systemctl enable docker.service containerd.service >>"$LOG_FILE" 2>&1 || true
    fi
  fi

  if user_in_group "$STARTING_USER" docker; then
    success "User ${STARTING_USER} is already in the docker group"
  else
    warn "User ${STARTING_USER} is not in the docker group"
    if confirm "Add ${STARTING_USER} to the docker group now?" "Y"; then
      sudo groupadd docker >>"$LOG_FILE" 2>&1 || true
      sudo usermod -aG docker "$STARTING_USER" >>"$LOG_FILE" 2>&1 || true
      warn "Log out and back in before using Docker without sudo."
    fi
  fi

  if [[ -d "${STARTING_HOME}/.docker" ]]; then
    sudo chown "$STARTING_USER":"$STARTING_USER" "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
    sudo chmod g+rwx "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
  fi

  if flatpak_app_installed "com.freerdp.FreeRDP"; then
    success "FreeRDP Flatpak is installed"
  else
    warn "FreeRDP Flatpak is not installed. Run Section 3 first."
    record_failure "winboat-freerdp"
  fi

  if command_exists docker; then
    info "Running Docker hello-world test with sudo..."
    if sudo docker run --rm hello-world >>"$LOG_FILE" 2>&1; then
      success "Docker hello-world test passed"
    else
      warn "Docker hello-world test failed"
      record_failure "winboat-docker-hello-world"
    fi
  fi

  warn "WinBoat requires Docker, Docker Compose v2, Docker daemon running, user in docker group, KVM, and FreeRDP."
  warn "If you were just added to the docker group, log out and back in before trying Docker without sudo."

  if confirm "Download and install the latest WinBoat Debian package now?" "Y"; then
    install_latest_winboat_deb || return 1
  else
    warn "Skipped WinBoat package installation."
  fi

  if command_exists winboat; then
    success "WinBoat command detected"
    if confirm "Launch WinBoat now?" "N"; then
      run_as_user winboat >>"$LOG_FILE" 2>&1 &
      success "WinBoat launched"
    fi
  else
    warn "WinBoat command not found in PATH yet. You may need to log out/in or launch it from the app menu."
  fi
}
