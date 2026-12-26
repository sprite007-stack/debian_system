# shellcheck shell=bash
# ============================================================================
# sections/18-mounts-and-fstab.sh - Section 18 - NFS/SMB Mounts and fstab Validation
# ============================================================================
#
# Menu category : Storage / Mounting (storage)
# Menu number   : 20   (legacy section ID 18)
# Entry point   : section_18_mounts_and_fstab()   registered in SECTION_FUNCS[18]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : network, full
#
# WHAT IT DOES
#
# Network storage: installs NFS/SMB (CIFS) helper packages, shows
# /etc/fstab, can build and test a new NFS or SMB mount, previews the
# proposed fstab line and appends it only after confirmation, and validates
# fstab with "mount -a". A bad fstab can prevent boot, hence the pre-change
# backup prompt.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 18 ----------
section_18_mounts_and_fstab() {
  show_section_header "Section 18 - NFS/SMB Mounts and fstab Validation"

  local mount_pkgs=(nfs-common cifs-utils)
  local mount_type="" remote_path="" mount_point="" options="" fstab_entry="" username="" password_file=""
  local smb_version="3.0"

  info "Installing mount helper packages..."
  if pkg_install "${mount_pkgs[@]}"; then
    success "Mount helper packages are installed"
  else
    warn "Some mount helper packages may not have installed cleanly"
    record_failure "mount-helper-packages"
  fi

  if [[ -f /etc/fstab ]]; then
    sudo cp /etc/fstab "/etc/fstab.bak.$(date +%Y%m%d%H%M%S)" >>"$LOG_FILE" 2>&1 || true
    success "Backed up /etc/fstab"
  fi

  echo
  info "Current /etc/fstab entries:"
  sudo grep -Ev '^[[:space:]]*#|^[[:space:]]*$' /etc/fstab 2>/dev/null | tee -a "$LOG_FILE" || true

  if ! confirm "Create and test a new network mount now?" "N"; then
    if confirm "Run fstab validation only with mount -a?" "Y"; then
      if sudo mount -a 2>&1 | tee -a "$LOG_FILE"; then
        success "mount -a completed"
      else
        warn "mount -a reported errors. Review the output above."
        record_failure "fstab-validation"
        return 1
      fi
    fi
    return 0
  fi

  ask "Choose mount type [nfs/smb] (default nfs): " "nfs"

  mount_type="$ASK_REPLY"
  mount_type="${mount_type:-nfs}"

  if [[ "$mount_type" == "smb" ]]; then
    ask "Enter SMB share (example //server/share): " ""
    remote_path="$ASK_REPLY"
    ask "Enter local mount point (example /mnt/share): " ""
    mount_point="$ASK_REPLY"
    ask "SMB username: " ""
    username="$ASK_REPLY"
    password_file="${STARTING_HOME}/.smbcredentials_$(date +%Y%m%d%H%M%S)"
    ask_secret "SMB password: "
    smb_password="$ASK_REPLY"
    echo
    if [[ -z "${remote_path:-}" || -z "${mount_point:-}" || -z "${username:-}" ]]; then
      error "SMB setup requires share path, mount point, and username."
      record_failure "smb-input"
      return 1
    fi
    printf 'username=%s\npassword=%s\n' "$username" "$smb_password" | run_as_user tee "$password_file" >/dev/null
    chmod 600 "$password_file"
    fix_user_file_ownership "$password_file"
    ask "SMB version to use [3.0]: " "3.0"
    smb_version="$ASK_REPLY"
    smb_version="${smb_version:-3.0}"
    options="credentials=${password_file},iocharset=utf8,uid=$(id -u "$STARTING_USER"),gid=$(id -g "$STARTING_USER"),vers=${smb_version},nofail,x-systemd.automount"
    fstab_entry="${remote_path} ${mount_point} cifs ${options} 0 0"
    sudo mkdir -p "$mount_point"
    info "Testing SMB mount..."
    if sudo mount -t cifs "$remote_path" "$mount_point" -o "$options" 2>&1 | tee -a "$LOG_FILE"; then
      success "SMB mount test succeeded"
      sudo umount "$mount_point" >>"$LOG_FILE" 2>&1 || true
    else
      error "SMB mount test failed"
      record_failure "smb-mount-test"
      return 1
    fi
  else
    ask "Enter NFS export (example 10.0.0.49:/mnt/data): " ""
    remote_path="$ASK_REPLY"
    ask "Enter local mount point (example /mnt/data): " ""
    mount_point="$ASK_REPLY"
    ask "NFS mount options [rw,noatime,hard,intr,nofail,x-systemd.automount]: " "rw,noatime,hard,intr,nofail,x-systemd.automount"
    options="$ASK_REPLY"
    options="${options:-rw,noatime,hard,intr,nofail,x-systemd.automount}"
    if [[ -z "${remote_path:-}" || -z "${mount_point:-}" ]]; then
      error "NFS setup requires export path and mount point."
      record_failure "nfs-input"
      return 1
    fi
    fstab_entry="${remote_path} ${mount_point} nfs ${options} 0 0"
    sudo mkdir -p "$mount_point"
    info "Testing NFS mount..."
    if sudo mount -t nfs -o "$options" "$remote_path" "$mount_point" 2>&1 | tee -a "$LOG_FILE"; then
      success "NFS mount test succeeded"
      sudo umount "$mount_point" >>"$LOG_FILE" 2>&1 || true
    else
      error "NFS mount test failed"
      record_failure "nfs-mount-test"
      return 1
    fi
  fi

  echo
  info "Proposed fstab entry:"
  echo "  $fstab_entry"

  if confirm "Append this entry to /etc/fstab?" "Y"; then
    if grep -Fqx "$fstab_entry" /etc/fstab 2>/dev/null; then
      success "That exact /etc/fstab entry already exists"
    else
      backup_file /etc/fstab || true
      if $DRY_RUN; then
        info "[DRY-RUN] Would append entry to /etc/fstab: $fstab_entry"
      else
        echo "$fstab_entry" | sudo tee -a /etc/fstab >/dev/null
      fi
      success "Appended entry to /etc/fstab"
    fi

    info "Validating /etc/fstab with mount -a..."
    if sudo mount -a 2>&1 | tee -a "$LOG_FILE"; then
      success "fstab validation succeeded"
    else
      error "fstab validation failed"
      record_failure "fstab-append-validate"
      warn "Review /etc/fstab and remove or correct the new entry if needed."
      return 1
    fi
  else
    warn "Skipped editing /etc/fstab. Test mount only was completed."
  fi
}
