# shellcheck shell=bash
# ============================================================================
# sections/28-logging-diagnostics-toolkit.sh - Section 28 - Logging / Diagnostics Toolkit
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 31   (legacy section ID 28)
# Entry point   : section_28_logging_diagnostics_toolkit()   registered in SECTION_FUNCS[28]
# Pre-change backup prompt : no
# In build profiles       : power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Log reading tools: lnav, jq, curl, less (optional multitail, ccze, grc)
# plus helper scripts under ~/Projects/logging-diagnostics, including a
# container log helper.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 28 ----------
section_28_logging_diagnostics_toolkit() {
  show_section_header "Section 28 - Logging / Diagnostics Toolkit"

  local required_pkgs=(lnav jq curl less)
  local optional_pkgs=(multitail ccze grc)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local log_root="${STARTING_HOME}/Projects/logging-diagnostics"

  install_package_group "Logging / Diagnostics Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$log_root"

  write_user_template "$log_root/journal_errors.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
journalctl -p 3 -xb --no-pager
EOT

  write_user_template "$log_root/apt_dpkg_errors.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
sudo lnav /var/log/apt/history.log /var/log/apt/term.log /var/log/dpkg.log
EOT

  write_user_template "$log_root/docker_logs_helper.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
CONTAINER="${1:-}"
if [[ -z "$CONTAINER" ]]; then
  docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
  echo
  echo "Usage: $0 <container-name>"
  exit 0
fi
docker logs "$CONTAINER" --tail 200 -f
EOT

  write_user_template "$log_root/auth_log_review.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ -f /var/log/auth.log ]]; then
  sudo lnav /var/log/auth.log
else
  journalctl _COMM=sshd --no-pager | lnav
fi
EOT

  write_user_template "$log_root/logging_quick_reference.txt" <<'EOT'
Logging / diagnostics quick reference
=====================================
lnav examples:
  sudo lnav /var/log/syslog
  sudo lnav /var/log/apt/history.log /var/log/apt/term.log /var/log/dpkg.log
  journalctl -p 3 -xb --no-pager
  journalctl -u docker --since today

Docker logs:
  docker ps
  docker logs <container> --tail 100 -f

APT/dpkg repair clues:
  sudo dpkg --audit
  sudo apt-get install -f
EOT

  if [[ ! "$DRY_RUN" == true ]]; then
    run_as_user chmod +x "$log_root"/*.sh >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  section_result_summary "Section 28 - Logging / Diagnostics Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Logging / diagnostics toolkit section completed."
}
