# shellcheck shell=bash
# ============================================================================
# lib/50-prechange-backup.sh - Backup before major changes
# ============================================================================
#
# A small, fast safety net before risky sections (1, 4, 10, 16, 18, 22, 23,
# 26, 30, 32, 33). It is NOT a full backup - Timeshift is still the rollback
# tool - but it copies the config files most likely to be damaged (apt
# sources, fstab, ssh/sshd config, UFW, Docker config, os-release...) into
# ~/workstation_backups/prechange/section_<ID>_<timestamp>[.tar.gz], and can
# also trigger a Timeshift snapshot.
#
# To make another section "risky", add its ID to
# section_requires_prechange_backup and a reason to
# prechange_reason_for_section. Called automatically by run_section
# (lib/60); Section 35 exposes it manually.
#
# FUNCTIONS
#
#   section_requires_prechange_backup - Return success for the section IDs
#       that make major system changes (1,4,10,16,18,22,23,26,30,32,33).
#   prechange_reason_for_section - Human-readable reason shown in the backup
#       prompt for a risky section.
#   copy_if_exists_to_backup - Copy a file/dir into the backup bundle,
#       preserving its path, only if it exists.
#   create_prechange_backup_bundle - Copy key config files (apt sources,
#       fstab, ssh, ufw, docker, os-release...) and system info into a
#       timestamped folder + tar.gz under ~/workstation_backups/prechange.
#   maybe_create_prechange_backup - Offer the config backup (and optionally
#       a Timeshift snapshot) before a risky section runs.
#
# Used by: lib/60-section-runner.sh, sections/35-backup-before-changes.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Backup Before Major Changes Helpers (v57) ----------
# Purpose:
#   Create a small, fast, readable backup bundle before sections that can change
#   package repositories, boot settings, SSH/firewall behavior, Docker state,
#   fstab mounts, or OS identity. This is not a full-system backup; Timeshift is
#   still recommended for rollback, but this bundle gives you quick copies of
#   the config files most likely to be needed during troubleshooting.
section_requires_prechange_backup() {
  local sid="$1"
  case "$sid" in
    1|4|10|16|18|22|23|26|30|32|33)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Human-readable reason shown in the backup prompt for a risky section.
prechange_reason_for_section() {
  local sid="$1"
  case "$sid" in
    1)  echo "system update / full-upgrade" ;;
    4)  echo "Docker repository and package changes" ;;
    10) echo "firewall changes" ;;
    16) echo "OpenSSH server and sshd_config changes" ;;
    18) echo "fstab and network mount changes" ;;
    22) echo "Ansible package/repository changes" ;;
    23) echo "Terraform / HashiCorp repository changes" ;;
    26) echo "Docker stack creation and container changes" ;;
    30) echo "brightness/backlight and possible GRUB changes" ;;
    32) echo "diagnostics auto-fix / repair actions" ;;
    33) echo "Ageless Linux OS identity changes" ;;
    *)  echo "major system change" ;;
  esac
}

# Copy a file/dir into the backup bundle, preserving its path, only if it
# exists.
copy_if_exists_to_backup() {
  local src="$1"
  local dest_root="$2"
  local rel dest_dir
  [[ -e "$src" ]] || return 0
  rel="${src#/}"
  dest_dir="${dest_root}/$(dirname "$rel")"
  mkdir -p "$dest_dir" 2>/dev/null || true
  if [[ -d "$src" ]]; then
    cp -a "$src" "$dest_dir/" 2>>"$LOG_FILE" || warn "Could not copy directory for backup: $src"
  else
    cp -a "$src" "$dest_dir/" 2>>"$LOG_FILE" || warn "Could not copy file for backup: $src"
  fi
}

# Copy key config files (apt sources, fstab, ssh, ufw, docker,
# os-release...) and system info into a timestamped folder + tar.gz under
# ~/workstation_backups/prechange.
create_prechange_backup_bundle() {
  local section_id="${1:-manual}"
  local reason="${2:-manual backup}"
  local ts backup_dir archive_file
  ts="$(date +%Y%m%d_%H%M%S)"
  backup_dir="${PRECHANGE_BACKUP_DIR}/section_${section_id}_${ts}"
  archive_file="${backup_dir}.tar.gz"

  info "Creating pre-change backup bundle for Section ${section_id}: ${reason}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would create backup bundle under: $backup_dir"
    return 0
  fi

  mkdir -p "$backup_dir" 2>>"$LOG_FILE" || {
    error "Could not create backup directory: $backup_dir"
    record_failure "prechange-backup-dir"
    return 1
  }

  {
    echo "Workstation pre-change backup"
    echo "Generated: $(date)"
    echo "Section: $section_id"
    echo "Reason: $reason"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "Script: $SCRIPT_NAME"
    echo "Run ID: $RUN_ID"
    echo
    echo "Detected OS"
    echo "-----------"
    [[ -f /etc/os-release ]] && cat /etc/os-release
  } > "${backup_dir}/README.txt"

  # Core package/repository and boot configuration.
  copy_if_exists_to_backup /etc/os-release "$backup_dir"
  copy_if_exists_to_backup /etc/os-release.pre-ageless "$backup_dir"
  copy_if_exists_to_backup /etc/lsb-release "$backup_dir"
  copy_if_exists_to_backup /etc/apt/sources.list "$backup_dir"
  copy_if_exists_to_backup /etc/apt/sources.list.d "$backup_dir"
  copy_if_exists_to_backup /etc/apt/keyrings "$backup_dir"
  copy_if_exists_to_backup /etc/apt/apt.conf.d "$backup_dir"
  copy_if_exists_to_backup /etc/default/grub "$backup_dir"
  copy_if_exists_to_backup /boot/grub/grub.cfg "$backup_dir"

  # Network/security/service configuration frequently touched by this script.
  copy_if_exists_to_backup /etc/fstab "$backup_dir"
  copy_if_exists_to_backup /etc/exports "$backup_dir"
  copy_if_exists_to_backup /etc/ssh/sshd_config "$backup_dir"
  copy_if_exists_to_backup /etc/ufw "$backup_dir"
  copy_if_exists_to_backup /etc/docker "$backup_dir"
  copy_if_exists_to_backup /etc/systemd/system "$backup_dir"
  copy_if_exists_to_backup /etc/agelesslinux.conf "$backup_dir"
  copy_if_exists_to_backup /etc/ageless "$backup_dir"
  copy_if_exists_to_backup /etc/userdb "$backup_dir"

  # Include script outputs if they exist.
  copy_if_exists_to_backup "$LOG_FILE" "$backup_dir"
  copy_if_exists_to_backup "$TRACE_FILE" "$backup_dir"
  copy_if_exists_to_backup "$REPORT_FILE" "$backup_dir"
  copy_if_exists_to_backup "$STATE_FILE" "$backup_dir"
  copy_if_exists_to_backup "$HISTORY_FILE" "$backup_dir"

  if tar -czf "$archive_file" -C "$(dirname "$backup_dir")" "$(basename "$backup_dir")" 2>>"$LOG_FILE"; then
    success "Pre-change backup archive created: $archive_file"
  else
    warn "Backup folder was created, but tar archive failed: $backup_dir"
  fi

  fix_user_file_ownership "$backup_dir"
  [[ -f "$archive_file" ]] && fix_user_file_ownership "$archive_file"

  state_record_event "prechange_backup" "$section_id" "${SECTION_LABELS[$section_id]:-manual}" "Backup" "$archive_file" "0"
  return 0
}

# Offer the config backup (and optionally a Timeshift snapshot) before a
# risky section runs.
maybe_create_prechange_backup() {
  local section_id="$1"
  local label="${SECTION_LABELS[$section_id]:-Section $section_id}"
  local reason
  reason="$(prechange_reason_for_section "$section_id")"

  section_requires_prechange_backup "$section_id" || return 0

  echo
  warn "Section ${section_id} - ${label} can make major system changes (${reason})."
  if confirm "Create a pre-change config backup bundle before continuing?" "Y"; then
    create_prechange_backup_bundle "$section_id" "$reason" || warn "Pre-change backup did not complete cleanly. Continuing only if you choose to proceed."
  else
    warn "Skipped pre-change backup for Section ${section_id}."
  fi

  if command_exists timeshift && confirm "Create a Timeshift snapshot before Section ${section_id}?" "N"; then
    local comment="Pre-change snapshot before Section ${section_id} - ${label}"
    if $DRY_RUN; then
      info "[DRY-RUN] Would run: sudo timeshift --create --comments '$comment' --tags O"
    elif sudo timeshift --create --comments "$comment" --tags O 2>&1 | tee -a "$LOG_FILE"; then
      success "Timeshift pre-change snapshot completed."
    else
      warn "Timeshift snapshot failed or was interrupted. Review output above."
      record_optional_failure "timeshift-prechange-section-${section_id}"
    fi
  fi
}
