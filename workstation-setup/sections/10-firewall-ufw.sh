# shellcheck shell=bash
# ============================================================================
# sections/10-firewall-ufw.sh - Section 10 - Firewall (UFW)
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 18   (legacy section ID 10)
# Entry point   : section_10_firewall()   registered in SECTION_FUNCS[10]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, network, privacy, full
#
# WHAT IT DOES
#
# Enables UFW and prints its verbose status. Because Docker publishes ports
# around UFW, it can also write a conservative /etc/docker/daemon.json -
# only if that file does not already exist, so existing Docker config is
# never overwritten.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 10 ----------
section_10_firewall() {
  show_section_header "Section 10 - Firewall (UFW)"

  if ! command_exists ufw; then
    if pkg_install ufw; then
      success "Installed ufw"
    else
      error "Failed to install ufw"
      record_failure "ufw"
      return 1
    fi
  fi

  if pkg_installed gufw; then
    success "GUFW is installed for GUI firewall management."
  fi

  if sudo ufw status | grep -qi "Status: active"; then
    success "UFW is already enabled"
  else
    info "Enabling UFW..."
    if sudo ufw --force enable >>"$LOG_FILE" 2>&1; then
      success "UFW enabled"
    else
      error "Failed to enable UFW"
      record_failure "ufw-enable"
      return 1
    fi
  fi

  echo
  info "UFW verbose status:"
  sudo ufw status verbose | tee -a "$LOG_FILE"

  if command_exists docker || pkg_installed docker-ce || pkg_installed docker.io; then
    warn "Docker can bypass expected UFW behavior when publishing container ports."

    if confirm "Apply basic Docker/UFW hardening defaults in /etc/docker/daemon.json if no file exists?" "N"; then
      local daemon_json="/etc/docker/daemon.json"
      if [[ -e "$daemon_json" ]]; then
        warn "$daemon_json already exists. Leaving it unchanged to avoid overwriting your Docker configuration."
      else
        if sudo tee "$daemon_json" >/dev/null <<'EOF'
{
  "iptables": true,
  "ip-forward": true,
  "userland-proxy": false
}
EOF
        then
          success "Wrote basic Docker daemon defaults to $daemon_json"
          warn "Restart Docker after installation for daemon.json changes to apply."
        else
          warn "Could not write $daemon_json"
          record_failure "docker-ufw-hardening"
        fi
      fi
    fi
  else
    warn "If you later install Docker and publish container ports, Docker can bypass expected UFW behavior."
  fi
}
