# shellcheck shell=bash
# ============================================================================
# lib/85-apt-packages.sh - APT / package management helpers
# ============================================================================
#
# All apt work goes through here.
# pkg_install/pkg_update/pkg_upgrade_full/pkg_fix_broken are dry-run aware (they print
# what they would do and return success) and prefer nala when
# installed, otherwise apt-get, always with DEBIAN_FRONTEND=noninteractive
# and conffile-safe options, and always wait for the apt/dpkg lock first.
# preseed_noninteractive_apt pre-answers debconf questions.
# install_package_group installs a required list + an optional list passed
# BY ARRAY NAME and updates the caller's result arrays (the pattern behind
# most "toolkit" sections).
#
# FUNCTIONS
#
#   distro_dns_package - Name of the DNS tools package for this distro
#       (bind9-dnsutils on Debian, dnsutils otherwise).
#   pkg_name_dns_tools - Like distro_dns_package but falls back to checking
#       apt-cache when the distro family is unknown.
#   pkg_installed - True if a dpkg package is installed.
#   wait_for_apt_lock - Wait (default 10 min) until no other process holds
#       the apt/dpkg locks.
#   pkg_update - apt-get update (or nala update) with output logged.
#   pkg_upgrade_full - Full upgrade via nala or apt-get with conffile-safe
#       options.
#   pkg_install - Install packages via nala or apt-get with
#       --force-confdef/--force-confold; waits for the apt lock first.
#   pkg_fix_broken - Repair broken dependencies (install -f / --fix-broken).
#   preseed_noninteractive_apt - Pre-answer debconf questions (keyboard
#       layout, etc.) so package installs never stop for input.
#   command_or_pkg_present - True if a command exists or a package of that
#       name is installed.
#   install_package_group - Install a required + optional package list
#       passed by array NAME (namerefs) and update the caller's
#       installed/skipped/failed arrays.
#   find_broken_docker_repo_entries - grep apt sources for Docker repo lines
#       that point at Ubuntu codenames Docker does not publish.
#   validate_repo_files - Section-style check that reports suspicious Docker
#       apt entries.
#
# Used by: nearly every module (33 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ------------------------------------------------------------
# Function: distro_dns_package
# Purpose:
#   Return the correct DNS tools package for the current distro family.
# Why:
#   Debian/LMDE trixie commonly uses bind9-dnsutils, while Ubuntu/Zorin
#   systems typically still provide dnsutils as the expected package name.
# ------------------------------------------------------------
distro_dns_package() {
  if [[ "$DISTRO_FAMILY" == "debian" ]]; then
    printf '%s\n' "bind9-dnsutils"
  else
    printf '%s\n' "dnsutils"
  fi
}

# Like distro_dns_package but falls back to checking apt-cache when the
# distro family is unknown.
pkg_name_dns_tools() {
  case "$DISTRO_FAMILY" in
    ubuntu) echo "dnsutils" ;;
    debian) echo "bind9-dnsutils" ;;
    *)
      if apt-cache show bind9-dnsutils >/dev/null 2>&1; then
        echo "bind9-dnsutils"
      else
        echo "dnsutils"
      fi
      ;;
  esac
}

# True if a dpkg package is installed.
pkg_installed() {
  dpkg -s "$1" >/dev/null 2>&1
}

# Wait (default 10 min) until no other process holds the apt/dpkg locks.
wait_for_apt_lock() {
  local timeout="${1:-600}"
  local waited=0
  local lock_pids=""

  info "Checking for active apt/dpkg locks..."

  while true; do
    lock_pids="$(sudo fuser /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock /var/lib/apt/lists/lock /var/cache/apt/archives/lock 2>/dev/null | xargs -r echo)"

    if [[ -z "$lock_pids" ]]; then
      success "No active apt/dpkg lock detected."
      return 0
    fi

    warn "apt/dpkg lock in use by PID(s): $lock_pids - waiting..."
    sleep 5
    waited=$((waited + 5))

    if (( waited >= timeout )); then
      error "Timed out waiting for apt/dpkg lock after ${timeout} seconds."
      return 1
    fi
  done
}


# ---------- Package Manager Wrappers ----------
# apt-get update (or nala update) with output logged.
pkg_update() {
  if $DRY_RUN; then
    info "[DRY-RUN] Would run package list refresh"
    return 0
  fi
  wait_for_apt_lock || return 1
  if command_exists nala; then
    sudo DEBIAN_FRONTEND=noninteractive nala update 2>&1 | tee -a "$LOG_FILE"
  else
    sudo DEBIAN_FRONTEND=noninteractive apt-get update 2>&1 | tee -a "$LOG_FILE"
  fi
}

# Full upgrade via nala or apt-get with conffile-safe options.
pkg_upgrade_full() {
  if $DRY_RUN; then
    info "[DRY-RUN] Would run full upgrade"
    return 0
  fi
  wait_for_apt_lock || return 1
  if command_exists nala; then
    sudo DEBIAN_FRONTEND=noninteractive nala upgrade -y 2>&1 | tee -a "$LOG_FILE"
  else
    sudo DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade 2>&1 | tee -a "$LOG_FILE"
  fi
}

# Install packages via nala or apt-get with --force-confdef/--force-confold;
# waits for the apt lock first.
pkg_install() {
  if $DRY_RUN; then
    info "[DRY-RUN] Would run install of: $*"
    return 0
  fi
  wait_for_apt_lock || return 1
  if command_exists nala; then
    sudo DEBIAN_FRONTEND=noninteractive nala install -y "$@" 2>&1 | tee -a "$LOG_FILE"
  else
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@" 2>&1 | tee -a "$LOG_FILE"
  fi
}

# Repair broken dependencies (install -f / --fix-broken).
pkg_fix_broken() {
  if $DRY_RUN; then
    info "[DRY-RUN] Would run dependency repair"
    return 0
  fi
  wait_for_apt_lock || return 1
  if command_exists nala; then
    sudo DEBIAN_FRONTEND=noninteractive nala install -f -y 2>&1 | tee -a "$LOG_FILE" || true
    wait_for_apt_lock || return 1
    sudo DEBIAN_FRONTEND=noninteractive nala --fix-broken install -y 2>&1 | tee -a "$LOG_FILE" || true
  else
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold 2>&1 | tee -a "$LOG_FILE" || true
  fi
}

# Pre-answer debconf questions (keyboard layout, etc.) so package installs
# never stop for input.
preseed_noninteractive_apt() {
  info "Preseeding debconf for noninteractive package operations..."

  local selections=(
    "debconf debconf/frontend select Noninteractive"
    "keyboard-configuration keyboard-configuration/modelcode string pc105"
    "keyboard-configuration keyboard-configuration/layoutcode string us"
    "keyboard-configuration keyboard-configuration/variantcode string"
    "keyboard-configuration keyboard-configuration/optionscode string"
    "keyboard-configuration keyboard-configuration/store_defaults_in_debconf_db boolean true"
    "console-setup console-setup/charmap47 select UTF-8"
    "console-setup console-setup/codeset47 select Guess optimal character set"
    "console-setup console-setup/fontface47 select Fixed"
    "console-setup console-setup/fontsize-text47 select 16"
    "console-setup console-setup/use_system_font boolean true"
    "tzdata tzdata/Areas select Etc"
    "tzdata tzdata/Zones/Etc select UTC"
  )

  local entry
  for entry in "${selections[@]}"; do
    if $DRY_RUN; then
      info "[DRY-RUN] Would preseed: $entry"
    else
      printf '%s\n' "$entry" | sudo debconf-set-selections >>"$LOG_FILE" 2>&1 || true
    fi
  done

  success "Debconf preseed step completed"
}

# ---------- Toolkit Helpers ----------
# True if a command exists or a package of that name is installed.
command_or_pkg_present() {
  command_exists "$1" || pkg_installed "$1"
}

# Install a required + optional package list passed by array NAME (namerefs)
# and update the caller's installed/skipped/failed arrays.
install_package_group() {
  local label="$1"
  local required_name="$2"
  local optional_name="$3"
  local installed_name="$4"
  local skipped_name="$5"
  local required_failed_name="$6"
  local optional_failed_name="$7"

  local -n required_ref="$required_name"
  local -n optional_ref="$optional_name"
  local -n installed_ref="$installed_name"
  local -n skipped_ref="$skipped_name"
  local -n required_failed_ref="$required_failed_name"
  local -n optional_failed_ref="$optional_failed_name"

  local pkg
  info "Installing package group: $label"
  for pkg in "${required_ref[@]}"; do
    if pkg_installed "$pkg"; then
      success "Already installed: $pkg"
      skipped_ref+=("$pkg")
    elif pkg_install "$pkg"; then
      success "Installed: $pkg"
      installed_ref+=("$pkg")
    else
      warn "Failed to install required package: $pkg"
      required_failed_ref+=("$pkg")
      record_failure "$pkg"
    fi
  done

  for pkg in "${optional_ref[@]}"; do
    if pkg_installed "$pkg"; then
      success "Already installed: $pkg"
      skipped_ref+=("$pkg")
    elif pkg_install "$pkg"; then
      success "Installed: $pkg"
      installed_ref+=("$pkg")
    else
      warn "Failed to install optional package: $pkg"
      optional_failed_ref+=("$pkg")
      record_optional_failure "$pkg"
    fi
  done
}

# ---------- Repo Validation ----------
# grep apt sources for Docker repo lines that point at Ubuntu codenames
# Docker does not publish.
find_broken_docker_repo_entries() {
  grep -RniE 'download\.docker\.com/linux/ubuntu.*(faye|vanessa|vera|virginia|wilma|xia)|download\.docker\.com/linux/ubuntu[[:space:]]+faye|download\.docker\.com/linux/debian[[:space:]]+(jammy|noble|focal|oracular)' \
    /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
}

# Section-style check that reports suspicious Docker apt entries.
validate_repo_files() {
  show_section_header "Repo Validation"

  local broken
  broken="$(find_broken_docker_repo_entries)"

  if [[ -n "$broken" ]]; then
    warn "Potentially incorrect Docker repo entries were found:"
    echo "$broken"
  else
    success "No obviously incorrect Docker repo entries detected."
  fi

  if sudo apt-get update >>"$LOG_FILE" 2>&1; then
    success "apt repository metadata refresh succeeded."
  else
    warn "apt update reported errors. Review $LOG_FILE for details."
  fi
}
