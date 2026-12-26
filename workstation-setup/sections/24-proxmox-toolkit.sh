# shellcheck shell=bash
# ============================================================================
# sections/24-proxmox-toolkit.sh - Section 24 - Proxmox Toolkit
# ============================================================================
#
# Menu category : Full Infrastructure Toolkit (infrastructure)
# Menu number   : 22   (legacy section ID 24)
# Entry point   : section_24_proxmox_toolkit()   registered in SECTION_FUNCS[24]
# Pre-change backup prompt : no
# In build profiles       : devops, network, full
#
# WHAT IT DOES
#
# Proxmox admin helpers: installs openssh-client, sshpass, nfs-common,
# cifs-utils, jq, rsync, tmux, bridge-utils, netcat (optional
# python3-proxmoxer, libguestfs-tools). Creates ~/Projects/proxmox with a
# commands reference and quick-command scripts, and can append example SSH
# config entries for Proxmox hosts.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 24 ----------
section_24_proxmox_toolkit() {
  show_section_header "Section 24 - Proxmox Toolkit"

  local required_pkgs=(openssh-client sshpass nfs-common cifs-utils jq curl wget rsync tmux bridge-utils netcat-openbsd)
  local optional_pkgs=(python3-proxmoxer libguestfs-tools)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local prox_root="${STARTING_HOME}/Projects/proxmox"
  local ssh_config="${STARTING_HOME}/.ssh/config"

  install_package_group "Proxmox Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$prox_root" "$prox_root/scripts" "$prox_root/notes" "$prox_root/terraform"
  ensure_user_dirs "/mnt/proxmox-backups" "/mnt/proxmox-iso" "/mnt/proxmox-shares"

  if confirm "Append example SSH config entries for Proxmox hosts?" "Y"; then
    append_block_if_missing "$ssh_config" "# Added by workstation setup script - Proxmox" <<'EOF'

# Added by workstation setup script - Proxmox
Host proxmox-main
    HostName 192.168.1.10
    User root
    ServerAliveInterval 30
    IdentitiesOnly yes

Host proxmox-lab
    HostName 192.168.1.11
    User root
    ServerAliveInterval 30
    IdentitiesOnly yes
EOF
  fi

  write_user_template "$prox_root/commands_reference.txt" <<'EOF'
Proxmox quick reference
=======================
SSH:
  ssh root@proxmox-main
  ssh root@proxmox-lab

Common commands:
  pvesm status
  qm list
  pct list
  pveversion -v
  journalctl -u pveproxy -n 100

API examples:
  curl -k https://proxmox-main:8006/api2/json/version
EOF

  write_user_template "$prox_root/scripts/proxmox_quick_commands.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
ssh "${1:-root@proxmox-main}" 'hostname; pveversion; echo; qm list; echo; pct list; echo; pvesm status'
EOF
  if [[ ! "$DRY_RUN" == true ]]; then run_as_user chmod +x "$prox_root/scripts/proxmox_quick_commands.sh" >>"$LOG_FILE" 2>&1 || true; fi

  echo
  section_result_summary "Section 24 - Proxmox Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Proxmox toolkit section completed."
}
