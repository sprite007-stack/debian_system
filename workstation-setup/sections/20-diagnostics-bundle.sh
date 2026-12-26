# shellcheck shell=bash
# ============================================================================
# sections/20-diagnostics-bundle.sh - Section 20 - System Diagnostics Bundle
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 33   (legacy section ID 20)
# Entry point   : section_20_system_diagnostics_bundle()   registered in SECTION_FUNCS[20]
# Pre-change backup prompt : no
# In build profiles       : basic, power, network, full
#
# WHAT IT DOES
#
# Collects a plain-text diagnostics bundle (OS info, firewall status,
# listening sockets, Timeshift list, package and service state...) into a
# folder and can pack it into a tar.gz to send to someone for
# troubleshooting.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 20 ----------
section_20_system_diagnostics_bundle() {
  show_section_header "Section 20 - System Diagnostics Bundle"

  local ts bundle_dir archive_file
  ts="$(date +%Y%m%d_%H%M%S)"
  bundle_dir="${STARTING_HOME}/Projects/system_diagnostics_${ts}"
  archive_file="${STARTING_HOME}/Projects/system_diagnostics_${ts}.tar.gz"

  ensure_dir "${STARTING_HOME}/Projects"
  mkdir -p "$bundle_dir"

  info "Collecting system diagnostics into: $bundle_dir"

  {
    echo "Generated: $(date)"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "OS: $OS_PRETTY_NAME"
    echo "Distro name: $DISTRO_NAME"
    echo "Distro family: $DISTRO_FAMILY"
    echo "Zorin: $IS_ZORIN"
    echo "Ageless overlay: $IS_AGELESS"
    echo "Kernel: $(uname -r)"
    echo "Architecture: $ARCH"
  } > "${bundle_dir}/summary.txt"

  uname -a > "${bundle_dir}/uname.txt" 2>&1 || true
  lsblk -f > "${bundle_dir}/lsblk.txt" 2>&1 || true
  df -hT > "${bundle_dir}/df_hT.txt" 2>&1 || true
  free -h > "${bundle_dir}/free_h.txt" 2>&1 || true
  ip addr > "${bundle_dir}/ip_addr.txt" 2>&1 || true
  ip route > "${bundle_dir}/ip_route.txt" 2>&1 || true
  resolvectl status > "${bundle_dir}/resolvectl_status.txt" 2>&1 || true
  systemctl --failed > "${bundle_dir}/systemctl_failed.txt" 2>&1 || true
  journalctl -p 3 -xb > "${bundle_dir}/journal_errors_boot.txt" 2>&1 || true
  dpkg -l > "${bundle_dir}/dpkg_l.txt" 2>&1 || true
  apt-cache policy > "${bundle_dir}/apt_cache_policy.txt" 2>&1 || true
  sudo ufw status verbose > "${bundle_dir}/ufw_status.txt" 2>&1 || true
  sudo ss -tulpn > "${bundle_dir}/ss_tulpn.txt" 2>&1 || true
  cp "$LOG_FILE" "${bundle_dir}/workstation_setup.log" 2>/dev/null || true
  [[ -f "$REPORT_FILE" ]] && cp "$REPORT_FILE" "${bundle_dir}/workstation_setup_report.txt" 2>/dev/null || true
  [[ -f "$FAILED_FILE" ]] && cp "$FAILED_FILE" "${bundle_dir}/workstation_failed_items.txt" 2>/dev/null || true

  if command_exists docker; then
    docker version > "${bundle_dir}/docker_version.txt" 2>&1 || true
    docker info > "${bundle_dir}/docker_info.txt" 2>&1 || true
    docker ps -a > "${bundle_dir}/docker_ps_a.txt" 2>&1 || true
  fi

  if command_exists flatpak; then
    flatpak list --system > "${bundle_dir}/flatpak_list_system.txt" 2>&1 || true
  fi

  if command_exists timeshift; then
    sudo timeshift --list > "${bundle_dir}/timeshift_list.txt" 2>&1 || true
  fi

  if command_exists code; then
    code --version > "${bundle_dir}/code_version.txt" 2>&1 || true
  fi

  if confirm "Create a compressed tar.gz archive of the diagnostics bundle?" "Y"; then
    tar -czf "$archive_file" -C "${STARTING_HOME}/Projects" "$(basename "$bundle_dir")" 2>>"$LOG_FILE" \
      && success "Diagnostics archive created: $archive_file" \
      || warn "Could not create diagnostics archive"
  fi

  fix_user_file_ownership "$bundle_dir"
  [[ -f "$archive_file" ]] && fix_user_file_ownership "$archive_file"

  success "Diagnostics bundle created at: $bundle_dir"
}
