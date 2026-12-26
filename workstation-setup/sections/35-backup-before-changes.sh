# shellcheck shell=bash
# ============================================================================
# sections/35-backup-before-changes.sh - Section 35 - Backup Before Major Changes
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 36   (legacy section ID 35)
# Entry point   : section_35_backup_before_major_changes()   registered in SECTION_FUNCS[35]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Manual versions of the automatic safety net: create a pre-change config
# backup bundle (lib/50) and/or a Timeshift snapshot, list the sections that
# trigger automatic backup prompts, and show recent backup archives.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 35 ----------
section_35_backup_before_major_changes() {
  show_section_header "Section 35 - Backup Before Major Changes"

  local required_failed=()
  local optional_failed=()
  local skipped=()

  info "This section creates quick rollback support before major changes."
  echo "It creates a compressed config backup bundle under: ${PRECHANGE_BACKUP_DIR}"
  echo "It can also create an optional Timeshift snapshot when Timeshift is installed/configured."
  echo

  if confirm "Create a manual pre-change config backup bundle now?" "Y"; then
    create_prechange_backup_bundle "35" "manual backup before major changes" || required_failed+=("manual-prechange-backup")
  else
    skipped+=("manual-prechange-backup")
    warn "Skipped manual config backup bundle."
  fi

  if command_exists timeshift; then
    if confirm "Create a manual Timeshift snapshot now?" "N"; then
      local comment="Manual pre-change snapshot from workstation setup Section 35"
      if $DRY_RUN; then
        info "[DRY-RUN] Would run: sudo timeshift --create --comments '$comment' --tags O"
      elif sudo timeshift --create --comments "$comment" --tags O 2>&1 | tee -a "$LOG_FILE"; then
        success "Manual Timeshift snapshot completed."
      else
        warn "Manual Timeshift snapshot failed or was interrupted."
        optional_failed+=("timeshift-manual-snapshot")
        record_optional_failure "timeshift-manual-snapshot"
      fi
    else
      skipped+=("timeshift-manual-snapshot")
    fi
  else
    warn "Timeshift is not installed; skipping Timeshift snapshot option."
    skipped+=("timeshift-not-installed")
  fi

  echo
  info "Risk-aware automatic backup prompts are enabled for these sections:"
  echo "  1  - System Update & Upgrade"
  echo "  4  - Docker Repo Setup / Validation"
  echo "  10 - Firewall (UFW)"
  echo "  16 - OpenSSH Server"
  echo "  18 - NFS/SMB Mounts and fstab Validation"
  echo "  22 - Ansible Automation Setup"
  echo "  23 - Terraform Setup"
  echo "  26 - Home Lab Docker Stack Installer"
  echo "  30 - Laptop Brightness / Backlight Toolkit"
  echo "  32 - Diagnostics Dashboard / Auto-Fix"
  echo "  33 - Ageless Linux Compatibility Toolkit"

  echo
  if [[ -d "$PRECHANGE_BACKUP_DIR" ]]; then
    info "Recent pre-change backup archives:"
    find "$PRECHANGE_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' -printf '  %TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | tail -10 || true
  fi

  section_result_summary "Section 35 - Backup Before Major Changes" "${#required_failed[@]}" "${#optional_failed[@]}" "${#skipped[@]}"

  if ((${#required_failed[@]} > 0)); then
    warn "Backup section completed with required warnings: ${required_failed[*]}"
    return 1
  fi

  success "Backup Before Major Changes section completed."
}
