# shellcheck shell=bash
# ============================================================================
# sections/33-ageless-linux.sh - Section 33 - Ageless Linux Compatibility Toolkit
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 37   (legacy section ID 33)
# Entry point   : section_33_ageless_linux_toolkit()   registered in SECTION_FUNCS[33]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : privacy, full
#
# WHAT IT DOES
#
# Compatibility toolkit for the "Ageless Linux" OS-identity overlay. It
# installs a helper tool (ageless-linux-tool, kept as assets/ageless-linux-tool.sh) and can run it. The
# tool can rewrite /etc/os-release and /etc/lsb-release (originals saved as
# *.pre-ageless), create /etc/ageless metadata, neutralize systemd userdb
# entries, install a persistent timer, and revert everything. Always dry-run
# first.
#
# Why it matters for the rest of the script: detect_os (lib/80) has special
# handling when /etc/os-release says ID=ageless, and this is the riskiest
# section, so the profiles place it last.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the helper tool, which moved to assets/ ----



# ---------- Section 33 ----------
section_33_ageless_linux_toolkit() {
  show_section_header "Section 33 - Ageless Linux Compatibility Toolkit"

  local tool_path="/usr/local/sbin/ageless-linux-tool"
  local project_dir="${STARTING_HOME}/Projects/ageless-linux"
  local local_copy="${project_dir}/ageless-linux-tool"
  local notes_file="${project_dir}/README.txt"
  local choice=""

  warn "This section can rewrite /etc/os-release and create /etc/ageless metadata."
  warn "Use dry-run first. Reboot or fully log out/in after applying userdb changes."
  warn "This is a technical compatibility tool, not legal advice."

  if ! command_exists python3; then
    warn "python3 is recommended for safe JSON userdb merging. Installing it now."
    pkg_install python3 || record_optional_failure "ageless-python3"
  fi

  ensure_user_dirs "$project_dir"

  info "Installing managed Ageless Linux helper: $tool_path"
  if ! $DRY_RUN; then
    # The helper tool is a real file (assets/ageless-linux-tool.sh, embedded by
    # build.sh in the single-file build) installed root:root 0755.
    if ! install_asset ageless-linux-tool.sh "$tool_path" 0755; then
      error "Could not install $tool_path"
      return 1
    fi
    sudo cp "$tool_path" "$local_copy" 2>/dev/null || true
    fix_user_file_ownership "$local_copy"
    success "Installed $tool_path"
  else
    info "[DRY-RUN] Would write $tool_path and $local_copy"
  fi

  if ! $DRY_RUN; then
    cat > "$notes_file" <<'EOF'
Ageless Linux Compatibility Toolkit

Recommended workflow:
  1. Dry-run: sudo ageless-linux-tool --dry-run
  2. Apply: sudo ageless-linux-tool --accept
  3. Optional persistent timer: sudo ageless-linux-tool --accept --persistent
  4. Revert: sudo ageless-linux-tool --revert

This helper preserves base OS metadata so the workstation setup script can still detect LMDE, Ubuntu, or Zorin after /etc/os-release is changed. Reboot or fully log out/in after applying userdb changes. This is a technical compatibility helper, not legal advice.
EOF
    fix_user_file_ownership "$notes_file"
    success "Wrote notes: $notes_file"
  fi

  while true; do
    echo
    echo "Ageless Linux options:"
    echo " 1) Analyze / dry-run Ageless compatibility"
    echo " 2) Apply Ageless compatibility setup"
    echo " 3) Apply Ageless compatibility setup with persistent timer"
    echo " 4) Revert Ageless compatibility setup"
    echo " 5) Show notes"
    echo " 6) Back"
    ask_menu "Select an option [1-6]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1)
        if sudo "$tool_path" --dry-run; then
          success "Ageless dry-run completed. No changes were made."
        else
          warn "Ageless dry-run returned an error. Review output above."
        fi
        press_enter
        ;;
      2)
        if sudo "$tool_path" --accept; then
          success "Ageless compatibility setup applied. Reboot or fully log out/in."
        else
          warn "Ageless compatibility setup returned an error. Review output above."
        fi
        press_enter
        ;;
      3)
        if sudo "$tool_path" --accept --persistent; then
          success "Ageless compatibility setup with persistent timer applied. Reboot or fully log out/in."
        else
          warn "Ageless persistent setup returned an error. Review output above."
        fi
        press_enter
        ;;
      4)
        if sudo "$tool_path" --revert; then
          success "Ageless compatibility setup reverted. Reboot or fully log out/in."
        else
          warn "Ageless revert returned an error. Review output above."
        fi
        press_enter
        ;;
      5)
        [[ -f "$notes_file" ]] && sed -n '1,160p' "$notes_file" || warn "Notes file not found."
        press_enter
        ;;
      6) break ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done

  success "Ageless Linux Compatibility Toolkit section completed."
}
