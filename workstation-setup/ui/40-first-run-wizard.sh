# shellcheck shell=bash
# ============================================================================
# ui/40-first-run-wizard.sh - First-run wizard
# ============================================================================
#
# Menu option 1: pre-flight checks (0), backup (35), choose a profile,
# validation report (21), each behind a Y/n question. Creates
# ~/.workstation_setup/first_run_wizard_seen.
#
# FUNCTIONS
#
#   show_first_run_wizard - Guided path: pre-flight, backup, choose a
#       profile, validation report.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Guided path: pre-flight, backup, choose a profile, validation report.
show_first_run_wizard() {
  clear
  echo -e "${BOLD}${CYAN}First-Run Wizard${NC}"
  echo -e "${CYAN}This guided path helps a new user run the script with less guessing.${NC}"
  echo
  echo "Recommended flow:"
  echo "  1. Run Pre-Flight Checks"
  echo "  2. Create a pre-change backup bundle"
  echo "  3. Choose a build profile"
  echo "  4. Run validation/reporting"
  echo "  5. Run Ageless Linux only as a final optional step"
  echo

  mkdir -p "$STATE_DIR" 2>/dev/null || true
  touch "$STATE_DIR/first_run_wizard_seen" 2>/dev/null || true

  if confirm "Run Pre-Flight Checks now?" "Y"; then
    run_registered_section 0
  fi

  if confirm "Run Backup Before Major Changes now?" "Y"; then
    run_registered_section 35
  fi

  if confirm "Open Build Profiles / Guided Setup now?" "Y"; then
    handle_profiles_menu
  fi

  if confirm "Run Validation Report now?" "Y"; then
    run_registered_section 21
  fi

  success "First-run wizard completed."
}
