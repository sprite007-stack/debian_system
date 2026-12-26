# shellcheck shell=bash
# ============================================================================
# sections/01-system-update.sh - Section 1 - System Update & Upgrade
# ============================================================================
#
# Menu category : Base System Setup (core)
# Menu number   : 1   (legacy section ID 1)
# Entry point   : section_1_system_update()   registered in SECTION_FUNCS[1]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, devops, network, media, full
#
# WHAT IT DOES
#
# Full system update: apt update + full-upgrade (through nala when
# installed, otherwise apt-get).
#
# Also writes two apt tuning files: /etc/apt/apt.conf.d/99releaseinfo (allow
# release-info changes) and 99force-ipv4 (force IPv4, which fixes flaky IPv6
# mirrors). Recovers a half-configured dpkg first and, if the upgrade fails,
# tries grub-pc recovery and retries (see lib/86-grub-recovery.sh).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 1 ----------
section_1_system_update() {
  show_section_header "Section 1 - System Update & Upgrade"

  if ! sudo_run "Create /etc/apt/apt.conf.d" mkdir -p /etc/apt/apt.conf.d; then
    record_failure "apt-conf-dir"
    return 1
  fi

  preseed_noninteractive_apt
  preseed_grub_pc || true

  backup_file /etc/apt/apt.conf.d/99releaseinfo || true
  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would write /etc/apt/apt.conf.d/99releaseinfo"
  else
    info "Allow apt release info version changes"
    if printf '%s\n' 'Acquire::AllowReleaseInfoChange "true";' | sudo tee /etc/apt/apt.conf.d/99releaseinfo >/dev/null 2>>"$LOG_FILE"; then
      success "Allow apt release info version changes"
    else
      error "Allow apt release info version changes"
      return 1
    fi
  fi

  info "Recovering package manager state if needed..."
  wait_for_apt_lock || return 1
  sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a >>"$LOG_FILE" 2>&1 || true

  wait_for_apt_lock || return 1
  sudo DEBIAN_FRONTEND=noninteractive apt-get --fix-broken install -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold >>"$LOG_FILE" 2>&1 || true

  info "Forcing APT to use IPv4 for better repo reliability..."
  backup_file /etc/apt/apt.conf.d/99force-ipv4 || true
  if $DRY_RUN; then
    info "[DRY-RUN] Would write /etc/apt/apt.conf.d/99force-ipv4"
  else
    echo 'Acquire::ForceIPv4 "true";' | sudo tee /etc/apt/apt.conf.d/99force-ipv4 >/dev/null
  fi

  sudo_run_live "Update apt package lists (allow release info version change)" apt-get update -o Acquire::AllowReleaseInfoChange::Version=true || return 1

  if ! sudo_run_live "Run apt full-upgrade" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
    warn "apt full-upgrade failed. Checking whether grub-pc needs recovery..."
    if recover_grub_pc_if_needed && sudo_run_live "Retry apt full-upgrade after grub-pc recovery" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
      success "apt full-upgrade succeeded after grub-pc recovery"
    else
      error "Run apt full-upgrade"
      record_failure "section1-full-upgrade"
      return 1
    fi
  fi

  if ! command_exists nala; then
    sudo_run_live "Install nala" apt-get install -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold nala || return 1
  else
    success "nala is already installed"
  fi

  if command_exists nala; then
    sudo_run_live "Update package lists with nala" nala update || return 1
    if ! sudo_run_live "Upgrade packages with nala" nala upgrade -y; then
      warn "nala upgrade failed. Attempting grub-pc recovery and apt-based retry..."
      if recover_grub_pc_if_needed && sudo_run_live "Retry upgrade with apt-get after grub-pc recovery" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
        success "Upgrade completed after grub-pc recovery"
      else
        return 1
      fi
    fi
  else
    sudo_run_live "Update package lists with apt-get" apt-get update || return 1
    sudo_run_live "Upgrade packages with apt-get" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade || return 1
  fi
}
