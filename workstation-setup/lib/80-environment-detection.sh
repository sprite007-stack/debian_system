# shellcheck shell=bash
# ============================================================================
# lib/80-environment-detection.sh - OS, desktop and capability detection
# ============================================================================
#
# Works out what machine this is: detect_os reads /etc/os-release (LMDE,
# Ubuntu, Zorin, and the Ageless overlay via /etc/os-release.pre-ageless)
# and sets OS_*, IS_*, DISTRO_FAMILY, APT_CODENAME, DOCKER_DISTRO, JAVA_PKG
# and ARCH. It then calls detect_package_managers and
# detect_desktop_environment. Small probes (nemo_available, user_in_group,
# kvm_available) answer yes/no questions for sections.
#
# The "unknown" defaults for DESKTOP_ENVIRONMENT, DISPLAY_SERVER and
# FILE_MANAGER live in lib/00-config.sh (they used to be misplaced inside
# detect_package_managers).
#
# FUNCTIONS
#
#   command_exists - True if a command is on PATH.
#   detect_desktop_environment - Set DESKTOP_ENVIRONMENT, DISPLAY_SERVER and
#       FILE_MANAGER from the user's session (cinnamon, gnome, zorin-gnome,
#       xfce, kde...).
#   detect_package_managers - Set HAS_SNAP / HAS_FLATPAK and
#       PREFERRED_APP_INSTALLER (snap on Ubuntu with Snap, flatpak
#       otherwise).
#   detect_os - Read /etc/os-release and fill the
#       OS_*/IS_*/DISTRO_*/APT_CODENAME/DOCKER_DISTRO/JAVA_PKG variables;
#       handles LMDE, Ubuntu, Zorin and the Ageless overlay.
#   print_detected_environment - Print the detected OS/distro/arch/desktop
#       variables.
#   nemo_available - True if the Nemo file manager is installed.
#   user_in_group - True if a user belongs to a group.
#   kvm_available - True if /dev/kvm exists (hardware virtualization
#       usable).
#
# Used by: nearly every module (29 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# True if a command is on PATH.
command_exists() {
  command -v "$1" >/dev/null 2>&1
}

# ------------------------------------------------------------
# Function: detect_desktop_environment
# Purpose:
#   Detect the active desktop/session and preferred file manager.
# Why this matters:
#   LMDE commonly uses Cinnamon/Nemo, Ubuntu often uses GNOME/Nautilus,
#   and Zorin uses a GNOME-based desktop with Zorin-specific polish.
#   Desktop tweak sections should adapt instead of forcing Nemo-only logic.
# ------------------------------------------------------------
detect_desktop_environment() {
  local current_desktop session_type
  current_desktop="$(run_as_user_shell 'printf %s "${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-unknown}}"' 2>/dev/null || true)"
  session_type="$(run_as_user_shell 'printf %s "${XDG_SESSION_TYPE:-unknown}"' 2>/dev/null || true)"

  DISPLAY_SERVER="${session_type:-unknown}"

  case "${current_desktop,,}" in
    *cinnamon*) DESKTOP_ENVIRONMENT="cinnamon" ;;
    *zorin*)    DESKTOP_ENVIRONMENT="zorin-gnome" ;;
    *gnome*)    DESKTOP_ENVIRONMENT="gnome" ;;
    *xfce*)     DESKTOP_ENVIRONMENT="xfce" ;;
    *kde*|*plasma*) DESKTOP_ENVIRONMENT="kde" ;;
    *)          DESKTOP_ENVIRONMENT="${current_desktop:-unknown}" ;;
  esac

  if command_exists nemo; then
    FILE_MANAGER="nemo"
  elif command_exists nautilus; then
    FILE_MANAGER="nautilus"
  elif command_exists thunar; then
    FILE_MANAGER="thunar"
  elif command_exists dolphin; then
    FILE_MANAGER="dolphin"
  else
    FILE_MANAGER="unknown"
  fi
}

# ------------------------------------------------------------\n# Function: detect_package_managers
# Purpose:
#   Detect whether Snap and/or Flatpak are available.
# Why this matters:
#   LMDE/Debian generally works best with Flatpak for desktop apps, while
#   Ubuntu/Zorin systems may already have Snap available. Later sections can
#   use these flags to choose the most reliable install method.
# ------------------------------------------------------------
detect_package_managers() {
  if command_exists snap; then
    HAS_SNAP=true
  else
    HAS_SNAP=false
  fi

  if command_exists flatpak; then
    HAS_FLATPAK=true
  else
    HAS_FLATPAK=false
  fi

  if [[ "$DISTRO_FAMILY" == "ubuntu" && "$HAS_SNAP" == true ]]; then
    PREFERRED_APP_INSTALLER="snap"
  else
    PREFERRED_APP_INSTALLER="flatpak"
  fi
}

# ---------- OS Detection ----------
# ------------------------------------------------------------
# Function: detect_os
# Purpose:
#   Reads /etc/os-release and normalizes distro-specific details into
#   script variables. Sections should use DISTRO_FAMILY, APT_CODENAME,
#   DOCKER_DISTRO, and JAVA_PKG instead of hardcoding distro behavior.
# ------------------------------------------------------------
detect_os() {
  if [[ ! -f /etc/os-release ]]; then
    error "/etc/os-release not found."
    exit 1
  fi

  # shellcheck disable=SC1091
  . /etc/os-release

  OS_PRETTY_NAME="${PRETTY_NAME:-unknown}"
  OS_ID="${ID:-unknown}"
  OS_NAME="${NAME:-unknown}"
  OS_VERSION_ID="${VERSION_ID:-unknown}"
  OS_VERSION_CODENAME="${VERSION_CODENAME:-}"
  DEBIAN_CODENAME="${DEBIAN_CODENAME:-}"
  UBUNTU_CODENAME="${UBUNTU_CODENAME:-}"
  ARCH="$(dpkg --print-architecture 2>/dev/null || uname -m)"

  # Ageless Linux may rewrite /etc/os-release to ID=ageless. Preserve
  # compatibility by reloading original base-distro data when available.
  IS_AGELESS=false
  if [[ "$OS_ID" == "ageless" ]]; then
    IS_AGELESS=true
    local ageless_pretty="$OS_PRETTY_NAME"
    if [[ -f /etc/os-release.pre-ageless ]]; then
      # shellcheck disable=SC1091
      . /etc/os-release.pre-ageless
      OS_ID="${ID:-${AGELESS_BASE_ID:-unknown}}"
      OS_NAME="${NAME:-${AGELESS_BASE_DISTRO:-unknown}}"
      OS_VERSION_ID="${VERSION_ID:-${AGELESS_BASE_VERSION:-unknown}}"
      OS_VERSION_CODENAME="${VERSION_CODENAME:-}"
      DEBIAN_CODENAME="${DEBIAN_CODENAME:-}"
      UBUNTU_CODENAME="${UBUNTU_CODENAME:-}"
    else
      OS_ID="${AGELESS_BASE_ID:-unknown}"
      OS_NAME="${AGELESS_BASE_DISTRO:-unknown}"
      OS_VERSION_ID="${AGELESS_BASE_VERSION:-unknown}"
      OS_VERSION_CODENAME=""
      DEBIAN_CODENAME=""
      UBUNTU_CODENAME=""
    fi
    OS_PRETTY_NAME="${ageless_pretty} based on ${OS_NAME}${OS_VERSION_ID:+ $OS_VERSION_ID}"
  fi

  IS_LMDE=false
  IS_UBUNTU=false
  IS_ZORIN=false
  IS_SUPPORTED_OS=false
  DISTRO_FAMILY="unknown"
  DISTRO_NAME="$OS_ID"
  JAVA_PKG="default-jre"

  if [[ "$OS_ID" == "linuxmint" ]] && [[ "$OS_NAME" == "LMDE" ]]; then
    IS_LMDE=true
    DISTRO_NAME="lmde"
  fi

  if [[ "$OS_ID" == "ubuntu" ]]; then
    IS_UBUNTU=true
    DISTRO_NAME="ubuntu"
  fi

  if [[ "$OS_ID" == "zorin" ]] || grep -qi '^ID=.*zorin' /etc/os-release 2>/dev/null || grep -qi '^NAME=.*Zorin' /etc/os-release 2>/dev/null; then
    IS_ZORIN=true
    DISTRO_NAME="zorin"
  fi

  if $IS_LMDE; then
    IS_SUPPORTED_OS=true
    DISTRO_FAMILY="debian"
    DOCKER_DISTRO="debian"
    APT_CODENAME="${DEBIAN_CODENAME:-bookworm}"

    case "$APT_CODENAME" in
      bookworm) JAVA_PKG="openjdk-17-jre" ;;
      trixie)   JAVA_PKG="openjdk-21-jre" ;;
      *)        JAVA_PKG="default-jre" ;;
    esac
  elif $IS_UBUNTU || $IS_ZORIN; then
    IS_SUPPORTED_OS=true
    DISTRO_FAMILY="ubuntu"
    DOCKER_DISTRO="ubuntu"
    APT_CODENAME="${UBUNTU_CODENAME:-${OS_VERSION_CODENAME:-}}"
    if [[ -z "$APT_CODENAME" && $IS_ZORIN == true ]]; then
      case "$OS_VERSION_ID" in
        18*|18.*) APT_CODENAME="noble" ;;
        17*|17.*) APT_CODENAME="jammy" ;;
      esac
    fi
    JAVA_PKG="default-jre"
  else
    DISTRO_FAMILY="debian"
    DOCKER_DISTRO="debian"
    APT_CODENAME="${DEBIAN_CODENAME:-${OS_VERSION_CODENAME:-bookworm}}"
    JAVA_PKG="default-jre"
  fi

  if command_exists nala; then
    PKG_MGR="nala"
  else
    PKG_MGR="apt-get"
  fi

  detect_package_managers
  detect_desktop_environment
}


# Print the detected OS/distro/arch/desktop variables.
print_detected_environment() {
  info "Detected OS           : $OS_PRETTY_NAME"
  info "Detected architecture : $ARCH"
  info "Distro name           : $DISTRO_NAME"
  info "Distro family         : $DISTRO_FAMILY"
  info "LMDE                  : $IS_LMDE"
  info "Ubuntu                : $IS_UBUNTU"
  info "Zorin                 : $IS_ZORIN"
  info "Ageless overlay       : $IS_AGELESS"
  info "Supported OS          : $IS_SUPPORTED_OS"
  info "APT codename          : $APT_CODENAME"
  info "Docker distro         : $DOCKER_DISTRO"
  info "Java package          : $JAVA_PKG"
  info "Preferred package mgr : $PKG_MGR"
  info "Snap available        : $HAS_SNAP"
  info "Flatpak available     : $HAS_FLATPAK"
  info "Preferred app method  : $PREFERRED_APP_INSTALLER"
  info "Desktop environment  : $DESKTOP_ENVIRONMENT"
  info "Display server       : $DISPLAY_SERVER"
  info "File manager         : $FILE_MANAGER"
}

# ---------- Nemo Helpers ----------
# True if the Nemo file manager is installed.
nemo_available() {
  command_exists nemo || pkg_installed nemo
}

# ---------- WinBoat Helpers ----------
# True if a user belongs to a group.
user_in_group() {
  local user="$1"
  local group="$2"
  id -nG "$user" 2>/dev/null | tr ' ' '\n' | grep -Fxq "$group"
}

# True if /dev/kvm exists (hardware virtualization usable).
kvm_available() {
  [[ -e /dev/kvm ]]
}
