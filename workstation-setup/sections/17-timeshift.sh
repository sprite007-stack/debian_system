# shellcheck shell=bash
# ============================================================================
# sections/17-timeshift.sh - Section 17 - Timeshift Snapshot / Rollback
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 30   (legacy section ID 17)
# Entry point   : section_17_timeshift_snapshot()   registered in SECTION_FUNCS[17]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Timeshift snapshot management: install if missing, show status and
# existing snapshots, detect the snapshot device and free space, create a
# new snapshot, and delete older snapshots by count. The first RSYNC
# snapshot can sit at 0% for a long time - that is normal.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 17 ----------
section_17_timeshift_snapshot() {
  show_section_header "Section 17 - Timeshift Snapshot / Rollback"

  local snapshot_tag snapshot_comment delete_count existing_count
  local timeshift_list_output="" timeshift_check_output="" timeshift_create_log=""
  local first_run_mode=false selected_device="" selected_path="" selected_mode="" free_space_human=""
  local run_id="" create_rc=0

  if ! command_exists timeshift; then
    if confirm "Timeshift is not installed. Install it now?" "Y"; then
      if pkg_install timeshift; then
        success "Installed Timeshift"
      else
        error "Failed to install Timeshift"
        record_failure "timeshift-install"
        return 1
      fi
    else
      warn "Skipped Timeshift installation."
      return 0
    fi
  fi

  info "Checking Timeshift status..."
  timeshift_check_output="$(sudo timeshift --check 2>&1 || true)"
  printf '%s\n' "$timeshift_check_output" | tee -a "$LOG_FILE" >/dev/null

  echo
  info "Existing Timeshift snapshots:"
  timeshift_list_output="$(sudo timeshift --list 2>&1 || true)"
  printf '%s\n' "$timeshift_list_output" | tee -a "$LOG_FILE"

  if grep -Fqi "First run mode (config file not found)" <<< "$timeshift_list_output"; then
    first_run_mode=true
    warn "Timeshift is in first-run mode and has not been fully configured yet."
    warn "The first RSYNC snapshot can take a long time and may appear to sit at 0.00% for quite a while."
  fi

  if grep -Fq "No snapshots found" <<< "$timeshift_list_output"; then
    warn "No snapshots were found on the selected Timeshift device yet."
  fi

  selected_device="$(awk -F': ' '/^Device[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"
  selected_path="$(awk -F': ' '/^Path[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"
  selected_mode="$(awk -F': ' '/^Mode[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"

  if [[ -n "$selected_device" ]]; then
    info "Selected snapshot device : $selected_device"
  fi
  if [[ -n "$selected_path" ]]; then
    info "Snapshot path            : $selected_path"
    free_space_human="$(df -h "$selected_path" 2>/dev/null | awk 'NR==2 {print $4 " free of " $2}')"
    if [[ -n "$free_space_human" ]]; then
      info "Free space on device     : $free_space_human"
    fi
  fi
  if [[ -n "$selected_mode" ]]; then
    info "Snapshot mode            : $selected_mode"
  fi

  existing_count="$(grep -Ec '^>[[:space:]]|^[[:space:]]*[0-9]{4}-' <<< "$timeshift_list_output" || true)"
  info "Detected snapshot count: ${existing_count:-0}"

  echo
  info "Recommended flow:"
  echo "  1) Confirm the snapshot device/path above are correct"
  echo "  2) Create the first snapshot only when you are ready to let it run"
  echo "  3) Expect the first RSYNC snapshot to be much slower than later ones"

  if ! confirm "Create a new Timeshift snapshot now?" "Y"; then
    warn "Skipped snapshot creation."
  else
    ask "Snapshot tag [O]=On-demand or [B]=Boot (default O): " "O"
    snapshot_tag="$ASK_REPLY"
    snapshot_tag="${snapshot_tag:-O}"
    case "${snapshot_tag^^}" in
      B) snapshot_tag="B" ;;
      *) snapshot_tag="O" ;;
    esac

    ask "Snapshot comment [Workstation setup manual snapshot]: " "Workstation setup manual snapshot"

    snapshot_comment="$ASK_REPLY"
    snapshot_comment="${snapshot_comment:-Workstation setup manual snapshot}"

    echo
    if $first_run_mode; then
      warn "This appears to be your first Timeshift snapshot."
      warn "It may stay at 0.00% for several minutes while Timeshift scans and builds the initial RSYNC baseline."
    fi

    info "Creating Timeshift snapshot. Leave this running until Timeshift exits."
    run_id="$(date +%Y%m%d%H%M%S)"
    timeshift_create_log="/tmp/timeshift_create_${run_id}.log"
    : > "$timeshift_create_log"

    if sudo timeshift --create --comments "$snapshot_comment" --tags "$snapshot_tag" 2>&1 | tee -a "$LOG_FILE" "$timeshift_create_log"; then
      create_rc=0
    else
      create_rc=$?
    fi

    if (( create_rc != 0 )); then
      error "Timeshift snapshot command exited with a non-zero status."
      record_failure "timeshift-create"
      warn "Review the output above and $timeshift_create_log for the exact Timeshift error."
      return 1
    fi

    if grep -Eqi 'snapshot saved successfully|Tagged snapshot|created successfully|created new snapshot' "$timeshift_create_log"; then
      success "Timeshift snapshot created"
    else
      success "Timeshift command completed. Verifying snapshot list next."
    fi
  fi

  if confirm "Show Timeshift snapshots again now?" "Y"; then
    sudo timeshift --list 2>&1 | tee -a "$LOG_FILE" || true
  fi

  if confirm "Delete older snapshots by count?" "N"; then
    ask "How many oldest snapshots would you like to delete? [0]: " "0"
    delete_count="$ASK_REPLY"
    delete_count="${delete_count:-0}"
    if [[ "$delete_count" =~ ^[0-9]+$ ]] && (( delete_count > 0 )); then
      warn "Automated delete-by-count behavior varies across Timeshift builds."
      warn "Use the Timeshift GUI or 'sudo timeshift --delete' manually if you want tightly controlled cleanup."
    else
      info "No snapshots selected for deletion."
    fi
  fi

  echo
  warn "To restore a snapshot later, boot into a safe environment if needed and run: sudo timeshift --restore"
  success "Timeshift snapshot / rollback section completed."
}
