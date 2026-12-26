# shellcheck shell=bash
# ============================================================================
# sections/22-ansible-setup.sh - Section 22 - Ansible Automation Setup
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 26   (legacy section ID 22)
# Entry point   : section_22_ansible_setup()   registered in SECTION_FUNCS[22]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Installs Ansible from the distro repos (ansible, sshpass,
# python3-jmespath, python3-apt) - deliberately not from a PPA - and removes
# leftover Ansible PPA files from earlier runs. Optionally installs
# ansible-lint with pipx and creates a starter project in
# ~/Projects/ansible.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 22 ----------
section_22_ansible_setup() {
  show_section_header "Section 22 - Ansible Automation Setup"

  local ansible_pkgs=(ansible sshpass python3-jmespath python3-apt)
  local optional_pkgs=(ansible-lint)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local project_root="${STARTING_HOME}/Projects/ansible"
  local inventory_file="${project_root}/inventory.ini"
  local cfg_file="${project_root}/ansible.cfg"
  local ping_playbook="${project_root}/ping.yml"

  detect_os

  info "Using distro repositories for Ansible by default."
  warn "v43 uses distro repositories for Ansible by default across LMDE/Debian/Ubuntu/Zorin to avoid third-party PPA signing-policy issues."

  if [[ -f /etc/apt/sources.list.d/ansible.list || -f /usr/share/keyrings/ansible-archive-keyring.gpg ]]; then
    warn "Existing Ansible PPA files were detected from an earlier run."
    if confirm "Disable/remove the older Ansible PPA files before continuing?" "Y"; then
      backup_file /etc/apt/sources.list.d/ansible.list || true
      backup_file /usr/share/keyrings/ansible-archive-keyring.gpg || true
      if $DRY_RUN; then
        info "[DRY-RUN] Would remove Ansible PPA files"
      else
        sudo rm -f /etc/apt/sources.list.d/ansible.list /usr/share/keyrings/ansible-archive-keyring.gpg >>"$LOG_FILE" 2>&1 || true
      fi
      sudo_run_live "Update apt after removing Ansible PPA files" apt-get update || true
    fi
  fi

  install_package_group "Ansible Automation Setup" ansible_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  if command_exists ansible; then
    ansible --version | head -n3 | tee -a "$LOG_FILE"
  else
    error "Ansible command was not found after installation"
    record_failure "ansible-verify"
    return 1
  fi

  if confirm "Install or update ansible-lint with pipx instead of only the distro package?" "Y"; then
    if command_exists pipx || pkg_installed pipx; then
      run_as_user pipx install --force ansible-lint >>"$LOG_FILE" 2>&1 \
        && success "Installed/updated ansible-lint with pipx" \
        || warn "Could not install ansible-lint with pipx"
    else
      warn "pipx is not available. Run Section 19 first if you want pipx-managed automation tools."
    fi
  fi

  if confirm "Create a starter Ansible project in ${project_root}?" "Y"; then
    ensure_user_dirs "$project_root"
    write_user_template "$inventory_file" <<'EOT'
[local]
localhost ansible_connection=local

[linux]
# server1 ansible_host=192.168.1.10 ansible_user=bryan
EOT
    write_user_template "$cfg_file" <<'EOT'
[defaults]
inventory = ./inventory.ini
host_key_checking = False
retry_files_enabled = False
stdout_callback = yaml
EOT
    write_user_template "$ping_playbook" <<'EOT'
---
- name: Test Ansible connectivity
  hosts: all
  gather_facts: false
  tasks:
    - name: Ping host
      ansible.builtin.ping:
EOT
  fi

  echo
  section_result_summary "Section 22 - Ansible Automation Setup" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Ansible automation section completed."
}
