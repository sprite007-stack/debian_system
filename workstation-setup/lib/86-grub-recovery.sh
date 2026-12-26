# shellcheck shell=bash
# ============================================================================
# lib/86-grub-recovery.sh - GRUB (grub-pc) preseed and recovery
# ============================================================================
#
# A full-upgrade that updates grub-pc can stop and ask where to install
# GRUB, which hangs an unattended run. These helpers detect the boot disk,
# pre-answer the debconf question, and attempt recovery after a failed
# upgrade. Used by Section 1 (lib/ and sections/01-system-update.sh).
#
# FUNCTIONS
#
#   detect_grub_install_disk - Work out which disk GRUB is installed on
#       (from /boot and / mounts via findmnt/lsblk).
#   preseed_grub_pc - Pre-answer the grub-pc "install device" question so
#       upgrades can run unattended.
#   recover_grub_pc_if_needed - Attempt grub-pc recovery (preseed +
#       reconfigure) after a failed non-interactive upgrade.
#
# Used by: sections/01-system-update.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Work out which disk GRUB is installed on (from /boot and / mounts via
# findmnt/lsblk).
detect_grub_install_disk() {
  local source="" pkname="" disk=""
  local probe_targets=(/boot / /)
  local target

  for target in /boot /; do
    source="$(findmnt -n -o SOURCE "$target" 2>/dev/null || true)"
    [[ -n "$source" ]] || continue

    if [[ "$source" =~ ^/dev/ ]]; then
      pkname="$(lsblk -no PKNAME "$source" 2>/dev/null | head -n1)"
      if [[ -n "$pkname" ]]; then
        disk="/dev/${pkname}"
        break
      fi

      pkname="$(basename "$source" | sed 's/p\?[0-9].*$//')"
      if [[ -n "$pkname" && -b "/dev/${pkname}" ]]; then
        disk="/dev/${pkname}"
        break
      fi
    fi
  done

  if [[ -z "$disk" ]] && command -v grub-probe >/dev/null 2>&1; then
    source="$(sudo grub-probe --target=device /boot 2>/dev/null || sudo grub-probe --target=device / 2>/dev/null || true)"
    if [[ "$source" =~ ^/dev/ ]]; then
      pkname="$(lsblk -no PKNAME "$source" 2>/dev/null | head -n1)"
      if [[ -n "$pkname" ]]; then
        disk="/dev/${pkname}"
      fi
    fi
  fi

  if [[ -z "$disk" ]]; then
    disk="$(lsblk -dno NAME,TYPE 2>/dev/null | awk '$2=="disk" {print "/dev/"$1; exit}')"
  fi

  [[ -n "$disk" ]] && printf '%s
' "$disk"
}

# Pre-answer the grub-pc "install device" question so upgrades can run
# unattended.
preseed_grub_pc() {
  local grub_disk=""
  grub_disk="$(detect_grub_install_disk)"

  if [[ -z "$grub_disk" ]]; then
    warn "Could not determine GRUB install device automatically. Skipping grub-pc preseed."
    return 1
  fi

  info "Preseeding grub-pc install device: $grub_disk"
  if $DRY_RUN; then
    info "[DRY-RUN] Would preseed grub-pc for $grub_disk"
    return 0
  fi

  while IFS= read -r line; do
    printf '%s
' "$line" | sudo debconf-set-selections >>"$LOG_FILE" 2>&1 || true
  done <<EOF
grub-pc grub-pc/install_devices multiselect $grub_disk
grub-pc grub-pc/install_devices_disks_changed multiselect $grub_disk
grub-pc grub-pc/install_devices_failed boolean false
grub-pc grub-pc/install_devices_empty boolean false
EOF

  success "grub-pc preseed step completed"
  return 0
}

# Attempt grub-pc recovery (preseed + reconfigure) after a failed
# non-interactive upgrade.
recover_grub_pc_if_needed() {
  local grub_disk=""

  if ! dpkg -s grub-pc >/dev/null 2>&1; then
    return 0
  fi

  warn "Attempting grub-pc recovery for noninteractive upgrade..."
  preseed_grub_pc || true
  grub_disk="$(detect_grub_install_disk)"

  if $DRY_RUN; then
    info "[DRY-RUN] Would run grub-pc recovery commands"
    return 0
  fi

  if [[ -n "$grub_disk" ]] && command -v grub-install >/dev/null 2>&1; then
    info "Running grub-install on detected disk: $grub_disk"
    sudo grub-install "$grub_disk" >>"$LOG_FILE" 2>&1 || true
  fi

  if command -v update-grub >/dev/null 2>&1; then
    info "Running update-grub"
    sudo update-grub >>"$LOG_FILE" 2>&1 || true
  fi

  sudo DEBIAN_FRONTEND=noninteractive dpkg-reconfigure grub-pc >>"$LOG_FILE" 2>&1 || true
  sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a >>"$LOG_FILE" 2>&1 || true
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold >>"$LOG_FILE" 2>&1 || true

  if dpkg --audit 2>/dev/null | grep -Eq '(^|[[:space:]])grub-pc([[:space:]]|$)'; then
    warn "grub-pc still appears to need attention after recovery attempt."
    warn "Detected GRUB disk was: ${grub_disk:-<unknown>}"
    return 1
  fi

  success "grub-pc recovery attempt completed"
  return 0
}
