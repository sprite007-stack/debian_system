# shellcheck shell=bash
# ============================================================================
# sections/03-flatpak-apps.sh - Section 3 - Flatpak Applications
# ============================================================================
#
# Menu category : Base System Setup (core)
# Menu number   : 3   (legacy section ID 3)
# Entry point   : section_3_flatpak_apps()   registered in SECTION_FUNCS[3]
# Pre-change backup prompt : no
# In build profiles       : basic, power, media, full
#
# WHAT IT DOES
#
# Makes sure Flatpak + the Flathub remote exist, then installs a list of
# desktop apps as system Flatpaks (for example Angry IP Scanner, FreeTube,
# Plex HTPC, Notepad Next, Flatseal, FreeRDP). The list is an array of
# "app.id|Label" entries at the top of the function - edit it to add or
# remove apps.
#
# Flatpak is the default here because these apps ship consistently on
# Flathub on every supported distro.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 3 ----------
section_3_flatpak_apps() {
  show_section_header "Section 3 - Flatpak Applications"

  # v44 note: Flatpak remains the default for this section because several
  # desktop apps here are distributed consistently through Flathub. Snap
  # detection is still performed globally so Ubuntu/Zorin-specific sections
  # can offer Snap when it is the better install method.

  local failed=()
  local apps=(
    "org.angryip.ipscan|Angry IP Scanner"
    "io.freetubeapp.FreeTube|FreeTube"
    "com.github.iwalton3.jellyfin-media-player|Jellyfin Media Player"
    "tv.plex.PlexHTPC|Plex HTPC"
    "com.github.dail8859.NotepadNext|Notepad Next"
    "com.github.tchx84.Flatseal|Flatseal"
    "com.freerdp.FreeRDP|FreeRDP"
  )

  if ! ensure_flatpak_flathub; then
    warn "Flatpak/Flathub setup failed; skipping Flatpak applications."
    return 1
  fi

  local entry app_id label
  for entry in "${apps[@]}"; do
    IFS='|' read -r app_id label <<< "$entry"
    install_flatpak_app "$app_id" "$label" || failed+=("$label")
  done

  echo
  info "Section 3 summary:"
  echo "  Failed Flatpaks : ${#failed[@]}"
  section_result_summary "Section 3" "${#failed[@]}" "0" "0"
  if ((${#failed[@]} > 0)); then
    warn "Failed Flatpaks: ${failed[*]}"
  fi
}
