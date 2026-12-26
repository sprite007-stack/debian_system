# shellcheck shell=bash
# ============================================================================
# lib/00-config.sh - Global configuration, paths and variables
# ============================================================================
#
# Every global the script needs before any code runs: file locations
# (LOG_FILE, REPORT_FILE, FAILED_FILE and the required/optional failure
# lists, STATUS_FILE, FAVORITES_FILE, TRACE_FILE, DOWNLOAD_DIR), run flags
# (DRY_RUN, NON_INTERACTIVE), the apt non-interactive environment, who the
# REAL user is (STARTING_USER / STARTING_HOME - correct even when the script
# is started with sudo), the state and backup directories, terminal color
# codes, and the empty OS-detection variables that detect_os fills in later
# (lib/80).
#
# Executes at load time but only computes values; the one visible effect is
# a warning when STARTING_USER is root.
#
# Keep this module first in modules.list. The desktop variables
# (DESKTOP_ENVIRONMENT, DISPLAY_SERVER, FILE_MANAGER) get their "unknown"
# defaults here; detect_desktop_environment (lib/80) fills them in later.
# apt's non-interactive options are passed inline by pkg_install (lib/85).
#
# The last block ("Secure downloads") holds the settings and state variables of
# lib/87-secure-downloads.sh: size/time limits, the --allow-unverified-downloads
# switch, the approvals file, and the registry arrays. They live here, not in
# lib/87, because associative arrays must be declared at the top level of a
# sourced file and this is where load-time statements are allowed.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). This module also runs statements at load time (see above).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----

SCRIPT_NAME="$(basename "$0")"
LOG_FILE="${HOME}/workstation_setup.log"
REPORT_FILE="${HOME}/workstation_setup_report.txt"
FAILED_FILE="${HOME}/workstation_failed_items.txt"
STATUS_FILE="${HOME}/.workstation_setup_status"
FAVORITES_FILE="${HOME}/.workstation_setup_favorites"
REQUIRED_FAILED_FILE="${HOME}/workstation_failed_required_items.txt"
OPTIONAL_FAILED_FILE="${HOME}/workstation_failed_optional_items.txt"
TRACE_FILE="${HOME}/workstation_setup_trace.log"
DOWNLOAD_DIR="${HOME}/Downloads"
RUN_ID="$(date +%Y%m%d_%H%M%S)"

DRY_RUN=false
NON_INTERACTIVE=false
export DEBIAN_FRONTEND=noninteractive
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  STARTING_USER="$SUDO_USER"
elif logname >/dev/null 2>&1 && [[ "$(logname 2>/dev/null)" != "root" ]]; then
  STARTING_USER="$(logname 2>/dev/null)"
else
  STARTING_USER="$USER"
fi

STARTING_HOME="$(getent passwd "$STARTING_USER" | cut -d: -f6 2>/dev/null)"
STARTING_HOME="${STARTING_HOME:-$HOME}"
STATE_DIR="${STARTING_HOME}/.workstation_setup"
STATE_FILE="${STATE_DIR}/state.json"
HISTORY_FILE="${STATE_DIR}/history.jsonl"
STATE_EXPORT_DIR="${STARTING_HOME}/Projects/workstation-state"
BACKUP_ROOT="${STARTING_HOME}/workstation_backups"
PRECHANGE_BACKUP_DIR="${BACKUP_ROOT}/prechange"

if [[ "$STARTING_USER" == "root" ]]; then
  printf '[WARN] Desktop app and user-settings sections are running with STARTING_USER=root.\n'
  printf '[WARN] For desktop apps and per-user settings, launch this script with sudo from your normal user session.\n'
fi

# ---------- Colors ----------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# ---------- Globals ----------
OS_PRETTY_NAME=""
OS_ID=""
OS_NAME=""
OS_VERSION_ID=""
OS_VERSION_CODENAME=""
DEBIAN_CODENAME=""
APT_CODENAME=""
DOCKER_DISTRO=""
ARCH=""
PKG_MGR="apt-get"
IS_LMDE=false
IS_UBUNTU=false
IS_ZORIN=false
IS_AGELESS=false
IS_SUPPORTED_OS=false
DISTRO_FAMILY="unknown"
DISTRO_NAME="unknown"
JAVA_PKG="default-jre"
DESKTOP_ENVIRONMENT="unknown"
DISPLAY_SERVER="unknown"
FILE_MANAGER="unknown"

# ---------- Secure downloads (see lib/87-secure-downloads.sh and downloads.conf) ----------
# Set to true by --allow-unverified-downloads. Lets downloads that have no pin and
# no stored approval proceed WITHOUT verification (a loud warning is printed).
ALLOW_UNVERIFIED_DOWNLOADS=false
# Hard limits for a single download (bytes) and the overall time limit (seconds).
WS_MAX_KEY_BYTES=1048576        # 1 MiB   - signing keys
WS_MAX_JSON_BYTES=5242880       # 5 MiB   - GitHub API answers
WS_MAX_FILE_BYTES=1073741824    # 1 GiB   - .deb, zip, installers
WS_DOWNLOAD_TIMEOUT=900
# Where "approve once" decisions are remembered (tab-separated: date, id, value, url).
APPROVALS_FILE="${STATE_DIR}/approved-downloads.tsv"
# Private per-run temp dir (created on first download, removed on exit) and the
# root-owned staging dir used when root must consume a downloaded file.
WS_TMP_DIR=""
WS_ROOT_STAGE=""
# Results handed back by the ws_* functions (they must be called directly, never
# inside $(...), because they set these variables).
WS_FETCHED_FILE=""
WS_FETCHED_SHA256=""
WS_STAGED_FILE=""
WS_LAST_KEY_FPRS=""
WS_GH_TAG=""
WS_GH_NAME=""
WS_GH_URL=""
WS_GH_SHA256=""
WS_ENTRY_URL=""
WS_ENTRY_PIN=""
WS_ENTRY_FLAG=""
# SHA-256 of every file that passed verification, keyed by its path: root only
# ever consumes files that are listed here (see ws_stage_for_root).
declare -A WS_VERIFIED_SHA=()
# The parsed downloads.conf registry, filled lazily by ws_registry_load.
WS_REG_LOADED=false
declare -A WS_REG_KIND=()
declare -A WS_REG_URL=()
declare -A WS_REG_PIN=()
declare -A WS_REG_FLAG=()
