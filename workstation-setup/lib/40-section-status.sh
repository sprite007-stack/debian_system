# shellcheck shell=bash
# ============================================================================
# lib/40-section-status.sh - Per-section status persistence and menu coloring
# ============================================================================
#
# Remembers which sections have completed between runs. Status lives in
# SECTION_STATUS (memory) and STATUS_FILE (~/.workstation_setup_status, one
# "ID=status" line per section). format_menu_item uses it to color menu
# entries green/red/yellow.
#
# FUNCTIONS
#
#   init_section_status - Set every section in SECTION_STATUS to "pending".
#   load_section_status - Read saved ID=status lines from STATUS_FILE back
#       into SECTION_STATUS.
#   save_section_status - Write SECTION_STATUS out to STATUS_FILE (one
#       ID=status line per section).
#   format_menu_item - Print one menu line colored by status: green
#       complete, red failed, yellow running.
#
# Used by: lib/60-section-runner.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section Status ----------
# Set every section in SECTION_STATUS to "pending".
init_section_status() {
  local i
  for i in "${SECTION_IDS[@]}"; do
    SECTION_STATUS[$i]="pending"
  done
}

# Read saved ID=status lines from STATUS_FILE back into SECTION_STATUS.
load_section_status() {
  if [[ -f "$STATUS_FILE" ]]; then
    while IFS='=' read -r key value; do
      [[ "$key" =~ ^[0-9]+$ ]] || continue
      SECTION_STATUS["$key"]="$value"
    done < "$STATUS_FILE"
  fi
}

# Write SECTION_STATUS out to STATUS_FILE (one ID=status line per section).
save_section_status() {
  : > "$STATUS_FILE"
  local i
  for i in "${SECTION_IDS[@]}"; do
    echo "${i}=${SECTION_STATUS[$i]:-pending}" >> "$STATUS_FILE"
  done
}

# Print one menu line colored by status: green complete, red failed, yellow
# running.
format_menu_item() {
  local number="$1"
  local label="$2"
  local status="${SECTION_STATUS[$number]:-pending}"

  case "$status" in
    complete)
      printf "${GREEN}%3s) %s${NC}\n" "$number" "$label"
      ;;
    failed)
      printf "${RED}%3s) %s${NC}\n" "$number" "$label"
      ;;
    running)
      printf "${YELLOW}%3s) %s${NC}\n" "$number" "$label"
      ;;
    *)
      printf "%3s) %s\n" "$number" "$label"
      ;;
  esac
}
