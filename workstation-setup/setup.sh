#!/usr/bin/env bash
# ==============================================================================
# setup.sh - entry point for the LMDE / Ubuntu / Zorin interactive workstation
#            setup script (v61, modular layout)
# ==============================================================================
#
# WHAT THIS IS
#   An interactive, menu-driven script that sets up a Linux workstation:
#   system updates, core and vendor apps, Flatpaks, Docker, fonts, Zsh, desktop
#   preferences, firewall, SSH, snapshots, mounts, dev/ops/network toolkits,
#   diagnostics, state tracking and more. 38 "sections" (0-37) can be run one
#   at a time, by category, by build profile, or all together.
#
# HOW TO RUN
#   ./setup.sh                      interactive menu
#   ./setup.sh --dry-run            show what config-changing steps WOULD do
#   ./setup.sh --non-interactive    use default answers and skip pauses (alias: --yes)
#   Start it as your normal user; it asks for sudo itself. If you start it from a
#   root shell, desktop apps and per-user settings are applied to root (it warns).
#
# HOW THE CODE IS ORGANISED  (details: README.md)
#   setup.sh        this file: shell options, then loads every module, then main
#   modules.list    the load order (single source of truth)
#   lib/            the framework: config, registry, logging, state, backups,
#                   command runner, prompts, OS detection, apt/package helpers...
#   sections/       one file per menu section (NN = legacy section ID)
#   ui/             menus, search, favorites, profiles, first-run wizard, main()
#   build.sh        glues all modules into ONE file (dist/workstation-setup.sh)
#                   for copying to another machine
#   tools/check.sh  syntax + registry consistency self-check
#
# IMPORTANT RULES FOR EDITING
#   * Modules are sourced HERE, at the top level of this script - never from inside
#     a function. If they were sourced inside a function, every "declare -A" in
#     lib/10-section-registry.sh would become function-local and the menus would
#     silently break.
#   * Modules mostly define functions. Only lib/00-config.sh, lib/10-section-
#     registry.sh and lib/20-logging.sh run statements at load time.
#
# ORIGINAL BANNER (kept for history; the script was a single file up to v61)
#   LMDE / Ubuntu / Zorin Interactive Workstation Setup Script
#   - Supports LMDE 6/7, Ubuntu, and Zorin OS 18+
#   - Live progress for package operations, automatic dpkg recovery
#   - APT IPv4 fallback, persistent colored menu status
#   - Docker repo setup, vendor apps + Flatpak apps
#   - Fonts, Nemo, Zsh, desktop prefs, WinBoat, VS Code + GitHub setup
#   - Validation report
# ==============================================================================

set -u
set -o pipefail
set -E

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "$SETUP_DIR/modules.list" ]]; then
  printf '[ERROR] modules.list not found next to setup.sh (%s)\n' "$SETUP_DIR" >&2
  exit 1
fi

# Load every module in the order given by modules.list (top level - see rules above).
while IFS= read -r _module; do
  [[ -z "$_module" || "$_module" == \#* ]] && continue
  if [[ ! -f "$SETUP_DIR/$_module" ]]; then
    printf '[ERROR] Module listed in modules.list is missing: %s\n' "$_module" >&2
    exit 1
  fi
  # shellcheck source=/dev/null
  source "$SETUP_DIR/$_module"
done < "$SETUP_DIR/modules.list"
unset _module

main "$@"
