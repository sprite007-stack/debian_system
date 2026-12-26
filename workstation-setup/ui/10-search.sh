# shellcheck shell=bash
# ============================================================================
# ui/10-search.sh - Section search
# ============================================================================
#
# Menu option 5: type a number, name or category and pick from the matches.
#
# FUNCTIONS
#
#   section_matches_query - True if a section's number, label or category
#       contains the search text.
#   search_sections - Prompt for a search term, list matches and offer to
#       run one.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Smart Navigation Helpers (v48) ----------
# These helpers make the script easier for new users by allowing them to
# search for sections, save frequently used sections as favorites, and run
# an entire category without hunting through submenus.
# True if a section's number, label or category contains the search text.
section_matches_query() {
  local sid="$1"
  local query_lc="$2"
  local group="${SECTION_GROUPS[$sid]:-}"
  local haystack
  haystack="$(section_display_id "$sid") ${sid} ${SECTION_LABELS[$sid]} ${GROUP_LABELS[$group]:-} ${group}"
  haystack="$(printf '%s' "$haystack" | tr '[:upper:]' '[:lower:]')"
  [[ "$haystack" == *"$query_lc"* ]]
}

# Prompt for a search term, list matches and offer to run one.
search_sections() {
  clear
  echo -e "${BOLD}${CYAN}Search Sections${NC}"
  echo
  local query query_lc sid matches=()
  ask_menu "Search by section number, name, or category: " || return 0
  query="$ASK_REPLY"
  query_lc="$(printf '%s' "$query" | tr '[:upper:]' '[:lower:]')"

  if [[ -z "$query_lc" ]]; then
    warn "Search term cannot be empty."
    return 0
  fi

  echo
  for sid in "${SECTION_IDS[@]}"; do
    if section_matches_query "$sid" "$query_lc"; then
      print_section_with_category "$sid"
      matches+=("$sid")
    fi
  done

  if ((${#matches[@]} == 0)); then
    warn "No matching sections found for: $query"
    return 0
  fi

  echo
  local choice
  ask_menu "Enter a new section number, l<legacy_id>, or press Enter to go back: " || return 0
  choice="$ASK_REPLY"
  if [[ -n "$choice" ]]; then
    local resolved
    resolved="$(resolve_section_selector "$choice")"
    if [[ -n "$resolved" ]] && section_exists "$resolved"; then
      run_registered_section "$resolved"
    else
      warn "Unknown section selector: $choice"
    fi
  fi
}
