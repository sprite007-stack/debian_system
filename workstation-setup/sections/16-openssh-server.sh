# shellcheck shell=bash
# ============================================================================
# sections/16-openssh-server.sh - Section 16 - OpenSSH Server
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 19   (legacy section ID 16)
# Entry point   : section_16_openssh_server()   registered in SECTION_FUNCS[16]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, devops, network, privacy, full
#
# WHAT IT DOES
#
# Installs and enables the OpenSSH server, shows service status and
# listening sockets, optionally opens port 22/tcp in UFW, and optionally
# applies basic SSH hardening including key-only authentication. It edits
# sshd_config, so a pre-change backup is offered first. Keep a second
# session open when disabling password login.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 16 ----------
section_16_openssh_server() {
  show_section_header "Section 16 - OpenSSH Server"

  local ssh_pkgs=(
    openssh-server
    openssh-client
    openssh-sftp-server
    libwtmpdb0
    ncurses-term
  )
  local primary_ip=""
  local sshd_conf="/etc/ssh/sshd_config"
  local sshd_backup=""

  info "Installing OpenSSH Server packages..."
  if pkg_install "${ssh_pkgs[@]}"; then
    success "Installed OpenSSH Server packages"
  else
    error "Failed to install OpenSSH Server packages"
    record_failure "openssh-server-install"
    return 1
  fi

  info "Enabling SSH service..."
  if sudo systemctl enable ssh >>"$LOG_FILE" 2>&1; then
    success "SSH service enabled at boot"
  else
    error "Failed to enable SSH service"
    record_failure "openssh-server-enable"
    return 1
  fi

  info "Starting SSH service..."
  if sudo systemctl start ssh >>"$LOG_FILE" 2>&1; then
    success "SSH service started"
  else
    error "Failed to start SSH service"
    record_failure "openssh-server-start"
    return 1
  fi

  echo
  info "SSH service status:"
  if sudo systemctl status ssh --no-pager | tee -a "$LOG_FILE"; then
    :
  else
    warn "Could not display full SSH service status"
  fi

  if systemctl is-active --quiet ssh; then
    success "SSH service is active and running"
  else
    error "SSH service is not active"
    record_failure "openssh-server-active"
    return 1
  fi

  if systemctl is-enabled --quiet ssh 2>/dev/null; then
    success "SSH service is enabled"
  else
    warn "SSH service is not enabled"
    record_failure "openssh-server-enabled-check"
  fi

  info "Listening SSH sockets:"
  (sudo ss -tulpn 2>/dev/null | grep -E '(:22\s|sshd)' | tee -a "$LOG_FILE") || warn "Could not confirm SSH listener with ss"

  echo
  if command_exists ufw && sudo ufw status | grep -q "Status: active"; then
    warn "UFW is active and may block SSH access."

    if sudo ufw status | grep -Eq '(^|[[:space:]])22/tcp[[:space:]]'; then
      success "UFW already allows SSH on port 22/tcp"
    elif confirm "Allow SSH (port 22/tcp) through the firewall?" "Y"; then
      if sudo ufw allow 22/tcp >>"$LOG_FILE" 2>&1; then
        success "Allowed SSH through UFW firewall"
      else
        warn "Failed to update UFW rules for SSH"
        record_failure "ufw-ssh-rule"
      fi
    else
      warn "SSH may not be accessible remotely due to firewall rules."
    fi
  fi

  primary_ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  if [[ -n "$primary_ip" ]]; then
    info "To connect from another machine:"
    echo "  ssh ${STARTING_USER}@${primary_ip}"
  else
    warn "Could not determine the primary IP address automatically."
  fi

  echo
  if confirm "Apply basic SSH hardening now?" "N"; then
    sshd_backup="/etc/ssh/sshd_config.bak.$(date +%Y%m%d%H%M%S)"

    if sudo cp "$sshd_conf" "$sshd_backup" >>"$LOG_FILE" 2>&1; then
      success "Backed up sshd_config to $sshd_backup"
    else
      error "Failed to back up sshd_config"
      record_failure "sshd-config-backup"
      return 1
    fi

    if ! set_sshd_config_value PermitRootLogin no; then
      error "Failed to set PermitRootLogin"
      record_failure "sshd-permitrootlogin"
      return 1
    fi

    if ! set_sshd_config_value MaxAuthTries 3; then
      error "Failed to set MaxAuthTries"
      record_failure "sshd-maxauthtries"
      return 1
    fi

    success "Applied basic SSH hardening settings"

    if [[ -f "${STARTING_HOME}/.ssh/authorized_keys" ]]; then
      if confirm "Disable SSH password authentication and require keys only?" "N"; then
        if set_sshd_config_value PasswordAuthentication no \
          && set_sshd_config_value KbdInteractiveAuthentication no \
          && set_sshd_config_value ChallengeResponseAuthentication no; then
          success "Configured SSH for key-based authentication only"
        else
          error "Failed to apply key-only SSH authentication settings"
          record_failure "sshd-key-only-auth"
          return 1
        fi
      fi
    else
      warn "No ${STARTING_HOME}/.ssh/authorized_keys file detected; leaving password authentication enabled."
    fi

    info "Validating sshd configuration..."
    if sudo sshd -t >>"$LOG_FILE" 2>&1; then
      success "sshd configuration validation passed"
    else
      error "sshd configuration validation failed; restoring backup"
      sudo cp "$sshd_backup" "$sshd_conf" >>"$LOG_FILE" 2>&1 || true
      record_failure "sshd-config-validate"
      return 1
    fi

    info "Restarting SSH service after hardening..."
    if sudo systemctl restart ssh >>"$LOG_FILE" 2>&1; then
      success "SSH service restarted successfully"
    else
      error "Failed to restart SSH service after hardening"
      sudo cp "$sshd_backup" "$sshd_conf" >>"$LOG_FILE" 2>&1 || true
      sudo systemctl restart ssh >>"$LOG_FILE" 2>&1 || true
      record_failure "sshd-restart-hardened"
      return 1
    fi

    if systemctl is-active --quiet ssh; then
      success "SSH service is active after hardening"
    else
      error "SSH service is not active after hardening"
      record_failure "sshd-active-after-hardening"
      return 1
    fi
  fi
}
