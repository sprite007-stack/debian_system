# shellcheck shell=bash
# ============================================================================
# sections/25-synology-toolkit.sh - Section 25 - Synology Toolkit
# ============================================================================
#
# Menu category : Storage / Mounting (storage)
# Menu number   : 21   (legacy section ID 25)
# Entry point   : section_25_synology_toolkit()   registered in SECTION_FUNCS[25]
# Pre-change backup prompt : no
# In build profiles       : network, full
#
# WHAT IT DOES
#
# Synology/NAS helpers: nfs-common, cifs-utils, rsync, btrfs-progs, mdadm,
# lvm2, smartmontools, testdisk, lm-sensors, ncdu, pv. Creates
# ~/Projects/storage with rsync backup/sync wrapper scripts that run with
# --dry-run first.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 25 ----------
section_25_synology_toolkit() {
  show_section_header "Section 25 - Synology Toolkit"

  local required_pkgs=(nfs-common cifs-utils rsync btrfs-progs mdadm lvm2 smartmontools testdisk lm-sensors ncdu tree pv curl wget)
  local optional_pkgs=()
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local storage_root="${STARTING_HOME}/Projects/storage"

  install_package_group "Synology Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$storage_root" "/mnt/synology" "/mnt/synology/media" "/mnt/synology/backups" "/mnt/synology/downloads"

  write_user_template "$storage_root/synology_mount_templates.txt" <<'EOF'
Synology mount templates
========================
NFS example:
  192.168.1.50:/volume1/media /mnt/synology/media nfs rw,noatime,hard,intr,nofail,x-systemd.automount 0 0

SMB example:
  //192.168.1.50/media /mnt/synology/media cifs credentials=$HOME/.smbcredentials_synology,iocharset=utf8,uid=1000,gid=1000,vers=3.0,nofail,x-systemd.automount 0 0
EOF

  write_user_template "$storage_root/rsync_synology_backup.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SRC="${1:-$HOME}"
DST="${2:-/mnt/synology/backups/home-backup}"
rsync -avh --delete --progress --dry-run "$SRC" "$DST"
EOF

  write_user_template "$storage_root/rsync_media_sync.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SRC="${1:-/mnt/synology/downloads}"
DST="${2:-/mnt/synology/media}"
rsync -avh --progress --dry-run "$SRC" "$DST"
EOF

  write_user_template "$storage_root/recovery_notes.txt" <<'EOF'
Storage recovery quick notes
============================
Commands to verify availability:
  mdadm --version
  btrfs --version
  lvm version
  testdisk /list
  smartctl --scan

Common checks:
  lsblk -f
  cat /proc/mdstat
  pvs
  vgs
  lvs
EOF
  if [[ ! "$DRY_RUN" == true ]]; then
    run_as_user chmod +x "$storage_root/rsync_synology_backup.sh" "$storage_root/rsync_media_sync.sh" >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  section_result_summary "Section 25 - Synology Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  success "Synology toolkit section completed."
}
