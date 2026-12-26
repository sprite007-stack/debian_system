# shellcheck shell=bash
# ============================================================================
# ui/30-profiles.sh - Build profiles / guided setup
# ============================================================================
#
# Menu option 2: a profile is a curated, ordered list of section IDs
# (defined in lib/10-section-registry.sh as PROFILE_SECTIONS): basic, power,
# devops, network, media, privacy, full. These functions list, describe and
# run them. The media profile also sets JD_INSTALL_MODE so Section 14 skips
# its question.
#
# FUNCTIONS
#
#   profile_exists - True if a profile id is defined in PROFILE_LABELS.
#   print_profile_sections - Print the sections that make up a profile.
#   run_profile - Run a profile's sections in order (confirming first);
#       handles profile-specific defaults such as JD_INSTALL_MODE.
#   show_profiles_menu - Draw the list of build profiles.
#   show_profile_details - Show a profile's description and sections.
#   handle_profiles_menu - Input loop for the profiles menu.
#
# Used by: ui/40-first-run-wizard.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Build Profile Helpers (v55) ----------
# Profiles reduce guessing for new users. Each profile is a curated list of
# existing section IDs. The normal section registry remains the source of truth.
# True if a profile id is defined in PROFILE_LABELS.
profile_exists() {
  local profile_id="$1"
  [[ -n "${PROFILE_LABELS[$profile_id]:-}" ]]
}

# Print the sections that make up a profile.
print_profile_sections() {
  local profile_id="$1"
  local sid
  for sid in ${PROFILE_SECTIONS[$profile_id]:-}; do
    if section_exists "$sid"; then
      print_section_with_category "$sid"
    else
      warn "Profile ${profile_id} references unknown Section ${sid}"
    fi
  done
}

# Run a profile's sections in order (confirming first); handles
# profile-specific defaults such as JD_INSTALL_MODE.
run_profile() {
  local profile_id="$1"
  local sid

  if ! profile_exists "$profile_id"; then
    warn "Unknown profile: $profile_id"
    return 1
  fi

  clear
  echo -e "${BOLD}${CYAN}Build Profile: ${PROFILE_LABELS[$profile_id]}${NC}"
  echo
  echo "${PROFILE_DESCRIPTIONS[$profile_id]}"
  echo
  echo "Sections included:"
  print_profile_sections "$profile_id"
  echo

  if ! confirm "Run this build profile now?" "N"; then
    warn "Profile run cancelled."
    return 0
  fi

  state_record_event "profile_start" "" "${PROFILE_LABELS[$profile_id]}" "Build Profile" "running" "0"

  for sid in ${PROFILE_SECTIONS[$profile_id]}; do
    if ! section_exists "$sid"; then
      warn "Skipping unknown Section $sid from profile $profile_id"
      continue
    fi

    if confirm "Run $(section_display_id "$sid")) ${SECTION_LABELS[$sid]} (legacy Section ${sid})?" "Y"; then
      if [[ "$profile_id" == "media" && "$sid" == "14" ]]; then
        JD_INSTALL_MODE=official run_registered_section "$sid"
      else
        run_registered_section "$sid"
      fi
    else
      warn "Skipped Section ${sid} - ${SECTION_LABELS[$sid]}"
    fi
  done

  state_record_event "profile_end" "" "${PROFILE_LABELS[$profile_id]}" "Build Profile" "complete" "0"
  state_write_snapshot
  success "Build profile completed: ${PROFILE_LABELS[$profile_id]}"
}

# Draw the list of build profiles.
show_profiles_menu() {
  local idx=1 profile_id
  clear
  echo -e "${BOLD}${CYAN}Build Profiles / Guided Setup${NC}"
  echo -e "${CYAN}Profiles run selected sections in a recommended order.${NC}"
  echo -e "${CYAN}Every section still asks before it runs, so this remains safe to test.${NC}"
  echo

  for profile_id in "${PROFILE_IDS[@]}"; do
    printf "%2d) %s\n" "$idx" "${PROFILE_LABELS[$profile_id]}"
    printf "    %s\n" "${PROFILE_DESCRIPTIONS[$profile_id]}"
    idx=$((idx + 1))
  done
  echo " 8) Show profile section details"
  echo " 9) Back"
  echo
}

# Show a profile's description and sections.
show_profile_details() {
  local idx=1 profile_id choice selected
  clear
  echo -e "${BOLD}${CYAN}Profile Section Details${NC}"
  echo
  for profile_id in "${PROFILE_IDS[@]}"; do
    printf "%2d) %s\n" "$idx" "${PROFILE_LABELS[$profile_id]}"
    idx=$((idx + 1))
  done
  echo
  ask_menu "Select a profile to inspect [1-${#PROFILE_IDS[@]}], or Enter to go back: " || return 0
  choice="$ASK_REPLY"
  [[ -n "$choice" ]] || return 0
  if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#PROFILE_IDS[@]} )); then
    selected="${PROFILE_IDS[$((choice - 1))]}"
    clear
    echo -e "${BOLD}${CYAN}${PROFILE_LABELS[$selected]}${NC}"
    echo
    echo "${PROFILE_DESCRIPTIONS[$selected]}"
    echo
    print_profile_sections "$selected"
  else
    warn "Invalid profile selection."
  fi
}

# Input loop for the profiles menu.
handle_profiles_menu() {
  local choice profile_id
  while true; do
    show_profiles_menu
    ask_menu "Select a profile [1-9]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1|2|3|4|5|6|7)
        profile_id="${PROFILE_IDS[$((choice - 1))]}"
        run_profile "$profile_id"
        press_enter
        ;;
      8)
        show_profile_details
        press_enter
        ;;
      9)
        return 0
        ;;
      *)
        warn "Invalid selection."
        press_enter
        ;;
    esac
  done
}
