# shellcheck shell=bash
# ============================================================================
# ui/00-menus.sh - Main menu, category browser and listings
# ============================================================================
#
# Everything that draws menus: the main 13-option menu (show_menu), category
# browsing and per-category menus, "run by category", and the list of all
# sections with new + legacy numbers. These functions only display and
# route; running is done by lib/60-section-runner.sh.
#
# FUNCTIONS
#
#   show_section_registry_summary - Print how many sections exist and
#       per-status counts.
#   show_submenu - Draw the menu for one category (its sections, colored by
#       status).
#   handle_submenu - Input loop for a category menu: run a section, run all
#       (a) or go back (b).
#   run_category_selector - Pick a category and run all of its sections
#       (with per-section prompts).
#   show_category_browser - Top-level list of categories; opens
#       handle_submenu for the chosen one.
#   show_menu - Draw the main 13-option menu.
#   show_all_sections - List every section with its new number, category and
#       legacy ID.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Print how many sections exist and per-status counts.
show_section_registry_summary() {
  local group="$1"
  local sid
  for sid in "${NAV_SECTION_IDS[@]}"; do
    [[ "${SECTION_GROUPS[$sid]:-}" == "$group" ]] || continue
    print_section_with_category "$sid"
  done
}

# Draw the menu for one category (its sections, colored by status).
show_submenu() {
  local group="$1"
  clear
  echo -e "${BOLD}${CYAN}${GROUP_LABELS[$group]}${NC}"
  echo -e "${CYAN}${GROUP_DESCRIPTIONS[$group]:-Browse and run sections in this category.}${NC}"
  echo
  echo -e "${CYAN}Log file   : ${LOG_FILE}${NC}"
  echo -e "${CYAN}Report file: ${REPORT_FILE}${NC}"
  echo
  echo -e "${GREEN}Green${NC} = completed   ${RED}Red${NC} = failed   ${YELLOW}Yellow${NC} = running"
  echo
  show_section_registry_summary "$group"
  echo " a) Run all sections in this submenu"
  echo " b) Back"
  echo
}

# Input loop for a category menu: run a section, run all (a) or go back (b).
handle_submenu() {
  local group="$1"
  local choice=""
  while true; do
    show_submenu "$group"
    ask_menu "Select a new section number, legacy ID as l<ID>, 'a', or 'b': " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      a|A)
        run_group_sections "$group"
        press_enter
        ;;
      b|B)
        return 0
        ;;
      ''|*[!0-9]*)
        warn "Invalid selection."
        press_enter
        ;;
      *)
        local resolved
        resolved="$(resolve_section_selector "$choice")"
        if [[ -n "$resolved" && "${SECTION_GROUPS[$resolved]:-}" == "$group" ]]; then
          run_registered_section "$resolved"
        else
          warn "$choice is not part of ${GROUP_LABELS[$group]} or is not a valid section selector."
          warn "Tip: use the new number shown in the menu, or l<legacy_id> such as l33."
        fi
        press_enter
        ;;
    esac
  done
}

# Pick a category and run all of its sections (with per-section prompts).
run_category_selector() {
  local groups=(core terminal gui apps health storage automation infrastructure)
  local choice group idx=1
  clear
  echo -e "${BOLD}${CYAN}Run Sections by Category${NC}"
  echo
  for group in "${groups[@]}"; do
    printf "%2d) %b%s${NC}\n" "$idx" "$(group_color "$group")" "${GROUP_LABELS[$group]}"
    idx=$((idx + 1))
  done
  echo " 9) Back"
  echo
  ask_menu "Select a category [1-9]: " || return 0
  choice="$ASK_REPLY"
  if [[ "$choice" == "9" ]]; then
    return 0
  fi
  if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#groups[@]} )); then
    group="${groups[$((choice - 1))]}"
    run_group_sections "$group"
  else
    warn "Invalid category selection."
  fi
}

# Top-level list of categories; opens handle_submenu for the chosen one.
show_category_browser() {
  local idx=1 group choice
  local groups=(core terminal gui apps health storage automation infrastructure)
  while true; do
    clear
    echo -e "${BOLD}${CYAN}Browse Categories${NC}"
    echo -e "${CYAN}Choose a category to see its sections. Each category includes a short description.${NC}"
    echo
    for group in "${groups[@]}"; do
      printf "%2d) %b%s${NC}\n" "$idx" "$(group_color "$group")" "${GROUP_LABELS[$group]}"
      printf "    %s\n" "${GROUP_DESCRIPTIONS[$group]:-}"
      idx=$((idx + 1))
    done
    echo " 9) Back"
    echo
    ask_menu "Select a category [1-9]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1|2|3|4|5|6|7|8)
        group="${groups[$((choice - 1))]}"
        handle_submenu "$group"
        ;;
      9) return 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
    idx=1
  done
}

# Draw the main 13-option menu.
show_menu() {
  clear
  echo -e "${BOLD}${CYAN}LMDE / Ubuntu / Zorin Interactive Setup Script v61${NC}"
  echo -e "${CYAN}Major UX release: category numbering, legacy mapping, cleaner navigation, and first-run wizard.${NC}"
  echo
  echo -e "${CYAN}Log file         : ${LOG_FILE}${NC}"
  echo -e "${CYAN}Report file      : ${REPORT_FILE}${NC}"
  echo -e "${CYAN}Dry-run          : ${DRY_RUN}${NC}"
  echo -e "${CYAN}Non-interactive  : ${NON_INTERACTIVE}${NC}"
  echo
  echo -e "${GREEN}Green${NC} = completed   ${RED}Red${NC} = failed   ${YELLOW}Yellow${NC} = running"
  echo
  echo " 1) First-run wizard / recommended guided path"
  echo " 2) Build profiles / Guided setup"
  echo " 3) Browse categories and sections"
  echo " 4) Show all sections with new + legacy numbers"
  echo " 5) Search sections"
  echo " 6) Favorite sections"
  echo " 7) Run sections by category"
  echo " 8) State tracking / Install history"
  echo " 9) Backup before major changes"
  echo "10) Ansible export mode"
  echo "11) Dotfiles / Settings Sync"
  echo "12) Run ALL sections (prompt before each)"
  echo "13) Exit"
  echo
}

# List every section with its new number, category and legacy ID.
show_all_sections() {
  clear
  echo -e "${BOLD}${CYAN}All Registered Sections${NC}"
  echo -e "${CYAN}Tip: category labels show where each section lives in the main submenu structure.${NC}"
  echo
  local sid
  echo -e "${CYAN}New numbers are category-organized. Legacy IDs are shown for older notes/tests.${NC}"
  echo -e "${CYAN}To run a legacy ID from prompts, type l<ID>, for example l33.${NC}"
  echo
  for sid in "${NAV_SECTION_IDS[@]}"; do
    print_section_with_category "$sid"
  done
  echo
}
