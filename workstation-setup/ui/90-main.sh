# shellcheck shell=bash
# ============================================================================
# ui/90-main.sh - main() - program entry point
# ============================================================================
#
# main() parses arguments, installs the ERR/EXIT traps, validates sudo,
# detects the OS, loads saved status, starts state tracking, builds the
# navigation registry, then loops on the main menu until the user exits. It
# is called by setup.sh (and at the end of the single-file build) AFTER
# every module has been loaded.
#
# FUNCTIONS
#
#   main - Program entry: parse args, set traps, sudo check, detect OS, init
#       status/state/registry, then loop on the main menu.
#
# Used by: lib/92-app-installers.sh, sections/15-vscode-github.sh,
# sections/23-terraform-setup.sh, sections/24-proxmox-toolkit.sh,
# sections/33-ageless-linux.sh, sections/36-ansible-export.sh,
# ui/00-menus.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Program entry: parse args, set traps, sudo check, detect OS, init
# status/state/registry, then loop on the main menu.
main() {
  parse_args "$@"
  trap 'on_error_trap $? ${LINENO} "${BASH_COMMAND}"' ERR
  trap 'on_exit_trap' EXIT

  require_sudo
  detect_os
  ensure_dir "$DOWNLOAD_DIR"
  init_section_status
  load_section_status
  state_init
  init_navigation_registry

  info "Starting $SCRIPT_NAME as user: $STARTING_USER"
  info "Home detected: $STARTING_HOME"
  info "Log file: $LOG_FILE"
  info "Trace file: $TRACE_FILE"
  info "Dry-run mode: $DRY_RUN"
  info "Non-interactive mode: $NON_INTERACTIVE"

  local choice=""
  while true; do
    show_menu
    ask_menu "Select an option [1-13]: " || exit 0
    choice="$ASK_REPLY"
    case "$choice" in
      1) show_first_run_wizard; press_enter ;;
      2) handle_profiles_menu ;;
      3) show_category_browser ;;
      4) show_all_sections; press_enter ;;
      5) search_sections; press_enter ;;
      6) manage_favorites ;;
      7) run_category_selector; press_enter ;;
      8) run_registered_section 34; press_enter ;;
      9) run_registered_section 35; press_enter ;;
      10) run_registered_section 36; press_enter ;;
      11) run_registered_section 37; press_enter ;;
      12) run_all_sections; press_enter ;;
      13) success "Exiting."; exit 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done
}
