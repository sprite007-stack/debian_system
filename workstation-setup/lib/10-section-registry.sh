# shellcheck shell=bash
# ============================================================================
# lib/10-section-registry.sh - Section registry, menu categories and build profiles
# ============================================================================
#
# The table of contents the whole menu system reads. All parallel arrays are
# keyed by the LEGACY section ID (0-37):
#
#   SECTION_IDS / SECTION_LABELS / SECTION_FUNCS   what exists and which function runs it
#
#   SECTION_GROUPS, GROUP_LABELS, GROUP_DESCRIPTIONS   menu category of each section
#
#   NAV_SECTION_IDS   display order; position = the new v61 menu number
#
#   PROFILE_IDS/LABELS/DESCRIPTIONS/SECTIONS   build profiles and their section lists
#
#   SECTION_STATUS   runtime status per section (pending/running/complete/failed)
#
# init_navigation_registry builds the two-way map between new menu numbers
# and legacy IDs. The helper functions at the end resolve what the user
# typed (new number or l<ID>) and print a section with its colored category
# label.
#
# ADDING A SECTION: see README.md ("Adding a new section").
#
# Used by: lib/60-section-runner.sh, ui/00-menus.sh, ui/10-search.sh,
# ui/20-favorites.sh, ui/30-profiles.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). This module also runs statements at load time (see above).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----

declare -A SECTION_STATUS

declare -a SECTION_IDS=(0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37)
declare -A SECTION_LABELS=(
  [0]="Pre-Flight Checks"
  [1]="System Update & Upgrade"
  [2]="Core Packages and Vendor Apps"
  [3]="Flatpak Applications"
  [4]="Docker Repo Setup / Validation"
  [5]="Fonts Installation"
  [6]="Set Monospace Font"
  [7]="ZSH Default Shell Setup"
  [8]="Oh-My-Zsh + Powerlevel10k + Plugins"
  [9]="Date/Time and Privacy Preferences"
  [10]="Firewall (UFW)"
  [11]="Nemo File Manager Preferences"
  [12]="Nemo Enhancements"
  [13]="WinBoat"
  [14]="JDownloader"
  [15]="VS Code + GitHub Setup"
  [16]="OpenSSH Server"
  [17]="Timeshift Snapshot / Rollback"
  [18]="NFS/SMB Mounts and fstab Validation"
  [19]="Developer CLI Tools"
  [20]="System Diagnostics Bundle"
  [21]="Validation Report"
  [22]="Ansible Automation Setup"
  [23]="Terraform Setup"
  [24]="Proxmox Toolkit"
  [25]="Synology Toolkit"
  [26]="Home Lab Docker Stack Installer"
  [27]="Network Engineer Toolkit"
  [28]="Logging / Diagnostics Toolkit"
  [29]="Media / Download Power Toolkit"
  [30]="Laptop Brightness / Backlight Toolkit"
  [31]="Desktop Environment Awareness / Tweaks"
  [32]="Diagnostics Dashboard / Auto-Fix"
  [33]="Ageless Linux Compatibility Toolkit"
  [34]="State Tracking / Install History"
  [35]="Backup Before Major Changes"
  [36]="Ansible Export Mode"
  [37]="Dotfiles / Settings Sync"
)
declare -A SECTION_FUNCS=(
  [0]="section_0_preflight"
  [1]="section_1_system_update"
  [2]="section_2_core_and_vendor_apps"
  [3]="section_3_flatpak_apps"
  [4]="section_4_docker_repo"
  [5]="section_5_install_fonts"
  [6]="section_6_set_monospace_font"
  [7]="section_7_zsh_default_shell"
  [8]="section_8_oh_my_zsh_and_plugins"
  [9]="section_9_date_time"
  [10]="section_10_firewall"
  [11]="section_11_nemo_preferences"
  [12]="section_12_nemo_enhancements"
  [13]="section_13_winboat"
  [14]="section_14_jdownloader"
  [15]="section_15_vscode"
  [16]="section_16_openssh_server"
  [17]="section_17_timeshift_snapshot"
  [18]="section_18_mounts_and_fstab"
  [19]="section_19_dev_tools_profile"
  [20]="section_20_system_diagnostics_bundle"
  [21]="section_21_validation_report"
  [22]="section_22_ansible_setup"
  [23]="section_23_terraform_setup"
  [24]="section_24_proxmox_toolkit"
  [25]="section_25_synology_toolkit"
  [26]="section_26_docker_stack_installer"
  [27]="section_27_network_engineer_toolkit"
  [28]="section_28_logging_diagnostics_toolkit"
  [29]="section_29_media_download_power_toolkit"
  [30]="section_30_laptop_brightness_backlight_toolkit"
  [31]="section_31_desktop_environment_awareness"
  [32]="section_32_diagnostics_dashboard_autofix"
  [33]="section_33_ageless_linux_toolkit"
  [34]="section_34_state_tracking_install_history"
  [35]="section_35_backup_before_major_changes"
  [36]="section_36_ansible_export_mode"
  [37]="section_37_dotfiles_settings_sync"
)
declare -A SECTION_GROUPS=(
  [0]="health"
  [1]="core"
  [2]="core"
  [3]="core"
  [4]="core"
  [5]="terminal"
  [6]="terminal"
  [7]="terminal"
  [8]="terminal"
  [9]="terminal"
  [10]="health"
  [11]="gui"
  [12]="gui"
  [13]="apps"
  [14]="apps"
  [15]="apps"
  [16]="health"
  [17]="health"
  [18]="storage"
  [19]="automation"
  [20]="health"
  [21]="health"
  [22]="automation"
  [23]="automation"
  [24]="infrastructure"
  [25]="storage"
  [26]="infrastructure"
  [27]="infrastructure"
  [28]="health"
  [29]="apps"
  [30]="gui"
  [31]="gui"
  [32]="health"
  [33]="health"
  [34]="health"
  [35]="health"
  [36]="automation"
  [37]="automation"
)
declare -A GROUP_LABELS=(
  [core]="Base System Setup"
  [terminal]="Terminal UI Enhancements"
  [gui]="GUI Enhancements"
  [apps]="Applications and Productivity"
  [health]="System Health / Security Check"
  [storage]="Storage / Mounting"
  [automation]="System External Automation"
  [infrastructure]="Full Infrastructure Toolkit"
)

# ---------- Navigation Cleanup Registry (v61) ----------
# Purpose:
#   Keep the original section IDs stable internally while presenting a cleaner,
#   category-organized numbering scheme to users. This avoids breaking profiles,
#   state tracking, favorites, and older testing notes while making the menu
#   easier for new users.
#
#   "New #" = v61 navigation number shown in menus.
#   "Legacy #" = original internal section ID. You can still run a legacy section
#   by typing l<legacy_id>, for example: l33.
declare -a NAV_SECTION_IDS=(0 1 2 3 4 5 6 7 8 9 31 11 12 30 15 14 13 29 10 16 18 25 24 26 27 19 22 23 36 37 17 28 32 20 21 34 35 33)
declare -A NAV_ID_BY_SECTION=()
declare -A SECTION_BY_NAV_ID=()

init_navigation_registry() {
  local nav=0 sid
  for sid in "${NAV_SECTION_IDS[@]}"; do
    NAV_ID_BY_SECTION[$sid]="$nav"
    SECTION_BY_NAV_ID[$nav]="$sid"
    nav=$((nav + 1))
  done
}

# Descriptions shown in the category browser and first-run wizard.
declare -A GROUP_DESCRIPTIONS=(
  [core]="Foundation tasks: pre-flight, package updates, core packages, Flatpak/Snap apps, and Docker repository setup."
  [terminal]="Terminal look-and-feel: fonts, monospace defaults, ZSH, Oh-My-Zsh, and clock/privacy preferences."
  [gui]="Desktop and GUI tuning: Nemo/Nautilus awareness, brightness/backlight helpers, and desktop environment reporting."
  [apps]="User applications and productivity workflows: WinBoat, JDownloader, VS Code, and media/download tooling."
  [health]="Security, diagnostics, validation, backups, state tracking, and final privacy/Ageless compatibility steps."
  [storage]="Storage, NAS, mounts, and fstab helpers for NFS/SMB/Synology workflows."
  [automation]="Development and automation tooling: CLI tools, Ansible, Terraform, export mode, and dotfiles sync."
  [infrastructure]="Homelab infrastructure utilities: Proxmox, Docker stacks, and network engineer tooling."
)

# ---------- Build Profile Registry (v55) ----------
# Profiles are curated build modes for common workstation use cases.
# They do not replace sections; they simply run selected sections in a useful order.
# Section 33 (Ageless Linux) is intentionally only included in privacy/full profiles
# and is placed last because it can rewrite /etc/os-release.
declare -a PROFILE_IDS=(basic power devops network media privacy full)
declare -A PROFILE_LABELS=(
  [basic]="Basic Workstation"
  [power]="LMDE / Ubuntu / Zorin Power User"
  [devops]="DevOps Engineer"
  [network]="Network Engineer"
  [media]="Media / Download Workstation"
  [privacy]="Privacy-Hardened Finish"
  [full]="Full Bryan Build"
)
declare -A PROFILE_DESCRIPTIONS=(
  [basic]="Core packages, apps, firewall, SSH, diagnostics, and validation."
  [power]="Full desktop experience with terminal, GUI, apps, brightness, and diagnostics."
  [devops]="Docker, VS Code, developer CLI tools, Ansible, Terraform, Proxmox, and diagnostics."
  [network]="Network, storage, Proxmox/Synology helpers, logging, and diagnostics."
  [media]="JDownloader, Docker stacks, media/download tools, logging, and diagnostics."
  [privacy]="Final privacy-oriented finish with diagnostics first and Ageless Linux last."
  [full]="All registered sections in the recommended order; Ageless Linux remains last."
)
declare -A PROFILE_SECTIONS=(
  [basic]="0 35 1 2 3 10 16 20 34 21"
  [power]="0 35 1 2 3 4 5 6 7 8 9 10 11 12 15 16 17 20 28 30 31 32 34 37 21"
  [devops]="0 35 1 2 4 15 16 19 22 23 24 26 27 28 36 37 32 34 21"
  [network]="0 35 1 2 10 16 18 24 25 27 28 32 20 34 21"
  [media]="0 35 1 2 3 4 13 14 26 29 28 32 34 21"
  [privacy]="0 35 10 16 28 32 34 21 33"
  [full]="0 35 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 22 23 24 25 26 27 28 29 30 31 32 34 36 37 21 33"
)

# ---------- Menu Category Helpers ----------
# These helpers make the "Show all sections" view easier for new users.
# Each section already belongs to a SECTION_GROUPS entry. We reuse that
# registry data to print a readable category label beside every section.
group_color() {
  local group="$1"
  case "$group" in
    core)           printf '%b' "$CYAN" ;;
    terminal)       printf '%b' "$GREEN" ;;
    gui)            printf '%b' "$MAGENTA" ;;
    apps)           printf '%b' "$YELLOW" ;;
    health)         printf '%b' "$RED" ;;
    storage)        printf '%b' "$WHITE" ;;
    automation)     printf '%b' "$BLUE" ;;
    infrastructure) printf '%b' "$BOLD$CYAN" ;;
    *)              printf '%b' "$NC" ;;
  esac
}

section_display_id() {
  local sid="$1"
  printf '%s' "${NAV_ID_BY_SECTION[$sid]:-$sid}"
}

resolve_section_selector() {
  # Accepts new v61 navigation numbers by default.
  # Accepts legacy/internal section IDs using l<ID> or old<ID>, e.g. l33 or old33.
  local input="$1"
  local resolved=""

  case "$input" in
    l[0-9]*|L[0-9]*)
      resolved="${input:1}"
      ;;
    old[0-9]*|OLD[0-9]*)
      resolved="${input:3}"
      ;;
    *)
      resolved="${SECTION_BY_NAV_ID[$input]:-}"
      if [[ -z "$resolved" && -n "${SECTION_FUNCS[$input]:-}" ]]; then
        # Fallback for old scripts/notes where users still type the original ID.
        resolved="$input"
      fi
      ;;
  esac

  [[ -n "$resolved" ]] && printf '%s' "$resolved"
}

print_section_with_category() {
  local sid="$1"
  local group="${SECTION_GROUPS[$sid]:-unknown}"
  local category="${GROUP_LABELS[$group]:-Misc}"
  local status="${SECTION_STATUS[$sid]:-pending}"
  local category_color nav_id
  category_color="$(group_color "$group")"
  nav_id="$(section_display_id "$sid")"

  case "$status" in
    complete)
      printf "${GREEN}%3s)${NC} %b[%-32s]${NC} %s ${CYAN}(legacy %s)${NC}\n" "$nav_id" "$category_color" "$category" "${SECTION_LABELS[$sid]}" "$sid"
      ;;
    failed)
      printf "${RED}%3s)${NC} %b[%-32s]${NC} %s ${CYAN}(legacy %s)${NC}\n" "$nav_id" "$category_color" "$category" "${SECTION_LABELS[$sid]}" "$sid"
      ;;
    running)
      printf "${YELLOW}%3s)${NC} %b[%-32s]${NC} %s ${CYAN}(legacy %s)${NC}\n" "$nav_id" "$category_color" "$category" "${SECTION_LABELS[$sid]}" "$sid"
      ;;
    *)
      printf "%3s) %b[%-32s]${NC} %s ${CYAN}(legacy %s)${NC}\n" "$nav_id" "$category_color" "$category" "${SECTION_LABELS[$sid]}" "$sid"
      ;;
  esac
}
