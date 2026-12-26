# shellcheck shell=bash
# ============================================================================
# sections/00-preflight.sh - Section 0 - Pre-Flight Checks
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 0   (legacy section ID 0)
# Entry point   : section_0_preflight()   registered in SECTION_FUNCS[0]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Read-only sanity checks before anything changes. Prints the detected
# environment, tests network connectivity, warns if the home filesystem has
# less than 4 GB free, notes a missing Java runtime, and warns when the
# distro is not LMDE 6/7, Ubuntu or Zorin 18+. Safe to run at any time; it
# changes nothing.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 0 ----------
section_0_preflight() {
  show_section_header "Section 0 - Pre-Flight Checks"

  detect_os
  print_detected_environment

  local required_cmds=(sudo apt-get dpkg grep sed awk tee curl wget)
  local missing=()

  for cmd in "${required_cmds[@]}"; do
    if ! command_exists "$cmd"; then
      missing+=("$cmd")
    fi
  done

  if ((${#missing[@]} > 0)); then
    error "Missing required commands: ${missing[*]}"
    return 1
  fi
  success "Required base commands are present."

  if ping -c 1 -W 2 1.1.1.1 >>"$LOG_FILE" 2>&1 || curl -I --max-time 5 https://deb.debian.org >>"$LOG_FILE" 2>&1; then
    success "Basic network connectivity looks good."
  else
    warn "Network connectivity test failed. Online install sections may fail."
  fi

  local free_mb
  free_mb="$(df -Pm "$HOME" | awk 'NR==2 {print $4}')"
  if [[ "${free_mb:-0}" -lt 4096 ]]; then
    warn "Less than 4 GB free in home filesystem. Large app installs may fail."
  else
    success "Disk space check passed (${free_mb} MB free)."
  fi

  ensure_dir "$DOWNLOAD_DIR"
  success "Download directory ready: $DOWNLOAD_DIR"

  validate_repo_files

  if pkg_installed default-jre || pkg_installed openjdk-17-jre || pkg_installed openjdk-21-jre; then
    success "A Java runtime is already installed."
  else
    warn "No Java runtime currently detected."
  fi

  if $IS_SUPPORTED_OS; then
    success "OS support check passed."
  else
    warn "This script is optimized for LMDE 6/7, Ubuntu, and Zorin OS 18+. Some steps may need manual adjustment on other distros."
  fi
}
