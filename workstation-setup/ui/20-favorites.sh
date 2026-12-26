# shellcheck shell=bash
# ============================================================================
# ui/20-favorites.sh - Favorite sections
# ============================================================================
#
# Menu option 6: keep a personal short list of sections in FAVORITES_FILE
# (~/.workstation_setup_favorites) and run them together.
#
# FUNCTIONS
#
#   favorite_exists - True if a section is already in the favorites file.
#   add_favorite_section - Add a section ID (new number or l<ID>) to
#       FAVORITES_FILE.
#   remove_favorite_section - Remove a section ID from FAVORITES_FILE.
#   list_favorite_sections - Print the favorites with labels.
#   run_favorite_sections - Run every favorite (with prompts).
#   manage_favorites - Favorites menu: list, add, remove, run.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# True if a section is already in the favorites file.
favorite_exists() {
  local sid="$1"
  [[ -f "$FAVORITES_FILE" ]] && grep -Fxq "$sid" "$FAVORITES_FILE"
}

# Add a section ID (new number or l<ID>) to FAVORITES_FILE.
add_favorite_section() {
  local sid="$1"
  sid="$(resolve_section_selector "$sid")"
  if [[ -z "$sid" || ! -n "${SECTION_FUNCS[$sid]:-}" ]]; then
    warn "Unknown section selector."
    return 1
  fi
  touch "$FAVORITES_FILE"
  if favorite_exists "$sid"; then
    success "Section $sid is already a favorite."
  else
    echo "$sid" >> "$FAVORITES_FILE"
    success "Added Section $sid to favorites."
  fi
}

# Remove a section ID from FAVORITES_FILE.
remove_favorite_section() {
  local sid="$1"
  if [[ ! -f "$FAVORITES_FILE" ]]; then
    warn "No favorites file exists yet."
    return 0
  fi
  grep -Fxv "$sid" "$FAVORITES_FILE" > "${FAVORITES_FILE}.tmp" || true
  mv "${FAVORITES_FILE}.tmp" "$FAVORITES_FILE"
  success "Removed Section $sid from favorites if it existed."
}

# Print the favorites with labels.
list_favorite_sections() {
  if [[ ! -s "$FAVORITES_FILE" ]]; then
    warn "No favorites saved yet."
    return 1
  fi
  local sid
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if section_exists "$sid"; then
      print_section_with_category "$sid"
    fi
  done < "$FAVORITES_FILE"
}

# Run every favorite (with prompts).
run_favorite_sections() {
  if [[ ! -s "$FAVORITES_FILE" ]]; then
    warn "No favorites saved yet."
    return 0
  fi
  local sid
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if section_exists "$sid" && confirm "Run Section ${sid} - ${SECTION_LABELS[$sid]}?" "Y"; then
      run_registered_section "$sid"
    fi
  done < "$FAVORITES_FILE"
}

# Favorites menu: list, add, remove, run.
manage_favorites() {
  local choice sid
  while true; do
    clear
    echo -e "${BOLD}${CYAN}Favorite Sections${NC}"
    echo
    list_favorite_sections || true
    echo
    echo "1) Add a favorite section"
    echo "2) Remove a favorite section"
    echo "3) Run favorite sections"
    echo "4) Back"
    echo
    ask_menu "Select an option [1-4]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1) ask "New section number or l<legacy_id> to add: " ""; sid="$ASK_REPLY"; add_favorite_section "$sid"; press_enter ;;
      2) ask "Legacy/internal section ID to remove: " ""; sid="$ASK_REPLY"; remove_favorite_section "$sid"; press_enter ;;
      3) run_favorite_sections; press_enter ;;
      4) return 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done
}
