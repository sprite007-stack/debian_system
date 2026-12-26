# shellcheck shell=bash
# ============================================================================
# sections/32-diagnostics-dashboard-autofix.sh - Section 32 - Diagnostics Dashboard / Auto-Fix
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 32   (legacy section ID 32)
# Entry point   : section_32_diagnostics_dashboard_autofix()   registered in SECTION_FUNCS[32]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Collects a system health dashboard (including an HTML page) and then
# offers repair actions one at a time - never silently: dpkg --configure -a
# / apt -f, upgrade pending packages, clean apt cache, reset failed systemd
# units, restart Docker, validate fstab with mount -a.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 32 ----------
section_32_diagnostics_dashboard_autofix() {
  show_section_header "Section 32 - Diagnostics Dashboard / Auto-Fix"

  # This section is intentionally conservative. It collects a readable health
  # dashboard first, then offers small repair actions one-by-one. Risky fixes are
  # not applied silently.
  detect_os

  local ts dashboard_dir html_file txt_file scripts_dir
  local required_failed=()
  local optional_failed=()
  local skipped=()
  ts="$(date +%Y%m%d_%H%M%S)"
  dashboard_dir="${STARTING_HOME}/Projects/system-health-dashboard/health_${ts}"
  scripts_dir="${STARTING_HOME}/Projects/system-health-dashboard/scripts"
  html_file="${dashboard_dir}/dashboard.html"
  txt_file="${dashboard_dir}/dashboard.txt"

  ensure_user_dirs \
    "${STARTING_HOME}/Projects/system-health-dashboard" \
    "$dashboard_dir" \
    "$scripts_dir"

  info "Collecting system health data into: $dashboard_dir"

  # Collect core system health data. Commands are allowed to fail because some
  # systems do not have every service/tool installed.
  {
    echo "System Health Dashboard"
    echo "Generated: $(date)"
    echo
    echo "System"
    echo "------"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "OS: ${OS_PRETTY_NAME:-unknown}"
    echo "Distro: ${DISTRO_NAME:-unknown}"
    echo "Distro family: ${DISTRO_FAMILY:-unknown}"
    echo "Kernel: $(uname -r)"
    echo "Architecture: ${ARCH:-unknown}"
    echo

    echo "Disk Usage"
    echo "----------"
    df -hT 2>/dev/null || true
    echo

    echo "Memory"
    echo "------"
    free -h 2>/dev/null || true
    echo

    echo "Failed systemd Units"
    echo "--------------------"
    systemctl --failed --no-pager 2>/dev/null || true
    echo

    echo "Critical Boot Journal Entries"
    echo "-----------------------------"
    journalctl -p 3 -xb --no-pager 2>/dev/null | tail -n 80 || true
    echo

    echo "APT / DPKG Audit"
    echo "----------------"
    dpkg --audit 2>/dev/null || true
    apt-get check 2>&1 || true
    echo

    echo "Networking"
    echo "----------"
    ip -brief addr 2>/dev/null || true
    echo
    ip route 2>/dev/null || true
    echo

    echo "Listening Ports"
    echo "---------------"
    sudo ss -tulpn 2>/dev/null || ss -tulpn 2>/dev/null || true
    echo

    echo "Docker"
    echo "------"
    if command_exists docker; then
      docker version 2>/dev/null || sudo docker version 2>/dev/null || true
      echo
      docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || true
    else
      echo "Docker command not found."
    fi
    echo

    echo "Mounts / fstab Validation Preview"
    echo "---------------------------------"
    findmnt --verify 2>&1 || true
    echo

    echo "Large Home Directories"
    echo "----------------------"
    du -h --max-depth=1 "$STARTING_HOME" 2>/dev/null | sort -h | tail -n 20 || true
  } > "$txt_file"

  # Write a simple local HTML dashboard. This avoids requiring a web server and
  # gives you a quick browser-readable health view.
  {
    echo '<!doctype html><html><head><meta charset="utf-8">'
    echo '<title>System Health Dashboard</title>'
    echo '<style>body{font-family:system-ui,Arial,sans-serif;margin:2rem;line-height:1.4} pre{background:#111;color:#eee;padding:1rem;border-radius:8px;overflow:auto} h1{margin-bottom:.2rem}.muted{color:#666}</style>'
    echo '</head><body>'
    echo '<h1>System Health Dashboard</h1>'
    echo "<p class=\"muted\">Generated: $(date)</p>"
    echo '<pre>'
    sed 's/\&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' "$txt_file"
    echo '</pre>'
    echo '</body></html>'
  } > "$html_file"

  fix_user_file_ownership "${STARTING_HOME}/Projects/system-health-dashboard" || true

  # Create helper scripts so future diagnostics are repeatable without opening
  # the full setup script.
  write_user_template "${scripts_dir}/health-dashboard-refresh.sh" <<'EOF_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
out="$HOME/Projects/system-health-dashboard/quick_health_$(date +%Y%m%d_%H%M%S).txt"
mkdir -p "$(dirname "$out")"
{
  echo "Quick Health Report - $(date)"
  echo
  echo "== systemctl --failed =="
  systemctl --failed --no-pager || true
  echo
  echo "== journal critical/errors this boot =="
  journalctl -p 3 -xb --no-pager | tail -n 100 || true
  echo
  echo "== disk =="
  df -hT || true
  echo
  echo "== apt/dpkg =="
  dpkg --audit || true
  apt-get check 2>&1 || true
  echo
  echo "== listening ports =="
  ss -tulpn || true
} > "$out"
echo "Wrote: $out"
EOF_SCRIPT
  run_as_user chmod +x "${scripts_dir}/health-dashboard-refresh.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "${scripts_dir}/safe-auto-fix.sh" <<'EOF_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
sudo dpkg --configure -a
sudo apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold
sudo apt-get update
sudo systemctl reset-failed || true
echo "Basic safe repair actions completed."
EOF_SCRIPT
  run_as_user chmod +x "${scripts_dir}/safe-auto-fix.sh" >>"$LOG_FILE" 2>&1 || true

  echo
  info "Dashboard files created:"
  echo "  Text : $txt_file"
  echo "  HTML : $html_file"
  echo "  Tools: $scripts_dir"

  # Guided auto-fix actions. Each action is gated behind a prompt so the section
  # can be used as a diagnostic dashboard without changing the system.
  echo
  info "Optional safe auto-fix actions"
  warn "Each action will ask before it changes anything."

  if confirm "Run dpkg --configure -a and apt-get install -f repair now?" "N"; then
    wait_for_apt_lock || required_failed+=("apt-lock")
    sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a 2>&1 | tee -a "$LOG_FILE" || required_failed+=("dpkg-configure")
    wait_for_apt_lock || required_failed+=("apt-lock")
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold 2>&1 | tee -a "$LOG_FILE" || required_failed+=("apt-fix-broken")

    # After the dpkg/apt repair step, apt may still report packages that are
    # "not upgraded". That usually means the repair was clean but there are
    # normal pending upgrades. Offer to upgrade them here before moving on to
    # cleanup/autoremove so the dashboard repair flow can complete the update.
    info "Checking for pending package upgrades after apt repair..."
    if sudo_run_live "Update apt package lists before upgrade check" apt-get update; then
      local pending_upgrade_count=0
      pending_upgrade_count="$(apt list --upgradable 2>/dev/null | awk 'NR>1 {count++} END {print count+0}')"

      if [[ "${pending_upgrade_count:-0}" -gt 0 ]]; then
        warn "Detected ${pending_upgrade_count} package(s) still pending upgrade."
        if confirm "Upgrade the ${pending_upgrade_count} pending package(s) before continuing?" "Y"; then
          if sudo_run_live "Run apt full-upgrade for pending packages" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
            success "Pending package upgrade completed."
          else
            warn "Pending package upgrade failed or was interrupted."
            required_failed+=("apt-full-upgrade")
          fi
        else
          skipped+=("apt-full-upgrade")
        fi
      else
        success "No pending package upgrades detected after apt repair."
      fi
    else
      warn "Could not refresh apt metadata before checking pending upgrades."
      optional_failed+=("apt-update-before-upgrade-check")
    fi
  else
    skipped+=("apt-dpkg-repair")
  fi

  if confirm "Clean apt package cache and remove unused packages?" "N"; then
    if $DRY_RUN; then
      info "[DRY-RUN] Would run apt-get autoremove and autoclean"
    else
      wait_for_apt_lock || optional_failed+=("apt-lock")
      sudo apt-get autoremove -y 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("apt-autoremove")
      sudo apt-get autoclean -y 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("apt-autoclean")
    fi
  else
    skipped+=("apt-cleanup")
  fi

  if command_exists systemctl && confirm "Reset failed systemd unit state?" "N"; then
    sudo systemctl reset-failed >>"$LOG_FILE" 2>&1 || optional_failed+=("systemctl-reset-failed")
  else
    skipped+=("systemctl-reset-failed")
  fi

  if command_exists docker && confirm "Restart Docker service if it is installed?" "N"; then
    sudo systemctl restart docker >>"$LOG_FILE" 2>&1 || optional_failed+=("docker-restart")
    if systemctl is-active --quiet docker; then
      success "Docker service is active after restart."
    else
      warn "Docker service is not active after restart."
    fi
  else
    skipped+=("docker-restart")
  fi

  if confirm "Validate fstab and run mount -a?" "N"; then
    findmnt --verify 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("findmnt-verify")
    sudo mount -a 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("mount-a")
  else
    skipped+=("fstab-mount-a")
  fi

  if confirm "Open the HTML dashboard now?" "Y"; then
    if command_exists xdg-open; then
      run_as_user xdg-open "$html_file" >>"$LOG_FILE" 2>&1 &
    else
      warn "xdg-open is not available. Open manually: $html_file"
    fi
  fi

  echo
  section_result_summary "Section 32 - Diagnostics Dashboard / Auto-Fix" "${#required_failed[@]}" "${#optional_failed[@]}" "${#skipped[@]}"

  if ((${#required_failed[@]} > 0)); then
    warn "Diagnostics Dashboard completed with required repair warnings: ${required_failed[*]}"
    return 1
  fi

  if ((${#optional_failed[@]} > 0)); then
    warn "Diagnostics Dashboard completed with optional repair warnings: ${optional_failed[*]}"
  else
    success "Diagnostics Dashboard / Auto-Fix section completed."
  fi
}
