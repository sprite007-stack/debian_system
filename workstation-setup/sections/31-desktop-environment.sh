# shellcheck shell=bash
# ============================================================================
# sections/31-desktop-environment.sh - Section 31 - Desktop Environment Awareness / Tweaks
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 10   (legacy section ID 31)
# Entry point   : section_31_desktop_environment_awareness()   registered in SECTION_FUNCS[31]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Detects desktop environment, display server and file manager, writes a
# report, and offers a few conservative preferences (GNOME/Zorin: date in
# top bar, dark scheme; Cinnamon: date in panel, 24-hour clock). Only
# applies settings whose key exists and is writable.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 31 ----------
section_31_desktop_environment_awareness() {
  show_section_header "Section 31 - Desktop Environment Awareness / Tweaks"

  # This section is intentionally conservative. It discovers the desktop
  # environment and file manager, creates a report, and only applies settings
  # when the detected schema/key is present and writable.
  detect_os
  detect_desktop_environment

  local report_dir="${STARTING_HOME}/Projects/desktop-awareness"
  local report_file="${report_dir}/desktop_environment_report.txt"
  local scripts_dir="${report_dir}/scripts"
  local failed_required=()
  local failed_optional=()
  local skipped=()

  ensure_user_dirs "$report_dir" "$scripts_dir"

  info "Detected desktop environment : $DESKTOP_ENVIRONMENT"
  info "Detected display server      : $DISPLAY_SERVER"
  info "Detected file manager        : $FILE_MANAGER"

  local desktop_pkgs=(dconf-cli dbus-x11 xdg-user-dirs)
  local optional_pkgs=()
  local installed_now=()
  install_package_group "Desktop awareness support packages" desktop_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  write_user_template "$report_file" <<EOF_REPORT
Desktop Environment Awareness Report
Generated: $(date)

System
------
OS: ${OS_PRETTY_NAME}
Distro: ${DISTRO_NAME}
Family: ${DISTRO_FAMILY}
APT codename: ${APT_CODENAME}

Desktop
-------
Desktop environment: ${DESKTOP_ENVIRONMENT}
Display server: ${DISPLAY_SERVER}
File manager: ${FILE_MANAGER}
XDG_CURRENT_DESKTOP: $(run_as_user_shell 'printf %s "${XDG_CURRENT_DESKTOP:-}"' 2>/dev/null || true)
DESKTOP_SESSION: $(run_as_user_shell 'printf %s "${DESKTOP_SESSION:-}"' 2>/dev/null || true)
XDG_SESSION_TYPE: $(run_as_user_shell 'printf %s "${XDG_SESSION_TYPE:-}"' 2>/dev/null || true)

Guidance
--------
- Cinnamon/LMDE normally uses Nemo and Cinnamon-specific gsettings schemas.
- Ubuntu GNOME and Zorin normally use Nautilus and GNOME schemas.
- Existing Nemo sections are safe to skip on non-Nemo systems.
- Apply only settings where gsettings reports the key exists and is writable.
EOF_REPORT

  write_user_template "${scripts_dir}/desktop-info.sh" <<'EOF_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
echo "XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-}"
echo "DESKTOP_SESSION=${DESKTOP_SESSION:-}"
echo "XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-}"
echo
echo "Available file managers:"
for cmd in nemo nautilus thunar dolphin; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "  $cmd -> $(command -v "$cmd")"
  fi
done
echo
echo "Common GNOME interface settings:"
gsettings list-recursively org.gnome.desktop.interface 2>/dev/null | grep -E 'clock|font|color-scheme|gtk-theme|icon-theme' || true
EOF_SCRIPT
  run_as_user chmod +x "${scripts_dir}/desktop-info.sh" >>"$LOG_FILE" 2>&1 || true

  echo
  info "Optional safe desktop tweaks:"
  if [[ "$DESKTOP_ENVIRONMENT" == "gnome" || "$DESKTOP_ENVIRONMENT" == "zorin-gnome" ]]; then
    if confirm "Apply safe GNOME/Zorin preference: show date in top bar?" "Y"; then
      set_gsetting_if_supported org.gnome.desktop.interface clock-show-date true
    fi
    if confirm "Apply safe GNOME/Zorin preference: prefer dark color scheme if supported?" "N"; then
      set_gsetting_if_supported org.gnome.desktop.interface color-scheme "'prefer-dark'"
    fi
  elif [[ "$DESKTOP_ENVIRONMENT" == "cinnamon" ]]; then
    if confirm "Apply safe Cinnamon preference: show date in panel clock?" "Y"; then
      set_gsetting_if_supported org.cinnamon.desktop.interface clock-show-date true
    fi
    if confirm "Apply safe Cinnamon preference: use 24-hour clock?" "Y"; then
      set_gsetting_if_supported org.cinnamon.desktop.interface clock-use-24h true
    fi
  else
    skipped+=("desktop-specific-tweaks")
    warn "No automatic tweaks selected for detected desktop: $DESKTOP_ENVIRONMENT"
  fi

  echo
  info "Generated files:"
  echo "  $report_file"
  echo "  ${scripts_dir}/desktop-info.sh"
  echo
  section_result_summary "Section 31 - Desktop Environment Awareness / Tweaks" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  success "Desktop Environment Awareness section completed."
}
