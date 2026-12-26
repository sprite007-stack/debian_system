#!/usr/bin/env bash
# GENERATED FILE - do not edit. Built by build.sh from the modules listed in modules.list.
# Edit the module files and run ./build.sh again.
set -u
set -o pipefail
set -E

# Embedded copy of downloads.conf (see lib/87-secure-downloads.sh)
WS_REGISTRY_EMBEDDED=$(cat <<'__WS_REGISTRY_EOF__'
# ==============================================================================
# downloads.conf - registry of every file the setup script downloads
# ==============================================================================
#
# WHY THIS FILE EXISTS
#   Every download the script makes is listed here, with the value it must match.
#   lib/87-secure-downloads.sh reads this file; sections refer to entries by ID
#   (for example: ws_install_apt_key docker-key-debian ...). If you want to know
#   "what does this script fetch from the internet?", this is the one place to look.
#
# FORMAT  (one entry per line, whitespace-separated, '#' starts a comment)
#
#   <id>   <kind>   <https-url>   <pin>   [floating]
#
#   (kind "git" is for repositories: pin = TAG, or TAG@COMMIT (40 hex), or '-')
#
#   id        lowercase letters, digits and '-'.
#   kind      key  = an apt repository signing key (PGP). pin = fingerprint(s).
#             file = anything else (zip, .deb, installer script). pin = SHA-256.
#             git  = a git repository. pin = tag, optionally TAG@full-commit-hash.
#   url       must be https://
#   pin       key : one or more full PGP fingerprints (40 hex chars), comma-separated,
#                   no spaces. EVERY key found in the downloaded file must be in the
#                   list, so a second key cannot be slipped into the same file.
#             file: SHA-256 (64 hex chars).
#             '-' = no pin. The download is then NOT verified automatically: you are
#             shown its SHA-256 (or the key fingerprints) and must approve it once
#             (see "REVIEW AND APPROVE" below). Never approved => never used.
#   floating  optional marker: the URL serves content that changes over time
#             (a "latest" download, a master-branch script). Pinning such an entry
#             makes it fail whenever upstream publishes a new version, so they are
#             normally left at '-'.
#
# THE THREE LEVELS OF TRUST
#   PINNED      pin set, value matches   -> used silently. A mismatch is a hard
#                                           failure (nothing is installed).
#   REVIEW AND APPROVE
#               pin is '-'                -> the script shows the SHA-256 / key
#                                           fingerprints and asks. Your answer is
#                                           remembered in
#                                           ~/.workstation_setup/approved-downloads.tsv
#                                           and reused only while the value stays
#                                           identical. If upstream changes it you
#                                           are warned and asked again.
#                                           With --non-interactive an unapproved
#                                           entry is REFUSED (use
#                                           --allow-unverified-downloads to override).
#   GITHUB DIGEST  (WinBoat only, not listed here because the URL changes per
#                   release) the .deb is checked against the SHA-256 that GitHub's
#                   API publishes for that release asset. That proves the file was
#                   not corrupted or swapped after upload; it does not prove the
#                   upstream project itself is trustworthy.
#
# KEEPING PINS CURRENT  (do this when a section starts failing with "mismatch")
#   1. On a machine with normal internet access run:   tools/update-pins.sh
#      It prints what each URL serves TODAY and writes downloads.conf.proposed.
#   2. COMPARE the printed values with the vendor's own published value (links in
#      the comments below). The tool can only tell you what the server serves; it
#      cannot tell you whether that is authentic.
#   3. If you agree, replace downloads.conf with the proposed file.
#
# PROVENANCE OF THE PINS BELOW  (checked 2026-12-10 against the vendors' pages)
#
# ------------------------------------------------------------------------------
# APT signing keys
# ------------------------------------------------------------------------------
# Docker. The fingerprint below is the one Docker published in its install docs
#   for years. Docker has since REMOVED the fingerprint from the docs (docs PR
#   #11990), so there is no current vendor page to compare against. If the Docker
#   section ever fails with a fingerprint mismatch, run tools/update-pins.sh and
#   judge the new value yourself before accepting it.
docker-key-debian      key   https://download.docker.com/linux/debian/gpg                                 9DC858229FC7DD38854AE2D88D81803C0EBFCD88
docker-key-ubuntu      key   https://download.docker.com/linux/ubuntu/gpg                                 9DC858229FC7DD38854AE2D88D81803C0EBFCD88

# Microsoft (VS Code). Microsoft lists TWO current keys on
#   https://learn.microsoft.com/linux/packages :
#   BC52...29CF  microsoft.asc       repositories created before May 2025
#   AA86...182B  microsoft-2025.asc  repositories created after April 2025
#   Both are accepted so the file may contain either.
microsoft-key          key   https://packages.microsoft.com/keys/microsoft.asc                           BC528686B50D79E339D3721CEB3E94ADBE1229CF,AA86F75E427A19DD33346403EE4D7792F748182B

# HashiCorp (Terraform). HashiCorp ROTATED its key: the current one is below
#   (https://www.hashicorp.com/official-packaging-guide). The previous key
#   798AEC654E5C15428C8E42EEAA16FCBCA621E701 was valid until 2026-09-10 and is
#   deliberately NOT accepted any more.
hashicorp-key          key   https://apt.releases.hashicorp.com/gpg                                      D55C0D1AC78A8D8126CB631CFC9CA96ACA026560

# 1Password. Fingerprint published by 1Password at
#   https://support.1password.com/install-linux/
1password-key          key   https://downloads.1password.com/linux/keys/1password.asc                   3FEF9748469ADBE15DA7CA80AC2D62742012EA22

# Brave. Brave does not publish a fingerprint for its apt keyring
#   (brave.com/signing-keys/ lists none), so this entry is REVIEW AND APPROVE:
#   you are shown the fingerprint once and the script remembers your decision.
brave-key              key   https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg   -

# ------------------------------------------------------------------------------
# Files
# ------------------------------------------------------------------------------
# Meslo Nerd Font. 'latest' changes with every Nerd Fonts release => floating.
meslo-font             file  https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.zip    -   floating

# nemo-mediainfo-tab. A fixed release (v1.0.4), so it CAN be pinned; the pin is
#   empty until you run tools/update-pins.sh once and accept the value.
nemo-mediainfo-tab     file  https://github.com/linux-man/nemo-mediainfo-tab/releases/download/v1.0.4/nemo-mediainfo-tab_1.0.4_all.deb   -

# Oh-My-Zsh installer, taken from the master branch => floating. The installer
#   itself still clones the Oh-My-Zsh repository from GitHub when it runs.
ohmyzsh-installer      file  https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh     -   floating

# JDownloader. The vendor publishes no checksum or signature for either file.
jdownloader-installer  file  https://installer.jdownloader.org/JDownloader2Setup_unix_nojre.sh             -   floating
# A .flatpakref is a small text file that can ADD A FLATPAK REMOTE AND ITS KEY, so
#   its full content is printed when you are asked to approve it.
jdownloader-flatpakref file  https://dl.flathub.org/repo/appstream/org.jdownloader.JDownloader.flatpakref  -   floating

# ------------------------------------------------------------------------------
# Git repositories cloned for Oh-My-Zsh (section 8). Pinned to a release TAG; a tag
#   can be moved by its owner, so run tools/update-pins.sh once on your machine: it
#   prints the commit each tag points to and (--write) proposes  TAG@COMMIT  entries
#   that pin the exact content. The tags below were checked to exist; the commit
#   hashes were NOT available from the sandbox this was written in.
# ------------------------------------------------------------------------------
p10k-repo                    git  https://github.com/romkatv/powerlevel10k.git                         v1.20.0
zsh-autosuggestions-repo     git  https://github.com/zsh-users/zsh-autosuggestions.git                 v0.7.1
zsh-syntax-highlighting-repo git  https://github.com/zsh-users/zsh-syntax-highlighting.git             0.8.0
fast-syntax-highlighting-repo git https://github.com/zdharma-continuum/fast-syntax-highlighting.git     v1.55
__WS_REGISTRY_EOF__
)
# Embedded copy of assets/ageless-linux-tool.sh
WS_ASSET_ageless_linux_tool_sh=$(cat <<'__WS_ASSET_EOF__'
#!/usr/bin/env bash
set -euo pipefail
AGELESS_VERSION="0.2-workstation"
AGELESS_CODENAME="Timeless"
CONF_PATH="/etc/agelesslinux.conf"
ACCEPT=0; DRY_RUN=0; PERSISTENT=0; REVERT=0
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
msg(){ printf '%b\n' "$*"; }; warn(){ msg "${YELLOW}[WARN]${NC} $*"; }; ok(){ msg "${GREEN}[OK]${NC} $*"; }; err(){ msg "${RED}[ERROR]${NC} $*"; }
usage(){ cat <<EOF
Usage: sudo ageless-linux-tool [--dry-run] [--accept] [--persistent] [--revert] [--version]
EOF
}
parse_args(){ for arg in "$@"; do case "$arg" in --dry-run) DRY_RUN=1;; --accept) ACCEPT=1;; --persistent) PERSISTENT=1;; --revert) REVERT=1;; --version) echo "ageless-linux-tool $AGELESS_VERSION"; exit 0;; -h|--help) usage; exit 0;; *) err "Unknown argument: $arg"; usage; exit 1;; esac; done; }
require_root(){ if [[ ${EUID:-$(id -u)} -ne 0 ]]; then err "Run with sudo/root."; exit 1; fi; }
load_base_os(){ BASE_FILE="/etc/os-release"; [[ -f /etc/os-release.pre-ageless ]] && BASE_FILE="/etc/os-release.pre-ageless"; . "$BASE_FILE"; BASE_PRETTY="${PRETTY_NAME:-Unknown Linux}"; BASE_NAME="${NAME:-Unknown Linux}"; BASE_VERSION_ID="${VERSION_ID:-}"; BASE_VERSION_CODENAME="${VERSION_CODENAME:-}"; BASE_ID="${ID:-linux}"; BASE_ID_LIKE="${ID_LIKE:-}"; BASE_DEBIAN_CODENAME="${DEBIAN_CODENAME:-}"; BASE_UBUNTU_CODENAME="${UBUNTU_CODENAME:-}"; AGELESS_ID_LIKE="${BASE_ID}${BASE_ID_LIKE:+ $BASE_ID_LIKE}"; }
detect_userdb(){
  # Keep this helper safe under set -e. Some systems do not have
  # systemd-userdbd.service, and a plain failing systemctl command would
  # otherwise make --dry-run exit silently before printing the analysis.
  HAS_SYSTEMD=0
  USERDBD_INSTALLED=0
  DM_NAME="unknown"

  if command -v systemctl >/dev/null 2>&1; then
    HAS_SYSTEMD=1
  fi

  if [[ $HAS_SYSTEMD -eq 1 ]]; then
    for dm in sddm gdm gdm3 lightdm lxdm nodm; do
      if systemctl is-active --quiet "${dm}.service" 2>/dev/null; then
        DM_NAME="$dm"
        break
      fi
    done

    if systemctl list-unit-files systemd-userdbd.service >/dev/null 2>&1; then
      USERDBD_INSTALLED=1
    else
      USERDBD_INSTALLED=0
    fi
  fi
}
human_users(){ awk -F: '$3 >= 1000 && $3 < 65534 {print $1":"$3":"$4":"$5":"$6":"$7}' /etc/passwd; }
print_analysis(){ load_base_os; detect_userdb; msg "${BOLD}Ageless Linux compatibility analysis${NC}"; msg "Base OS: ${CYAN}${BASE_PRETTY}${NC}"; msg "Base ID: ${BASE_ID}"; msg "systemd-userdbd: $([[ $USERDBD_INSTALLED -eq 1 ]] && echo present || echo not-present)"; msg "Display manager: ${DM_NAME}"; msg "Human users:"; human_users | awk -F: '{print "  - "$1" uid="$2" home="$5" shell="$6}' || true; if [[ -f "$CONF_PATH" ]]; then warn "Existing $CONF_PATH detected."; fi; return 0; }
confirm_apply(){ [[ $ACCEPT -eq 1 ]] && return 0; [[ -t 0 ]] || { err "No TTY. Pass --accept after reviewing --dry-run."; exit 1; }; msg ""; warn "This rewrites /etc/os-release while preserving base OS metadata."; ask "Continue? [y/N]: " ""; ans="$ASK_REPLY"; [[ "$ans" =~ ^[Yy]$ ]] || { msg "Cancelled."; exit 0; }; }
write_os_release(){ [[ -f /etc/os-release.pre-ageless ]] || cp /etc/os-release /etc/os-release.pre-ageless; cat > /etc/os-release <<EOF
PRETTY_NAME="Ageless Linux ${AGELESS_VERSION} (${BASE_PRETTY})"
NAME="Ageless Linux"
VERSION_ID="${AGELESS_VERSION}"
VERSION="${AGELESS_VERSION} (${AGELESS_CODENAME})"
VERSION_CODENAME="${AGELESS_CODENAME,,}"
ID=ageless
ID_LIKE="${AGELESS_ID_LIKE}"
HOME_URL="https://agelesslinux.org"
SUPPORT_URL="https://agelesslinux.org"
BUG_REPORT_URL="https://agelesslinux.org"
AGELESS_BASE_DISTRO="${BASE_NAME}"
AGELESS_BASE_PRETTY="${BASE_PRETTY}"
AGELESS_BASE_VERSION="${BASE_VERSION_ID}"
AGELESS_BASE_CODENAME="${BASE_VERSION_CODENAME}"
AGELESS_BASE_ID="${BASE_ID}"
AGELESS_DEBIAN_CODENAME="${BASE_DEBIAN_CODENAME}"
AGELESS_UBUNTU_CODENAME="${BASE_UBUNTU_CODENAME}"
AGELESS_AGE_VERIFICATION_STATUS="not collected"
EOF
if [[ -f /etc/lsb-release ]]; then [[ -f /etc/lsb-release.pre-ageless ]] || cp /etc/lsb-release /etc/lsb-release.pre-ageless; cat > /etc/lsb-release <<EOF
DISTRIB_ID=Ageless
DISTRIB_RELEASE="${AGELESS_VERSION}"
DISTRIB_CODENAME="${AGELESS_CODENAME,,}"
DISTRIB_DESCRIPTION="Ageless Linux ${AGELESS_VERSION} (${AGELESS_CODENAME})"
EOF
fi; ok "Wrote Ageless identity and preserved base metadata."; }
write_ageless_docs(){ mkdir -p /etc/ageless; cat > /etc/ageless/README.txt <<'EOF'
Ageless Linux compatibility metadata

This system is configured not to collect user age information through this helper.
This file is technical documentation only and is not legal advice.

Revert with:
  sudo ageless-linux-tool --revert
EOF
cat > /etc/ageless/age-verification-api.sh <<'EOF'
#!/usr/bin/env bash
echo "ERROR: Age data not available. This system does not collect user age information."
exit 1
EOF
chmod +x /etc/ageless/age-verification-api.sh; ok "Installed /etc/ageless documentation and non-collecting API stub."; }
neutralize_userdb(){ if [[ $USERDBD_INSTALLED -ne 1 ]]; then warn "systemd-userdbd is not present. Skipping /etc/userdb neutralization."; return 0; fi; mkdir -p /etc/userdb; local created="" backed="" count=0; while IFS=: read -r username uid gid gecos homedir shell; do [[ -n "$username" ]] || continue; local f="/etc/userdb/${username}.user"; local realname="${gecos%%,*}"; if [[ -f "$f" ]]; then [[ -f "${f}.pre-ageless" ]] || cp "$f" "${f}.pre-ageless"; backed+="${backed:+ }${username}"; else created+="${created:+ }${username}"; fi; if command -v python3 >/dev/null 2>&1; then python3 - "$f" "$username" "$uid" "$gid" "$realname" "$homedir" "$shell" <<'PYEOF'
import json, sys
fp, username, uid, gid, realname, home, shell = sys.argv[1:]
try:
    with open(fp) as fh: rec = json.load(fh)
except Exception:
    rec = {}
rec.update({"userName": username, "uid": int(uid), "gid": int(gid), "realName": realname, "homeDirectory": home, "shell": shell, "disposition": "regular", "birthDate": None})
with open(fp, "w") as fh:
    json.dump(rec, fh, indent=2); fh.write("\n")
PYEOF
else printf '{\n  "userName": "%s",\n  "uid": %s,\n  "gid": %s,\n  "realName": "%s",\n  "homeDirectory": "%s",\n  "shell": "%s",\n  "disposition": "regular",\n  "birthDate": null\n}\n' "$username" "$uid" "$gid" "$realname" "$homedir" "$shell" > "$f"; fi; chmod 0644 "$f"; count=$((count+1)); done < <(human_users); AGELESS_USERDB_CREATED="$created"; AGELESS_USERDB_BACKED_UP="$backed"; ok "Neutralized userdb birthDate for ${count} user(s)."; warn "Reboot or fully log out/in before locking the screen."; }
install_timer(){ [[ $PERSISTENT -eq 1 ]] || return 0; [[ $HAS_SYSTEMD -eq 1 ]] || { warn "systemd not present; skipping persistent timer."; return 0; }; mkdir -p /etc/ageless; cat > /etc/ageless/agelessd <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
while IFS=: read -r username _x uid gid gecos homedir shell; do
  if [[ $uid -ge 1000 && $uid -lt 65534 ]]; then
    f="/etc/userdb/${username}.user"; mkdir -p /etc/userdb
    if command -v python3 >/dev/null 2>&1; then python3 - "$f" "$username" "$uid" "$gid" "${gecos%%,*}" "$homedir" "$shell" <<'PYEOF'
import json, sys
fp, username, uid, gid, realname, home, shell = sys.argv[1:]
try:
    with open(fp) as fh: rec = json.load(fh)
except Exception: rec = {}
rec.update({"userName": username, "uid": int(uid), "gid": int(gid), "realName": realname, "homeDirectory": home, "shell": shell, "disposition": "regular", "birthDate": None})
with open(fp, "w") as fh: json.dump(rec, fh, indent=2); fh.write("\n")
PYEOF
    fi
  fi
done < /etc/passwd
EOF
chmod +x /etc/ageless/agelessd; cat > /etc/systemd/system/agelessd.service <<'EOF'
[Unit]
Description=Ageless Linux userdb birthDate neutralization
[Service]
Type=oneshot
ExecStart=/etc/ageless/agelessd
EOF
cat > /etc/systemd/system/agelessd.timer <<'EOF'
[Unit]
Description=Run Ageless Linux userdb neutralization daily
[Timer]
OnBootSec=5min
OnUnitActiveSec=24h
Persistent=true
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload; systemctl enable --now agelessd.timer; ok "Installed agelessd.timer."; }
write_conf(){ cat > "$CONF_PATH" <<EOF
AGELESS_VERSION="${AGELESS_VERSION}"
AGELESS_DATE="$(date -Iseconds 2>/dev/null || date)"
AGELESS_PERSISTENT=${PERSISTENT}
AGELESS_BASE_NAME="${BASE_NAME}"
AGELESS_BASE_VERSION="${BASE_VERSION_ID}"
AGELESS_BASE_ID="${BASE_ID}"
AGELESS_USERDB_CREATED="${AGELESS_USERDB_CREATED:-}"
AGELESS_USERDB_BACKED_UP="${AGELESS_USERDB_BACKED_UP:-}"
EOF
ok "Wrote $CONF_PATH"; }
apply_all(){ load_base_os; detect_userdb; print_analysis; if [[ $DRY_RUN -eq 1 ]]; then msg ""; msg "Planned actions:"; msg "  - Back up and rewrite /etc/os-release while preserving base OS metadata"; msg "  - Create /etc/ageless docs and non-collecting API stub"; [[ $USERDBD_INSTALLED -eq 1 ]] && msg "  - Create/update /etc/userdb/*.user with birthDate=null" || msg "  - Skip userdb because systemd-userdbd is not present"; [[ $PERSISTENT -eq 1 ]] && msg "  - Install agelessd.timer"; msg "  - Write $CONF_PATH"; exit 0; fi; confirm_apply; write_os_release; write_ageless_docs; neutralize_userdb; install_timer; write_conf; ok "Ageless compatibility setup complete."; }
revert_all(){ require_root; [[ -f "$CONF_PATH" ]] && . "$CONF_PATH"; if command -v systemctl >/dev/null 2>&1; then systemctl disable --now agelessd.timer 2>/dev/null || true; rm -f /etc/systemd/system/agelessd.timer /etc/systemd/system/agelessd.service; systemctl daemon-reload 2>/dev/null || true; fi; [[ -f /etc/os-release.pre-ageless ]] && { cp /etc/os-release.pre-ageless /etc/os-release; rm -f /etc/os-release.pre-ageless; ok "Restored /etc/os-release"; }; [[ -f /etc/lsb-release.pre-ageless ]] && { cp /etc/lsb-release.pre-ageless /etc/lsb-release; rm -f /etc/lsb-release.pre-ageless; ok "Restored /etc/lsb-release"; }; for username in ${AGELESS_USERDB_CREATED:-}; do rm -f "/etc/userdb/${username}.user"; done; for username in ${AGELESS_USERDB_BACKED_UP:-}; do [[ -f "/etc/userdb/${username}.user.pre-ageless" ]] && mv "/etc/userdb/${username}.user.pre-ageless" "/etc/userdb/${username}.user"; done; rm -rf /etc/ageless; rm -f "$CONF_PATH"; ok "Ageless compatibility setup reverted. Reboot or fully log out/in."; }
main(){ parse_args "$@"; [[ $REVERT -eq 1 ]] && { revert_all; exit 0; }; require_root; apply_all; }
main "$@"
__WS_ASSET_EOF__
)


#### >>>>>>>> module: lib/00-config.sh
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

#### >>>>>>>> module: lib/10-section-registry.sh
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

#### >>>>>>>> module: lib/20-logging.sh
# shellcheck shell=bash
# ============================================================================
# lib/20-logging.sh - Logging and failure bookkeeping
# ============================================================================
#
# Logging to the console and to LOG_FILE, plus the lists of failed items.
#
# At load time this module creates the log/trace files and EMPTIES the three
# failure lists (FAILED_FILE, REQUIRED_FAILED_FILE, OPTIONAL_FAILED_FILE),
# so failure lists always describe the current run only.
#
# Pattern used everywhere: info/success/warn/error for messages;
# record_failure <item> (required) or record_optional_failure <item> when
# something did not install.
#
# FUNCTIONS
#
#   log - Append a timestamped "[LEVEL] message" line to LOG_FILE (no
#       console output).
#   info - Log + print a blue [INFO] line.
#   success - Log + print a green [OK] line.
#   warn - Log + print a yellow [WARN] line.
#   error - Log + print a red [ERROR] line.
#   record_failure - Add an item to the failed-items files; severity is
#       "required" (default) or "optional".
#   record_optional_failure - Shortcut for record_failure <item> optional.
#
# Used by: nearly every module (58 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). This module also runs statements at load time (see above).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


mkdir -p "$(dirname "$LOG_FILE")"
touch "$LOG_FILE"
touch "$TRACE_FILE"
: > "$FAILED_FILE"
: > "$REQUIRED_FAILED_FILE"
: > "$OPTIONAL_FAILED_FILE"

# ---------- Logging ----------
# Append a timestamped "[LEVEL] message" line to LOG_FILE (no console
# output).
log() {
  local level="$1"
  shift
  local msg="$*"
  printf '%s [%s] %s\n' "$(date '+%F %T')" "$level" "$msg" | tee -a "$LOG_FILE" >/dev/null
}

# Log + print a blue [INFO] line.
info()    { log "INFO" "$*";  printf "${BLUE}[INFO]${NC} %s\n" "$*"; }
# Log + print a green [OK] line.
success() { log "OK" "$*";    printf "${GREEN}[OK]${NC} %s\n" "$*"; }
# Log + print a yellow [WARN] line.
warn()    { log "WARN" "$*";  printf "${YELLOW}[WARN]${NC} %s\n" "$*"; }
# Log + print a red [ERROR] line.
error()   { log "ERROR" "$*"; printf "${RED}[ERROR]${NC} %s\n" "$*"; }

# Add an item to the failed-items files; severity is "required" (default) or
# "optional".
record_failure() {
  local item="$1"
  local severity="${2:-required}"
  echo "$item" >> "$FAILED_FILE"

  if [[ "$severity" == "optional" ]]; then
    echo "$item" >> "$OPTIONAL_FAILED_FILE"
  else
    echo "$item" >> "$REQUIRED_FAILED_FILE"
  fi
}

# Shortcut for record_failure <item> optional.
record_optional_failure() {
  local item="$1"
  record_failure "$item" "optional"
}

#### >>>>>>>> module: lib/30-state-tracking.sh
# shellcheck shell=bash
# ============================================================================
# lib/30-state-tracking.sh - State tracking and install history
# ============================================================================
#
# A durable audit trail outside terminal output:
#
#   ~/.workstation_setup/state.json    latest snapshot of every section's status
#
#   ~/.workstation_setup/history.jsonl append-only event log (script_start, section_start, section_end, script_exit)
#
# state_export_bundle packs the state dir into ~/Projects/workstation-state/
# so it can be committed or copied. Surfaced to the user through Section 34
# and menu option 8.
#
# FUNCTIONS
#
#   state_json_escape - Escape a string for JSON (uses python3 if present,
#       sed otherwise).
#   state_init - Create the state dirs/history file and record the
#       "script_start" event + first snapshot.
#   state_record_event - Append one JSON line (timestamp, run id, event,
#       section, result, duration) to history.jsonl.
#   state_write_snapshot - Rewrite state.json with every section's current
#       status and counts (written via a .tmp file).
#   state_export_bundle - Tar+gzip the whole state dir into STATE_EXPORT_DIR
#       for copying to another machine.
#
# Used by: lib/50-prechange-backup.sh, lib/60-section-runner.sh,
# lib/65-cli-and-traps.sh, sections/14-jdownloader.sh,
# sections/34-state-history.sh, ui/30-profiles.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- State Tracking / Install History (v56) ----------
# Purpose:
#   Keep a durable install history outside the live terminal output.
#   This gives you an audit trail showing which sections ran, when they ran,
#   whether they completed, and where the current status snapshot is stored.
# Files:
#   ~/.workstation_setup/state.json   - latest snapshot of section statuses
#   ~/.workstation_setup/history.jsonl - append-only event history
state_json_escape() {
  local value="${1:-}"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json,sys; print(json.dumps(sys.argv[1])[1:-1])' "$value"
  else
    printf '%s' "$value" | sed 's/\\/\\\\/g; s/"/\\"/g'
  fi
}

# Create the state dirs/history file and record the "script_start" event +
# first snapshot.
state_init() {
  mkdir -p "$STATE_DIR" "$STATE_EXPORT_DIR" 2>/dev/null || true
  touch "$HISTORY_FILE" 2>/dev/null || true
  fix_user_file_ownership "$STATE_DIR" 2>/dev/null || true
  fix_user_file_ownership "$HISTORY_FILE" 2>/dev/null || true
  state_record_event "script_start" "" "" "" "" "0"
  state_write_snapshot
}

# Append one JSON line (timestamp, run id, event, section, result, duration)
# to history.jsonl.
state_record_event() {
  local event="$1"
  local section_id="${2:-}"
  local label="${3:-}"
  local category="${4:-}"
  local result="${5:-}"
  local duration="${6:-0}"
  local ts esc_event esc_label esc_category esc_result esc_script esc_run
  ts="$(date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S%z')"
  esc_event="$(state_json_escape "$event")"
  esc_label="$(state_json_escape "$label")"
  esc_category="$(state_json_escape "$category")"
  esc_result="$(state_json_escape "$result")"
  esc_script="$(state_json_escape "$SCRIPT_NAME")"
  esc_run="$(state_json_escape "$RUN_ID")"
  mkdir -p "$STATE_DIR" 2>/dev/null || true
  printf '{"timestamp":"%s","run_id":"%s","script":"%s","event":"%s","section_id":"%s","label":"%s","category":"%s","result":"%s","duration_seconds":%s}\n' \
    "$ts" "$esc_run" "$esc_script" "$esc_event" "$section_id" "$esc_label" "$esc_category" "$esc_result" "${duration:-0}" >> "$HISTORY_FILE" 2>/dev/null || true
  fix_user_file_ownership "$HISTORY_FILE" 2>/dev/null || true
}

# Rewrite state.json with every section's current status and counts (written
# via a .tmp file).
state_write_snapshot() {
  mkdir -p "$STATE_DIR" 2>/dev/null || true
  local tmp="${STATE_FILE}.tmp"
  local now status_complete=0 status_failed=0 status_running=0 status_pending=0 sid status group category first=true
  now="$(date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S%z')"

  for sid in "${SECTION_IDS[@]}"; do
    status="${SECTION_STATUS[$sid]:-pending}"
    case "$status" in
      complete) status_complete=$((status_complete + 1)) ;;
      failed)   status_failed=$((status_failed + 1)) ;;
      running)  status_running=$((status_running + 1)) ;;
      *)        status_pending=$((status_pending + 1)) ;;
    esac
  done

  {
    printf '{\n'
    printf '  "script": "%s",\n' "$(state_json_escape "$SCRIPT_NAME")"
    printf '  "run_id": "%s",\n' "$(state_json_escape "$RUN_ID")"
    printf '  "generated_at": "%s",\n' "$now"
    printf '  "user": "%s",\n' "$(state_json_escape "$STARTING_USER")"
    printf '  "home": "%s",\n' "$(state_json_escape "$STARTING_HOME")"
    printf '  "os": "%s",\n' "$(state_json_escape "$OS_PRETTY_NAME")"
    printf '  "distro_family": "%s",\n' "$(state_json_escape "$DISTRO_FAMILY")"
    printf '  "summary": {"complete": %d, "failed": %d, "running": %d, "pending": %d},\n' "$status_complete" "$status_failed" "$status_running" "$status_pending"
    printf '  "files": {"log": "%s", "report": "%s", "history": "%s"},\n' "$(state_json_escape "$LOG_FILE")" "$(state_json_escape "$REPORT_FILE")" "$(state_json_escape "$HISTORY_FILE")"
    printf '  "sections": {\n'
    first=true
    for sid in "${SECTION_IDS[@]}"; do
      status="${SECTION_STATUS[$sid]:-pending}"
      group="${SECTION_GROUPS[$sid]:-unknown}"
      category="${GROUP_LABELS[$group]:-Misc}"
      if $first; then first=false; else printf ',\n'; fi
      printf '    "%s": {"label": "%s", "category": "%s", "group": "%s", "status": "%s"}' \
        "$sid" "$(state_json_escape "${SECTION_LABELS[$sid]:-}")" "$(state_json_escape "$category")" "$(state_json_escape "$group")" "$(state_json_escape "$status")"
    done
    printf '\n  }\n}\n'
  } > "$tmp" 2>/dev/null || return 0

  mv "$tmp" "$STATE_FILE" 2>/dev/null || true
  fix_user_file_ownership "$STATE_FILE" 2>/dev/null || true
}

# Tar+gzip the whole state dir into STATE_EXPORT_DIR for copying to another
# machine.
state_export_bundle() {
  local ts archive
  ts="$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$STATE_EXPORT_DIR" 2>/dev/null || true
  archive="${STATE_EXPORT_DIR}/workstation_state_${ts}.tar.gz"
  state_write_snapshot
  tar -czf "$archive" -C "$STATE_DIR" . 2>>"$LOG_FILE" && success "State bundle exported: $archive" || warn "Could not export state bundle"
  [[ -f "$archive" ]] && fix_user_file_ownership "$archive"
}

#### >>>>>>>> module: lib/40-section-status.sh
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

#### >>>>>>>> module: lib/50-prechange-backup.sh
# shellcheck shell=bash
# ============================================================================
# lib/50-prechange-backup.sh - Backup before major changes
# ============================================================================
#
# A small, fast safety net before risky sections (1, 4, 10, 16, 18, 22, 23,
# 26, 30, 32, 33). It is NOT a full backup - Timeshift is still the rollback
# tool - but it copies the config files most likely to be damaged (apt
# sources, fstab, ssh/sshd config, UFW, Docker config, os-release...) into
# ~/workstation_backups/prechange/section_<ID>_<timestamp>[.tar.gz], and can
# also trigger a Timeshift snapshot.
#
# To make another section "risky", add its ID to
# section_requires_prechange_backup and a reason to
# prechange_reason_for_section. Called automatically by run_section
# (lib/60); Section 35 exposes it manually.
#
# FUNCTIONS
#
#   section_requires_prechange_backup - Return success for the section IDs
#       that make major system changes (1,4,10,16,18,22,23,26,30,32,33).
#   prechange_reason_for_section - Human-readable reason shown in the backup
#       prompt for a risky section.
#   copy_if_exists_to_backup - Copy a file/dir into the backup bundle,
#       preserving its path, only if it exists.
#   create_prechange_backup_bundle - Copy key config files (apt sources,
#       fstab, ssh, ufw, docker, os-release...) and system info into a
#       timestamped folder + tar.gz under ~/workstation_backups/prechange.
#   maybe_create_prechange_backup - Offer the config backup (and optionally
#       a Timeshift snapshot) before a risky section runs.
#
# Used by: lib/60-section-runner.sh, sections/35-backup-before-changes.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Backup Before Major Changes Helpers (v57) ----------
# Purpose:
#   Create a small, fast, readable backup bundle before sections that can change
#   package repositories, boot settings, SSH/firewall behavior, Docker state,
#   fstab mounts, or OS identity. This is not a full-system backup; Timeshift is
#   still recommended for rollback, but this bundle gives you quick copies of
#   the config files most likely to be needed during troubleshooting.
section_requires_prechange_backup() {
  local sid="$1"
  case "$sid" in
    1|4|10|16|18|22|23|26|30|32|33)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# Human-readable reason shown in the backup prompt for a risky section.
prechange_reason_for_section() {
  local sid="$1"
  case "$sid" in
    1)  echo "system update / full-upgrade" ;;
    4)  echo "Docker repository and package changes" ;;
    10) echo "firewall changes" ;;
    16) echo "OpenSSH server and sshd_config changes" ;;
    18) echo "fstab and network mount changes" ;;
    22) echo "Ansible package/repository changes" ;;
    23) echo "Terraform / HashiCorp repository changes" ;;
    26) echo "Docker stack creation and container changes" ;;
    30) echo "brightness/backlight and possible GRUB changes" ;;
    32) echo "diagnostics auto-fix / repair actions" ;;
    33) echo "Ageless Linux OS identity changes" ;;
    *)  echo "major system change" ;;
  esac
}

# Copy a file/dir into the backup bundle, preserving its path, only if it
# exists.
copy_if_exists_to_backup() {
  local src="$1"
  local dest_root="$2"
  local rel dest_dir
  [[ -e "$src" ]] || return 0
  rel="${src#/}"
  dest_dir="${dest_root}/$(dirname "$rel")"
  mkdir -p "$dest_dir" 2>/dev/null || true
  if [[ -d "$src" ]]; then
    cp -a "$src" "$dest_dir/" 2>>"$LOG_FILE" || warn "Could not copy directory for backup: $src"
  else
    cp -a "$src" "$dest_dir/" 2>>"$LOG_FILE" || warn "Could not copy file for backup: $src"
  fi
}

# Copy key config files (apt sources, fstab, ssh, ufw, docker,
# os-release...) and system info into a timestamped folder + tar.gz under
# ~/workstation_backups/prechange.
create_prechange_backup_bundle() {
  local section_id="${1:-manual}"
  local reason="${2:-manual backup}"
  local ts backup_dir archive_file
  ts="$(date +%Y%m%d_%H%M%S)"
  backup_dir="${PRECHANGE_BACKUP_DIR}/section_${section_id}_${ts}"
  archive_file="${backup_dir}.tar.gz"

  info "Creating pre-change backup bundle for Section ${section_id}: ${reason}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would create backup bundle under: $backup_dir"
    return 0
  fi

  mkdir -p "$backup_dir" 2>>"$LOG_FILE" || {
    error "Could not create backup directory: $backup_dir"
    record_failure "prechange-backup-dir"
    return 1
  }

  {
    echo "Workstation pre-change backup"
    echo "Generated: $(date)"
    echo "Section: $section_id"
    echo "Reason: $reason"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "Script: $SCRIPT_NAME"
    echo "Run ID: $RUN_ID"
    echo
    echo "Detected OS"
    echo "-----------"
    [[ -f /etc/os-release ]] && cat /etc/os-release
  } > "${backup_dir}/README.txt"

  # Core package/repository and boot configuration.
  copy_if_exists_to_backup /etc/os-release "$backup_dir"
  copy_if_exists_to_backup /etc/os-release.pre-ageless "$backup_dir"
  copy_if_exists_to_backup /etc/lsb-release "$backup_dir"
  copy_if_exists_to_backup /etc/apt/sources.list "$backup_dir"
  copy_if_exists_to_backup /etc/apt/sources.list.d "$backup_dir"
  copy_if_exists_to_backup /etc/apt/keyrings "$backup_dir"
  copy_if_exists_to_backup /etc/apt/apt.conf.d "$backup_dir"
  copy_if_exists_to_backup /etc/default/grub "$backup_dir"
  copy_if_exists_to_backup /boot/grub/grub.cfg "$backup_dir"

  # Network/security/service configuration frequently touched by this script.
  copy_if_exists_to_backup /etc/fstab "$backup_dir"
  copy_if_exists_to_backup /etc/exports "$backup_dir"
  copy_if_exists_to_backup /etc/ssh/sshd_config "$backup_dir"
  copy_if_exists_to_backup /etc/ufw "$backup_dir"
  copy_if_exists_to_backup /etc/docker "$backup_dir"
  copy_if_exists_to_backup /etc/systemd/system "$backup_dir"
  copy_if_exists_to_backup /etc/agelesslinux.conf "$backup_dir"
  copy_if_exists_to_backup /etc/ageless "$backup_dir"
  copy_if_exists_to_backup /etc/userdb "$backup_dir"

  # Include script outputs if they exist.
  copy_if_exists_to_backup "$LOG_FILE" "$backup_dir"
  copy_if_exists_to_backup "$TRACE_FILE" "$backup_dir"
  copy_if_exists_to_backup "$REPORT_FILE" "$backup_dir"
  copy_if_exists_to_backup "$STATE_FILE" "$backup_dir"
  copy_if_exists_to_backup "$HISTORY_FILE" "$backup_dir"

  if tar -czf "$archive_file" -C "$(dirname "$backup_dir")" "$(basename "$backup_dir")" 2>>"$LOG_FILE"; then
    success "Pre-change backup archive created: $archive_file"
  else
    warn "Backup folder was created, but tar archive failed: $backup_dir"
  fi

  fix_user_file_ownership "$backup_dir"
  [[ -f "$archive_file" ]] && fix_user_file_ownership "$archive_file"

  state_record_event "prechange_backup" "$section_id" "${SECTION_LABELS[$section_id]:-manual}" "Backup" "$archive_file" "0"
  return 0
}

# Offer the config backup (and optionally a Timeshift snapshot) before a
# risky section runs.
maybe_create_prechange_backup() {
  local section_id="$1"
  local label="${SECTION_LABELS[$section_id]:-Section $section_id}"
  local reason
  reason="$(prechange_reason_for_section "$section_id")"

  section_requires_prechange_backup "$section_id" || return 0

  echo
  warn "Section ${section_id} - ${label} can make major system changes (${reason})."
  if confirm "Create a pre-change config backup bundle before continuing?" "Y"; then
    create_prechange_backup_bundle "$section_id" "$reason" || warn "Pre-change backup did not complete cleanly. Continuing only if you choose to proceed."
  else
    warn "Skipped pre-change backup for Section ${section_id}."
  fi

  if command_exists timeshift && confirm "Create a Timeshift snapshot before Section ${section_id}?" "N"; then
    local comment="Pre-change snapshot before Section ${section_id} - ${label}"
    if $DRY_RUN; then
      info "[DRY-RUN] Would run: sudo timeshift --create --comments '$comment' --tags O"
    elif sudo timeshift --create --comments "$comment" --tags O 2>&1 | tee -a "$LOG_FILE"; then
      success "Timeshift pre-change snapshot completed."
    else
      warn "Timeshift snapshot failed or was interrupted. Review output above."
      record_optional_failure "timeshift-prechange-section-${section_id}"
    fi
  fi
}

#### >>>>>>>> module: lib/60-section-runner.sh
# shellcheck shell=bash
# ============================================================================
# lib/60-section-runner.sh - Running sections
# ============================================================================
#
# Everything that actually executes a section. run_section is the single
# wrapper every section goes through: offer the pre-change backup, mark the
# section "running", record history events, call the section function,
# record complete/failed and the duration. The other functions find a
# section in the registry and run one, a category, or all of them.
#
# FUNCTIONS
#
#   run_section - Run one section function with the full bookkeeping: backup
#       prompt, status=running, history events, call,
#       status=complete/failed, duration.
#   section_exists - True if a legacy section ID is registered in
#       SECTION_FUNCS.
#   run_registered_section - Look up a section ID in SECTION_FUNCS and run
#       it through run_section.
#   run_group_sections - Walk a menu category, asking Y/n for each section,
#       and run the chosen ones.
#   run_all_sections - Walk every section in menu order, asking before each
#       one.
#
# Used by: sections/26-docker-stack-installer.sh, ui/00-menus.sh,
# ui/10-search.sh, ui/20-favorites.sh, ui/30-profiles.sh,
# ui/40-first-run-wizard.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Run one section function with the full bookkeeping: backup prompt,
# status=running, history events, call, status=complete/failed, duration.
run_section() {
  local section_number="$1"
  local function_name="$2"
  local label="${SECTION_LABELS[$section_number]:-$function_name}"
  local group="${SECTION_GROUPS[$section_number]:-unknown}"
  local category="${GROUP_LABELS[$group]:-Misc}"
  local start_epoch end_epoch duration result rc=0

  maybe_create_prechange_backup "$section_number"

  start_epoch="$(date +%s)"
  SECTION_STATUS["$section_number"]="running"
  save_section_status
  state_record_event "section_start" "$section_number" "$label" "$category" "running" "0"
  state_write_snapshot

  if "$function_name"; then
    result="complete"
    rc=0
  else
    result="failed"
    rc=1
  fi

  end_epoch="$(date +%s)"
  duration=$((end_epoch - start_epoch))
  SECTION_STATUS["$section_number"]="$result"
  save_section_status
  state_record_event "section_end" "$section_number" "$label" "$category" "$result" "$duration"
  state_write_snapshot

  return "$rc"
}

# ---------- Menu ----------
# True if a legacy section ID is registered in SECTION_FUNCS.
section_exists() {
  [[ -n "${SECTION_FUNCS[$1]:-}" ]]
}

# Look up a section ID in SECTION_FUNCS and run it through run_section.
run_registered_section() {
  local section_id="$1"
  if ! section_exists "$section_id"; then
    warn "Unknown section: $section_id"
    return 1
  fi
  run_section "$section_id" "${SECTION_FUNCS[$section_id]}"
}

# Walk a menu category, asking Y/n for each section, and run the chosen
# ones.
run_group_sections() {
  local group="$1"
  local sid nav_id
  for sid in "${NAV_SECTION_IDS[@]}"; do
    [[ "${SECTION_GROUPS[$sid]:-}" == "$group" ]] || continue
    nav_id="$(section_display_id "$sid")"
    if confirm "Run ${nav_id}) ${SECTION_LABELS[$sid]} (legacy Section ${sid})?" "Y"; then
      run_registered_section "$sid"
    fi
  done
}

# Walk every section in menu order, asking before each one.
run_all_sections() {
  local sid
  for sid in "${NAV_SECTION_IDS[@]}"; do
    if confirm "Run $(section_display_id "$sid")) ${SECTION_LABELS[$sid]} (legacy Section ${sid})?" "Y"; then
      run_registered_section "$sid"
    fi
  done
}

#### >>>>>>>> module: lib/65-cli-and-traps.sh
# shellcheck shell=bash
# ============================================================================
# lib/65-cli-and-traps.sh - Command-line arguments, error traps and sudo check
# ============================================================================
#
# Startup/shutdown plumbing used only by main():
#
#   parse_args   --dry-run, --non-interactive (alias --yes), --allow-unverified-downloads, -h/--help
#
#   on_error_trap / on_exit_trap   ERR and EXIT trap handlers (trace file, exit event, final snapshot)
#
#   require_sudo   one "sudo -v" at start; every later "sudo" relies on that cached credential
#
# FUNCTIONS
#
#   parse_args - Handle --dry-run, --non-interactive/--yes and -h/--help
#       (unknown arguments are warned about and ignored).
#   on_error_trap - ERR trap handler: appends exit code, line number and
#       failing command to TRACE_FILE.
#   on_exit_trap - EXIT trap handler: logs clean/failed exit, records the
#       exit event and writes a final state snapshot.
#   require_sudo - Validate sudo credentials once at startup (sudo -v); exit
#       if authentication fails.
#
# Used by: sections/33-ageless-linux.sh, ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only, except the hardened download code) ----


# Handle --dry-run, --non-interactive/--yes and -h/--help (unknown arguments
# are warned about and ignored).
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN=true
        ;;
      --non-interactive|--yes)
        NON_INTERACTIVE=true
        ;;
      --allow-unverified-downloads)
        ALLOW_UNVERIFIED_DOWNLOADS=true
        ;;
      -h|--help)
        cat <<EOF
Usage: $SCRIPT_NAME [--dry-run] [--non-interactive] [--allow-unverified-downloads]

  --dry-run          Show commands that would run for config-changing steps
  --non-interactive  Use default answers for prompts and skip pause prompts
  --allow-unverified-downloads
                     Accept downloads that have no pin in downloads.conf and were
                     never approved (otherwise --non-interactive refuses them)
EOF
        exit 0
        ;;
      *)
        warn "Ignoring unknown argument: $1"
        ;;
    esac
    shift
  done
}

# ERR trap handler: appends exit code, line number and failing command to
# TRACE_FILE.
on_error_trap() {
  local exit_code="$1"
  local line_no="$2"
  local cmd="${3:-<unknown>}"
  printf '%s [TRACE] exit=%s line=%s cmd=%s
' "$(date '+%F %T')" "$exit_code" "$line_no" "$cmd" >> "$TRACE_FILE"
}

# EXIT trap handler: logs clean/failed exit, records the exit event and
# writes a final state snapshot.
on_exit_trap() {
  local exit_code="$?"
  if [[ "$exit_code" -eq 0 ]]; then
    log "INFO" "Script exited cleanly."
  else
    log "ERROR" "Script exited with code $exit_code. Review $LOG_FILE and $TRACE_FILE."
  fi
  state_record_event "script_exit" "" "" "" "$exit_code" "0" 2>/dev/null || true
  state_write_snapshot 2>/dev/null || true
  ws_cleanup_tmp 2>/dev/null || true
}

# ---------- Core Helpers ----------
# Validate sudo credentials once at startup (sudo -v); exit if
# authentication fails.
require_sudo() {
  if ! sudo -v; then
    error "Sudo authentication failed."
    exit 1
  fi
}

#### >>>>>>>> module: lib/70-command-runner.sh
# shellcheck shell=bash
# ============================================================================
# lib/70-command-runner.sh - Command execution helpers (dry-run aware)
# ============================================================================
#
# The engine that runs shell commands. run_step does the real work (apt-lock
# wait, dry-run preview, sudo, live vs logged output, OK/ERROR message) and
# run_cmd / sudo_run / run_cmd_live / sudo_run_live are thin wrappers.
# run_as_user and run_as_user_shell run something as the REAL user with HOME
# and the D-Bus session variables set, which is required for gsettings and
# desktop apps when the script itself runs under sudo.
#
# DRY_RUN support lives here: in dry-run mode commands are printed, never
# executed.
#
# FUNCTIONS
#
#   run_or_preview - Run a command, or in dry-run mode only print/log it.
#   run_as_user - Run a command as STARTING_USER (not root) with HOME, USER
#       and the desktop D-Bus session variables set.
#   run_as_user_shell - Same as run_as_user but runs a string through "bash
#       -lc" (login shell).
#   log_dry_run_command - Format a command with printf %q and log it as a
#       [DRY-RUN CMD] line.
#   run_step - Core command runner: waits for apt locks, honors DRY_RUN,
#       optionally uses sudo and shows live output, logs to LOG_FILE, prints
#       OK/ERROR. All run_cmd/sudo_run wrappers call this.
#   run_cmd - run_step wrapper: normal user, output only to the log.
#   sudo_run - run_step wrapper: with sudo, output only to the log.
#   run_cmd_live - run_step wrapper: normal user, output shown live and
#       logged.
#   sudo_run_live - run_step wrapper: with sudo, output shown live and
#       logged (used for apt operations).
#
# Used by: nearly every module (29 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Run a command, or in dry-run mode only print/log it.
run_or_preview() {
  local desc="$1"
  shift

  if $DRY_RUN; then
    info "[DRY-RUN] $desc"
    printf '[DRY-RUN CMD] %q ' "$@" | tee -a "$LOG_FILE" >/dev/null
    echo | tee -a "$LOG_FILE" >/dev/null
    return 0
  fi

  "$@"
}

# Run a command as STARTING_USER (not root) with HOME, USER and the desktop
# D-Bus session variables set.
run_as_user() {
  local uid
  uid="$(id -u "$STARTING_USER")"
  sudo -u "$STARTING_USER" \
    env \
      HOME="$STARTING_HOME" \
      USER="$STARTING_USER" \
      LOGNAME="$STARTING_USER" \
      XDG_RUNTIME_DIR="/run/user/$uid" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
    "$@"
}

# Same as run_as_user but runs a string through "bash -lc" (login shell).
run_as_user_shell() {
  local uid
  uid="$(id -u "$STARTING_USER")"
  sudo -u "$STARTING_USER" \
    env \
      HOME="$STARTING_HOME" \
      USER="$STARTING_USER" \
      LOGNAME="$STARTING_USER" \
      XDG_RUNTIME_DIR="/run/user/$uid" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
    bash -lc "$*"
}

# Format a command with printf %q and log it as a [DRY-RUN CMD] line.
log_dry_run_command() {
  local prefix="$1"
  shift
  printf '%s' "$prefix" | tee -a "$LOG_FILE" >/dev/null
  printf '%q ' "$@" | tee -a "$LOG_FILE" >/dev/null
  echo | tee -a "$LOG_FILE" >/dev/null
}

# Core command runner: waits for apt locks, honors DRY_RUN, optionally uses
# sudo and shows live output, logs to LOG_FILE, prints OK/ERROR. All
# run_cmd/sudo_run wrappers call this.
run_step() {
  local desc="$1"
  local use_sudo="${2:-false}"
  local live_output="${3:-false}"
  shift 3

  if [[ $# -eq 0 ]]; then
    error "run_step called without a command for: $desc"
    return 1
  fi

  if [[ "$use_sudo" == "true" ]]; then
    case "$1" in
      apt|apt-get|nala|dpkg)
        wait_for_apt_lock || return 1
        ;;
    esac
  fi

  info "$desc"
  [[ "$live_output" == "true" ]] && echo "------------------------------------------------------------"

  if $DRY_RUN; then
    info "[DRY-RUN] Skipping execution for: $desc"
    if [[ "$use_sudo" == "true" ]]; then
      log_dry_run_command '[DRY-RUN CMD] sudo ' "$@"
    else
      log_dry_run_command '[DRY-RUN CMD] ' "$@"
    fi
    [[ "$live_output" == "true" ]] && echo "------------------------------------------------------------"
    success "$desc"
    return 0
  fi

  local -a cmd=("$@")
  local rc=0

  if [[ "$live_output" == "true" ]]; then
    if [[ "$use_sudo" == "true" ]]; then
      sudo DEBIAN_FRONTEND=noninteractive "${cmd[@]}" 2>&1 | tee -a "$LOG_FILE"
      rc=${PIPESTATUS[0]}
    else
      "${cmd[@]}" 2>&1 | tee -a "$LOG_FILE"
      rc=${PIPESTATUS[0]}
    fi
    echo "------------------------------------------------------------"
  else
    if [[ "$use_sudo" == "true" ]]; then
      sudo DEBIAN_FRONTEND=noninteractive "${cmd[@]}" >>"$LOG_FILE" 2>&1
      rc=$?
    else
      "${cmd[@]}" >>"$LOG_FILE" 2>&1
      rc=$?
    fi
  fi

  if (( rc == 0 )); then
    success "$desc"
    return 0
  fi

  error "$desc"
  return 1
}

# run_step wrapper: normal user, output only to the log.
run_cmd() {
  local desc="$1"
  shift
  run_step "$desc" false false "$@"
}

# run_step wrapper: with sudo, output only to the log.
sudo_run() {
  local desc="$1"
  shift
  run_step "$desc" true false "$@"
}

# run_step wrapper: normal user, output shown live and logged.
run_cmd_live() {
  local desc="$1"
  shift
  run_step "$desc" false true "$@"
}

# run_step wrapper: with sudo, output shown live and logged (used for apt
# operations).
sudo_run_live() {
  local desc="$1"
  shift
  run_step "$desc" true true "$@"
}

#### >>>>>>>> module: lib/75-prompts-and-display.sh
# shellcheck shell=bash
# ============================================================================
# lib/75-prompts-and-display.sh - Prompts and section banners
# ============================================================================
#
# User interaction helpers: confirm (Y/n questions that return the default
# in --non-interactive mode), press_enter, the section banner and the
# end-of-section failure summary.
#
# Every question to the user goes through this module (hardened): confirm for
# Y/n, ask / ask_secret for typed values, ask_menu for menu choices. No other
# module calls "read" to prompt, so --non-interactive covers every prompt:
#   - confirm / ask return the DEFAULT without waiting (and log that they did);
#   - ask_secret returns empty (a password is never guessed);
#   - ask_menu refuses to run a menu on a terminal in non-interactive mode, but
#     still reads piped input (printf '12\n13\n' | ./setup.sh --yes), and it
#     returns failure on end-of-input so a menu loop can never spin forever.
# tools/check.sh fails if a module outside this file calls "read -p".
#
# FUNCTIONS
#
#   press_enter - "Press Enter to continue" pause; skipped in
#       non-interactive mode.
#   confirm - Y/n or y/N question with a default; in non-interactive mode it
#       logs and returns the default.
#   ask - Typed answer into ASK_REPLY; non-interactive: logs and uses the
#       default given by the caller.
#   ask_secret - Same for passwords (no echo); non-interactive: empty.
#   ask_menu - Menu choice into ASK_REPLY; fails (return 1) in non-interactive
#       terminal mode and on end-of-input, so callers do "|| return 0".
#   section_result_summary - Print the standard "required / optional
#       failures / skipped" summary at the end of a section.
#   show_section_header - Print the cyan banner at the top of a section.
#
# Used by: nearly every module (47 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# "Press Enter to continue" pause; skipped in non-interactive mode.
press_enter() {
  if $NON_INTERACTIVE; then
    return 0
  fi
  read -r -p "Press Enter to continue..." || true
}

# ask "prompt text" [default]
#   Typed answer in the global ASK_REPLY (not via $(...), so prompts stay on the
#   terminal). Interactive: ASK_REPLY is exactly what was typed (callers keep their
#   own "${x:-default}" line). Non-interactive or end-of-input: ASK_REPLY is the
#   given default and the choice is logged.
ask() {
  local prompt="$1" default="${2:-}"
  ASK_REPLY=""
  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> default '${default}'"
    ASK_REPLY="$default"
    return 0
  fi
  if ! read -r -p "$prompt" ASK_REPLY; then
    ASK_REPLY="$default"
  fi
  return 0
}

# ask_secret "prompt text" - like ask, no echo; never guesses: non-interactive gives "".
ask_secret() {
  local prompt="$1"
  ASK_REPLY=""
  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> left empty"
    return 0
  fi
  read -r -s -p "$prompt" ASK_REPLY || ASK_REPLY=""
  echo
  return 0
}

# ask_menu "prompt text" - menu choice in ASK_REPLY. Returns 1 when no person can
# answer: end-of-input, or non-interactive mode on a real terminal. Callers use
#   ask_menu "..." || return 0      (inside main: || exit 0)
ask_menu() {
  local prompt="$1"
  ASK_REPLY=""
  if $NON_INTERACTIVE && [[ -t 0 ]]; then
    warn "[NON-INTERACTIVE] Menus need a person. Run without --non-interactive, or pipe the choices in."
    return 1
  fi
  if ! read -r -p "$prompt" ASK_REPLY; then
    echo
    return 1
  fi
  return 0
}

# Y/n or y/N question with a default; in non-interactive mode it logs and
# returns the default.
confirm() {
  local prompt="$1"
  local default="${2:-N}"
  local answer

  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> default ${default}"
    [[ "$default" == "Y" ]]
    return
  fi

  if [[ "$default" == "Y" ]]; then
    read -r -p "$prompt [Y/n]: " answer || answer=""
    answer="${answer:-Y}"
  else
    read -r -p "$prompt [y/N]: " answer || answer=""
    answer="${answer:-N}"
  fi

  [[ "$answer" =~ ^[Yy]$ ]]
}

# Print the standard "required / optional failures / skipped" summary at the
# end of a section.
section_result_summary() {
  local section_label="$1"
  local required_count="${2:-0}"
  local optional_count="${3:-0}"
  local skipped_count="${4:-0}"

  echo
  info "${section_label} summary:"
  echo "  Required failures : ${required_count}"
  echo "  Optional failures : ${optional_count}"
  echo "  Skipped items     : ${skipped_count}"
}

# Print the cyan banner at the top of a section.
show_section_header() {
  echo
  printf "${BOLD}${CYAN}============================================================${NC}\n"
  printf "${BOLD}${CYAN}%s${NC}\n" "$1"
  printf "${BOLD}${CYAN}============================================================${NC}\n"
}

#### >>>>>>>> module: lib/80-environment-detection.sh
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

#### >>>>>>>> module: lib/85-apt-packages.sh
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

#### >>>>>>>> module: lib/86-grub-recovery.sh
# shellcheck shell=bash
# ============================================================================
# lib/86-grub-recovery.sh - GRUB (grub-pc) preseed and recovery
# ============================================================================
#
# A full-upgrade that updates grub-pc can stop and ask where to install
# GRUB, which hangs an unattended run. These helpers detect the boot disk,
# pre-answer the debconf question, and attempt recovery after a failed
# upgrade. Used by Section 1 (lib/ and sections/01-system-update.sh).
#
# FUNCTIONS
#
#   detect_grub_install_disk - Work out which disk GRUB is installed on
#       (from /boot and / mounts via findmnt/lsblk).
#   preseed_grub_pc - Pre-answer the grub-pc "install device" question so
#       upgrades can run unattended.
#   recover_grub_pc_if_needed - Attempt grub-pc recovery (preseed +
#       reconfigure) after a failed non-interactive upgrade.
#
# Used by: sections/01-system-update.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Work out which disk GRUB is installed on (from /boot and / mounts via
# findmnt/lsblk).
detect_grub_install_disk() {
  local source="" pkname="" disk=""
  local probe_targets=(/boot / /)
  local target

  for target in /boot /; do
    source="$(findmnt -n -o SOURCE "$target" 2>/dev/null || true)"
    [[ -n "$source" ]] || continue

    if [[ "$source" =~ ^/dev/ ]]; then
      pkname="$(lsblk -no PKNAME "$source" 2>/dev/null | head -n1)"
      if [[ -n "$pkname" ]]; then
        disk="/dev/${pkname}"
        break
      fi

      pkname="$(basename "$source" | sed 's/p\?[0-9].*$//')"
      if [[ -n "$pkname" && -b "/dev/${pkname}" ]]; then
        disk="/dev/${pkname}"
        break
      fi
    fi
  done

  if [[ -z "$disk" ]] && command -v grub-probe >/dev/null 2>&1; then
    source="$(sudo grub-probe --target=device /boot 2>/dev/null || sudo grub-probe --target=device / 2>/dev/null || true)"
    if [[ "$source" =~ ^/dev/ ]]; then
      pkname="$(lsblk -no PKNAME "$source" 2>/dev/null | head -n1)"
      if [[ -n "$pkname" ]]; then
        disk="/dev/${pkname}"
      fi
    fi
  fi

  if [[ -z "$disk" ]]; then
    disk="$(lsblk -dno NAME,TYPE 2>/dev/null | awk '$2=="disk" {print "/dev/"$1; exit}')"
  fi

  [[ -n "$disk" ]] && printf '%s
' "$disk"
}

# Pre-answer the grub-pc "install device" question so upgrades can run
# unattended.
preseed_grub_pc() {
  local grub_disk=""
  grub_disk="$(detect_grub_install_disk)"

  if [[ -z "$grub_disk" ]]; then
    warn "Could not determine GRUB install device automatically. Skipping grub-pc preseed."
    return 1
  fi

  info "Preseeding grub-pc install device: $grub_disk"
  if $DRY_RUN; then
    info "[DRY-RUN] Would preseed grub-pc for $grub_disk"
    return 0
  fi

  while IFS= read -r line; do
    printf '%s
' "$line" | sudo debconf-set-selections >>"$LOG_FILE" 2>&1 || true
  done <<EOF
grub-pc grub-pc/install_devices multiselect $grub_disk
grub-pc grub-pc/install_devices_disks_changed multiselect $grub_disk
grub-pc grub-pc/install_devices_failed boolean false
grub-pc grub-pc/install_devices_empty boolean false
EOF

  success "grub-pc preseed step completed"
  return 0
}

# Attempt grub-pc recovery (preseed + reconfigure) after a failed
# non-interactive upgrade.
recover_grub_pc_if_needed() {
  local grub_disk=""

  if ! dpkg -s grub-pc >/dev/null 2>&1; then
    return 0
  fi

  warn "Attempting grub-pc recovery for noninteractive upgrade..."
  preseed_grub_pc || true
  grub_disk="$(detect_grub_install_disk)"

  if $DRY_RUN; then
    info "[DRY-RUN] Would run grub-pc recovery commands"
    return 0
  fi

  if [[ -n "$grub_disk" ]] && command -v grub-install >/dev/null 2>&1; then
    info "Running grub-install on detected disk: $grub_disk"
    sudo grub-install "$grub_disk" >>"$LOG_FILE" 2>&1 || true
  fi

  if command -v update-grub >/dev/null 2>&1; then
    info "Running update-grub"
    sudo update-grub >>"$LOG_FILE" 2>&1 || true
  fi

  sudo DEBIAN_FRONTEND=noninteractive dpkg-reconfigure grub-pc >>"$LOG_FILE" 2>&1 || true
  sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a >>"$LOG_FILE" 2>&1 || true
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold >>"$LOG_FILE" 2>&1 || true

  if dpkg --audit 2>/dev/null | grep -Eq '(^|[[:space:]])grub-pc([[:space:]]|$)'; then
    warn "grub-pc still appears to need attention after recovery attempt."
    warn "Detected GRUB disk was: ${grub_disk:-<unknown>}"
    return 1
  fi

  success "grub-pc recovery attempt completed"
  return 0
}

#### >>>>>>>> module: lib/87-secure-downloads.sh
# shellcheck shell=bash
# shellcheck disable=SC2024,SC2034  # SC2024: the redirect target is our own log file, intentionally written by the user not root; SC2034: WS_* results are consumed by other modules
# ============================================================================
# lib/87-secure-downloads.sh - Verified downloads (HTTPS only, private temp dir,
#                              pinned fingerprints/checksums, approve-once)
# ============================================================================
#
# WHY THIS MODULE EXISTS
#   Before this module the script fetched software with patterns like
#       curl https://... | sudo bash
#       wget -O /tmp/x.deb ... && sudo dpkg -i /tmp/x.deb
#   Nothing checked WHAT arrived, files lived at predictable names in the
#   world-writable /tmp, and root consumed them directly. This module replaces
#   all of that with one small, tested set of functions.
#
# WHAT IT PROTECTS AGAINST (and what it does not)
#   * A download being replaced, corrupted or truncated        -> pins / digests
#   * A signing key being swapped or having a second key
#     added to the same file                                   -> fingerprint allow-list
#   * Running a remote script nobody looked at                 -> approve-once gate
#   * Another local user planting a file at /tmp/<name>        -> private 0700 temp dir
#   * A file being swapped between "verified" and "used by
#     root"                                                    -> root-owned staging copy
#   * Plain-HTTP downloads or redirects to HTTP                -> https-only
#   It does NOT make an untrustworthy upstream trustworthy: a pin proves "this is
#   the file I reviewed", not "this file is safe".
#
# HOW A DOWNLOAD IS DECIDED  (details and the file format: downloads.conf)
#   pinned entry   -> compared silently; mismatch = hard failure, nothing installed
#   unpinned entry -> ws_review_gate: show SHA-256 / fingerprints, ask once, remember
#                     the answer; --non-interactive refuses unless it was approved
#                     before or --allow-unverified-downloads was given
#
# HOW TO USE IT FROM A SECTION  (examples)
#   Install an apt signing key:
#       ws_install_apt_key hashicorp-key /usr/share/keyrings/hashicorp-archive-keyring.gpg || return 1
#   Get a file, then use it:
#       ws_fetch_verified nemo-mediainfo-tab || return 1       # sets WS_FETCHED_FILE
#       ws_stage_for_root "$WS_FETCHED_FILE"  || return 1      # sets WS_STAGED_FILE
#       sudo dpkg -i "$WS_STAGED_FILE"
#   Run a downloaded script as the normal user:
#       ws_fetch_verified ohmyzsh-installer || return 1
#       run_as_user sh "$WS_FETCHED_FILE"
#   Under --dry-run every function prints what it WOULD do, downloads nothing and
#   returns success with WS_FETCHED_FILE empty, so callers must skip using the file
#   (test with:  $DRY_RUN).
#
# IMPORTANT RULES
#   * Call the ws_* functions DIRECTLY, never inside $(...) - they report results
#     through global variables (WS_FETCHED_FILE, WS_STAGED_FILE, ...) and a
#     subshell would throw those away (and leak the temp dir).
#   * Every URL used by a section must exist in downloads.conf (tools/check.sh
#     verifies this).
#   * Add new downloads to downloads.conf first, then call the helper by id.
#
# FUNCTIONS
#
#   ws_say                  Print and log one line (used for review boxes).
#   ws_sha256               SHA-256 (lowercase hex) of a file.
#   ws_norm_fpr             Normalise a PGP fingerprint (strip spaces, upper-case).
#   ws_fmt_fpr              Fingerprint in readable groups of four.
#   ws_tmpdir_init          Create the private per-run temp dir (0700).
#   ws_cleanup_tmp          Remove the temp dir and the root staging dir (guarded).
#   ws_download             HTTPS-only download with retries, limits, size checks.
#   ws_registry_valid       Validate one line of downloads.conf.
#   ws_registry_load        Read downloads.conf (file next to the script, or the copy
#                           embedded by build.sh) into the WS_REG_* arrays.
#   ws_registry_get         Look up an id; sets WS_ENTRY_URL/PIN/FLAG.
#   ws_approvals_file       Path of the approve-once record.
#   ws_approval_exists      Was this exact id+value approved before?
#   ws_approval_previous    Earlier approval of this id with a different value.
#   ws_approval_record      Remember an approval.
#   ws_review_gate          The approve-once decision (interactive / refuse / override).
#   ws_file_summary         Text block describing a downloaded file for the review.
#   ws_gpg                  gpg with a private GNUPGHOME inside the temp dir.
#   ws_key_info             List the primary keys of a key file (fingerprint, validity,
#                           expiry, user id).
#   ws_verify_key_file      Check that every key in a file is on the allow-list and
#                           none is expired or revoked.
#   ws_review_key           Review-and-approve for a key with no pinned fingerprint.
#   ws_install_apt_key      Download + verify + install a signing key as root.
#   ws_fetch_verified       Download + verify (pin) or approve a file; sets WS_FETCHED_FILE.
#   ws_stage_for_root       Copy a verified file into a root-owned dir and re-check it.
#   ws_github_release_asset Find a release asset and its published SHA-256 via the
#                           GitHub API (parses JSON with python3).
#   ws_fetch_github_release Download that asset and verify it against GitHub's digest.
#   ws_git_checkout         Clone/update a git repository at the tag (and commit) pinned
#                           in downloads.conf (kind "git").
#
# Used by: lib/65-cli-and-traps.sh (cleanup), lib/92-app-installers.sh, and the
# sections that download things (04, 05, 08, 12, 13, 14, 15, 23).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header ----

# Print a line and log it (used for the multi-line review boxes).
ws_say() {
  printf '%s\n' "$*"
  printf '%s [WS] %s\n' "$(date '+%F %T')" "$*" >>"$LOG_FILE" 2>/dev/null || true
}

# SHA-256 of a file as lowercase hex.
ws_sha256() {
  sha256sum -- "$1" | awk '{print tolower($1)}'
}

# Strip spaces/colons and upper-case a PGP fingerprint so spellings compare equal.
ws_norm_fpr() {
  printf '%s' "$1" | tr -d ' :' | tr '[:lower:]' '[:upper:]'
}

# Show a fingerprint in groups of four characters (how vendors print them).
ws_fmt_fpr() {
  printf '%s' "$1" | sed 's/.\{4\}/& /g; s/ $//'
}

# ---------------------------------------------------------------------------
# Private temp dir
# ---------------------------------------------------------------------------

# Create the per-run temp dir: mode 0700, random name. If the script runs as root
# for a normal desktop user, the dir is handed to that user so user-level
# installers (Oh-My-Zsh, JDownloader) can read what was downloaded. Root never
# executes or installs straight from here; see ws_stage_for_root.
ws_tmpdir_init() {
  if [[ -n "$WS_TMP_DIR" && -d "$WS_TMP_DIR" ]]; then
    return 0
  fi
  local d
  d="$(mktemp -d "${TMPDIR:-/tmp}/wssetup.XXXXXXXX")" || {
    error "Could not create a private temporary directory"
    return 1
  }
  chmod 0700 "$d" || return 1
  mkdir -m 0700 "$d/gnupg" || return 1
  if [[ "$(id -u)" -eq 0 && -n "${STARTING_USER:-}" && "$STARTING_USER" != "root" ]]; then
    chown "$STARTING_USER" "$d" 2>/dev/null || true
  fi
  WS_TMP_DIR="$d"
}

# Remove the temp dir and the root staging dir. Both are only removed if their
# path has our own naming pattern, is a real directory (not a symlink), so a
# wrong variable can never turn this into "rm -rf /something-important".
ws_cleanup_tmp() {
  local d="${WS_TMP_DIR:-}"
  if [[ -n "$d" ]]; then
    case "$d" in
      */wssetup.??*)
        if [[ -d "$d" && ! -L "$d" ]]; then
          rm -rf -- "$d"
        fi
        ;;
    esac
    WS_TMP_DIR=""
  fi
  d="${WS_ROOT_STAGE:-}"
  if [[ -n "$d" ]]; then
    case "$d" in
      /var/tmp/wssetup-root.??*)
        if ! sudo -n rm -rf -- "$d" 2>/dev/null; then
          warn "Could not remove the root-only staging directory $d; delete it manually."
        fi
        ;;
    esac
    WS_ROOT_STAGE=""
  fi
  return 0
}

# ---------------------------------------------------------------------------
# Download
# ---------------------------------------------------------------------------

# ws_download URL DEST [MAX_BYTES]
#   HTTPS only (also for redirects), TLS 1.2+, 3 retries, connect/total time limits.
#   The file is written to DEST.part and moved to DEST only if it is non-empty and
#   not larger than MAX_BYTES (checked again after the download because a server
#   that does not announce its size cannot be stopped by curl's own limit).
ws_download() {
  local url="$1" dest="$2" max="${3:-$WS_MAX_FILE_BYTES}"
  local part="${dest}.part" rc=0 size

  if [[ "$url" != https://* ]]; then
    error "Refusing to download over a non-HTTPS URL: $url"
    return 1
  fi

  rm -f -- "$part"
  if command_exists curl; then
    curl --fail --silent --show-error --location \
         --proto '=https' --proto-redir '=https' --tlsv1.2 \
         --retry 3 --retry-connrefused --connect-timeout 20 \
         --max-time "$WS_DOWNLOAD_TIMEOUT" --max-filesize "$max" \
         --output "$part" "$url" >>"$LOG_FILE" 2>&1 || rc=$?
  elif command_exists wget; then
    wget --https-only --secure-protocol=TLSv1_2 --tries=3 --timeout=30 \
         --quiet --output-document="$part" "$url" >>"$LOG_FILE" 2>&1 || rc=$?
  else
    error "Neither curl nor wget is installed; cannot download $url"
    return 1
  fi

  if [[ "$rc" -ne 0 ]]; then
    rm -f -- "$part"
    error "Download failed (exit $rc): $url - see $LOG_FILE"
    return 1
  fi

  size="$(stat -c %s -- "$part" 2>/dev/null || echo 0)"
  if [[ "$size" -le 0 ]]; then
    rm -f -- "$part"
    error "Downloaded file is empty: $url"
    return 1
  fi
  if [[ "$size" -gt "$max" ]]; then
    rm -f -- "$part"
    error "Downloaded file is larger than the allowed $max bytes: $url"
    return 1
  fi

  mv -f -- "$part" "$dest"
}

# ---------------------------------------------------------------------------
# Registry (downloads.conf)
# ---------------------------------------------------------------------------

# ws_registry_valid ID KIND URL PIN [FLAG] [EXTRA] - return 0 if the entry is well formed.
ws_registry_valid() {
  local id="$1" kind="$2" url="$3" pin="$4" flag="${5:-}" extra="${6:-}"
  local url_rx='^https://[A-Za-z0-9._~:/?&=%+@,-]+$'
  local key_rx='^([0-9A-Fa-f]{40}|[0-9A-Fa-f]{64})(,([0-9A-Fa-f]{40}|[0-9A-Fa-f]{64}))*$'
  local sha_rx='^[0-9A-Fa-f]{64}$'

  [[ "$id" =~ ^[a-z0-9][a-z0-9-]*$ ]] || return 1
  [[ -z "$extra" ]] || return 1
  [[ "$url" =~ $url_rx ]] || return 1
  case "$kind" in
    key)  [[ "$pin" == "-" || "$pin" =~ $key_rx ]] || return 1 ;;
    file) [[ "$pin" == "-" || "$pin" =~ $sha_rx ]] || return 1 ;;
    git)  [[ "$pin" == "-" || "$pin" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*(@[0-9a-f]{40})?$ ]] || return 1 ;;
    *)    return 1 ;;
  esac
  [[ -z "$flag" || "$flag" == "floating" ]] || return 1
  return 0
}

# Read downloads.conf once. Search order: $WS_DOWNLOADS_CONF, $SETUP_DIR/downloads.conf,
# then the copy that build.sh embeds in the single-file build (WS_REGISTRY_EMBEDDED).
# Malformed lines are skipped with a warning (using an id that was skipped fails closed).
ws_registry_load() {
  [[ "$WS_REG_LOADED" == true ]] && return 0

  local text="" src="" f line id kind url pin flag extra
  local -a candidates=()
  [[ -n "${WS_DOWNLOADS_CONF:-}" ]] && candidates+=("$WS_DOWNLOADS_CONF")
  [[ -n "${SETUP_DIR:-}" ]] && candidates+=("${SETUP_DIR}/downloads.conf")

  for f in ${candidates[@]+"${candidates[@]}"}; do
    if [[ -r "$f" ]]; then
      text="$(cat "$f")"
      src="$f"
      break
    fi
  done
  if [[ -z "$src" && -n "${WS_REGISTRY_EMBEDDED:-}" ]]; then
    text="$WS_REGISTRY_EMBEDDED"
    src="(embedded copy)"
  fi
  if [[ -z "$src" ]]; then
    error "downloads.conf was not found (looked next to setup.sh and in the built-in copy)."
    return 1
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    id="" kind="" url="" pin="" flag="" extra=""
    read -r id kind url pin flag extra <<<"$line"
    [[ -z "$id" ]] && continue
    if ! ws_registry_valid "$id" "$kind" "$url" "$pin" "$flag" "$extra"; then
      warn "downloads.conf ($src): ignoring malformed entry '$id'"
      continue
    fi
    WS_REG_KIND["$id"]="$kind"
    WS_REG_URL["$id"]="$url"
    if [[ "$pin" == "-" ]]; then
      WS_REG_PIN["$id"]="-"
    elif [[ "$kind" == "key" ]]; then
      WS_REG_PIN["$id"]="$(ws_norm_fpr "$pin")"
    elif [[ "$kind" == "git" ]]; then
      WS_REG_PIN["$id"]="$pin"
    else
      WS_REG_PIN["$id"]="${pin,,}"
    fi
    WS_REG_FLAG["$id"]="${flag:--}"
  done <<<"$text"

  WS_REG_LOADED=true
  return 0
}

# ws_registry_get ID KIND - set WS_ENTRY_URL / WS_ENTRY_PIN / WS_ENTRY_FLAG or fail.
ws_registry_get() {
  local id="$1" kind="$2"
  ws_registry_load || return 1
  if [[ -z "${WS_REG_KIND[$id]:-}" ]]; then
    error "Download '$id' is not listed (or is malformed) in downloads.conf"
    return 1
  fi
  if [[ "${WS_REG_KIND[$id]}" != "$kind" ]]; then
    error "Download '$id' is a '${WS_REG_KIND[$id]}' entry, expected '$kind'"
    return 1
  fi
  WS_ENTRY_URL="${WS_REG_URL[$id]}"
  WS_ENTRY_PIN="${WS_REG_PIN[$id]}"
  WS_ENTRY_FLAG="${WS_REG_FLAG[$id]}"
  return 0
}

# ---------------------------------------------------------------------------
# Approve-once memory
# ---------------------------------------------------------------------------

ws_approvals_file() {
  printf '%s' "${APPROVALS_FILE:-${STATE_DIR}/approved-downloads.tsv}"
}

# ws_approval_exists ID VALUE - was exactly this value approved for this id before?
ws_approval_exists() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 1
  awk -F'\t' -v id="$1" -v v="$2" '$2==id && $3==v {found=1} END{exit !found}' "$f"
}

# ws_approval_previous ID - print "date<TAB>value" of the latest earlier approval of this id.
ws_approval_previous() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 0
  awk -F'\t' -v id="$1" '$2==id {d=$1; v=$3} END{if (d != "") printf "%s\t%s\n", d, v}' "$f"
}

# ws_approval_date ID VALUE - print the date this exact value was approved.
ws_approval_date() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 0
  awk -F'\t' -v id="$1" -v v="$2" '$2==id && $3==v {d=$1} END{print d}' "$f"
}

# ws_approval_record ID VALUE URL - append an approval.
ws_approval_record() {
  local f dir
  f="$(ws_approvals_file)"
  dir="$(dirname "$f")"
  mkdir -p "$dir" 2>/dev/null || true
  printf '%s\t%s\t%s\t%s\n' "$(date -Iseconds 2>/dev/null || date)" "$1" "$2" "$3" >>"$f" 2>/dev/null \
    || warn "Could not record the approval in $f"
  fix_user_file_ownership "$dir" 2>/dev/null || true
  fix_user_file_ownership "$f" 2>/dev/null || true
}

# ws_review_gate ID WHAT VALUE URL SUMMARY
#   The decision for anything that has no pin.
#     - exact VALUE approved before           -> continue silently
#     - --allow-unverified-downloads           -> continue with a loud warning (not remembered)
#     - --non-interactive                      -> refuse
#     - interactive                            -> show SUMMARY, ask (default No), remember a Yes
#   If the id was approved earlier with a DIFFERENT value, that is called out first:
#   it is the one situation where a changed file is worth a second look.
ws_review_gate() {
  local id="$1" what="$2" value="$3" url="$4" summary="$5"
  local prev prev_date prev_val when

  if ws_approval_exists "$id" "$value"; then
    when="$(ws_approval_date "$id" "$value")"
    info "Unchanged since you approved it (${when:-earlier}): $id"
    return 0
  fi

  prev="$(ws_approval_previous "$id")"
  if [[ -n "$prev" ]]; then
    prev_date="${prev%%$'\t'*}"
    prev_val="${prev#*$'\t'}"
    warn "CHANGED: '$id' is different from the version you approved on ${prev_date}."
    warn "  approved before : ${prev_val}"
    warn "  offered now     : ${value}"
    warn "  Upstream may simply have released a new version - or something is wrong."
  fi

  ws_say ""
  ws_say "------------------------------------------------------------"
  ws_say "REVIEW REQUIRED: ${what} '${id}' has no pinned value in downloads.conf"
  ws_say "  Source: ${url}"
  printf '%s\n' "$summary" | while IFS= read -r line; do ws_say "  ${line}"; done
  ws_say "  The script cannot verify this automatically. If the vendor publishes a"
  ws_say "  value, compare it with the one above before approving."
  ws_say "------------------------------------------------------------"

  if [[ "$ALLOW_UNVERIFIED_DOWNLOADS" == true ]]; then
    warn "Continuing WITHOUT verification because --allow-unverified-downloads was given: $id"
    return 0
  fi

  if $NON_INTERACTIVE; then
    error "Refusing unverified download in non-interactive mode: $id"
    error "  Approve it once interactively, pin it in downloads.conf (tools/update-pins.sh),"
    error "  or run with --allow-unverified-downloads if you accept the risk."
    return 1
  fi

  if confirm "Trust this ${what} and continue?" "N"; then
    ws_approval_record "$id" "$value" "$url"
    success "Approved and remembered: $id"
    return 0
  fi
  warn "Not approved: $id"
  return 1
}

# ws_file_summary FILE SHA - text for the review box: size, SHA-256, and for small
# text files (flatpakref, config snippets) the full content so it can be read.
ws_file_summary() {
  local file="$1" sha="$2" size
  size="$(stat -c %s -- "$file" 2>/dev/null || echo '?')"
  printf 'Size   : %s bytes\n' "$size"
  printf 'SHA-256: %s\n' "$sha"
  if [[ "$size" =~ ^[0-9]+$ && "$size" -le 8192 ]] && grep -Iq . "$file" 2>/dev/null; then
    printf 'Content (file is small enough to show in full):\n'
    sed 's/^/    | /' "$file"
  else
    printf 'The file is kept until this script exits, so you can inspect it in another\n'
    printf 'terminal first:  %s\n' "$file"
  fi
}

# ---------------------------------------------------------------------------
# PGP keys
# ---------------------------------------------------------------------------

# gpg with a private GNUPGHOME inside the temp dir, so checking a key never touches
# the user's own ~/.gnupg.
ws_gpg() {
  GNUPGHOME="$WS_TMP_DIR/gnupg" gpg --batch --no-tty --quiet "$@"
}

# ws_key_info FILE - one line per PRIMARY key in FILE (armored or binary):
#   FINGERPRINT|VALIDITY|EXPIRY_EPOCH|USER_ID
# Sub-keys are ignored on purpose: apt trusts a sub-key through its primary key.
ws_key_info() {
  ws_gpg --with-colons --show-keys "$1" 2>/dev/null | awk -F: '
    function flush() { if (have) printf "%s|%s|%s|%s\n", fpr, val, expiry, uid }
    $1 == "pub" { flush(); have = 1; val = $2; expiry = $7; fpr = ""; uid = ""; want = 1; next }
    $1 == "fpr" && want { fpr = $10; want = 0; next }
    $1 == "uid" && uid == "" { uid = $10; next }
    END { flush() }'
}

# ws_verify_key_file FILE FPR_CSV
#   Passes only if FILE holds at least one key, EVERY primary key in it is on the
#   allow-list FPR_CSV, and none is revoked or expired. Sets WS_LAST_KEY_FPRS.
ws_verify_key_file() {
  local file="$1" pin_csv="$2" fpr val expiry uid now a found=0 rc=0
  local -A allowed=()
  for a in ${pin_csv//,/ }; do
    allowed["$(ws_norm_fpr "$a")"]=1
  done
  now="$(date +%s)"
  WS_LAST_KEY_FPRS=""

  while IFS='|' read -r fpr val expiry uid; do
    [[ -n "$fpr" ]] || continue
    found=$((found + 1))
    WS_LAST_KEY_FPRS+="${WS_LAST_KEY_FPRS:+,}${fpr}"
    if [[ -z "${allowed[$fpr]:-}" ]]; then
      error "Key not on the allow-list: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
    if [[ "$val" == "r" ]]; then
      error "Key is REVOKED: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
    if [[ "$val" == "e" || ( "$expiry" =~ ^[0-9]+$ && "$expiry" -le "$now" ) ]]; then
      error "Key has EXPIRED: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
  done < <(ws_key_info "$file")

  if [[ "$found" -eq 0 ]]; then
    error "No PGP public key found in the downloaded file"
    return 1
  fi
  if [[ "$rc" -ne 0 ]]; then
    error "Expected only: $(printf '%s ' "${!allowed[@]}")"
    return 1
  fi
  return 0
}

# ws_review_key ID URL FILE - approve-once for a key that has no pinned fingerprint.
# The remembered value is the sorted list of fingerprints, so it does not depend on
# whether the file is armored or binary.
ws_review_key() {
  local id="$1" url="$2" file="$3"
  local fpr val expiry uid now summary="" list="" n=0 bad=0 exp_txt
  local -a fprs=()
  now="$(date +%s)"
  while IFS='|' read -r fpr val expiry uid; do
    [[ -n "$fpr" ]] || continue
    n=$((n + 1))
    fprs+=("$fpr")
    if [[ "$expiry" =~ ^[0-9]+$ ]]; then
      exp_txt="expires $(date -d "@$expiry" +%F 2>/dev/null || echo "$expiry")"
      [[ "$expiry" -le "$now" ]] && { exp_txt="EXPIRED $(date -d "@$expiry" +%F 2>/dev/null)"; bad=1; }
    else
      exp_txt="does not expire"
    fi
    [[ "$val" == "r" ]] && { exp_txt="REVOKED"; bad=1; }
    summary+="Key ${n}: $(ws_fmt_fpr "$fpr")"$'\n'"       ${uid:-no user id} - ${exp_txt}"$'\n'
  done < <(ws_key_info "$file")

  if [[ "$n" -eq 0 ]]; then
    error "No PGP public key found in the downloaded file: $id"
    return 1
  fi
  if [[ "$bad" -ne 0 ]]; then
    error "The downloaded key file contains an expired or revoked key: $id"
    return 1
  fi
  list="$(printf '%s\n' "${fprs[@]}" | sort | paste -sd, -)"
  WS_LAST_KEY_FPRS="$list"
  ws_review_gate "$id" "PGP signing key" "$list" "$url" "${summary%$'\n'}"
}

# ---------------------------------------------------------------------------
# Public: signing keys
# ---------------------------------------------------------------------------

# ws_install_apt_key ID DEST
#   Download the key registered under ID, verify it (pinned fingerprints, or
#   review-and-approve when the pin is '-'), and install it as DEST:
#     DEST ending in .asc  -> installed as downloaded (must be armored text)
#     any other name       -> installed in binary form (armored keys are converted)
#   The result is root:root 0644, written to DEST.new first and then renamed, so apt
#   never sees a half-written key. The fingerprints are checked on the FINAL bytes
#   that get installed, not only on the download.
ws_install_apt_key() {
  local id="$1" dest="$2" raw final staged armored=false pin

  ws_registry_get "$id" key || return 1
  pin="$WS_ENTRY_PIN"

  if $DRY_RUN; then
    if [[ "$pin" == "-" ]]; then
      info "[DRY-RUN] Would download signing key '$id' from $WS_ENTRY_URL, ask you to approve its fingerprint, and install it as $dest"
    else
      info "[DRY-RUN] Would download signing key '$id' from $WS_ENTRY_URL, require fingerprint ${pin}, and install it as $dest"
    fi
    return 0
  fi

  ws_tmpdir_init || return 1
  raw="$WS_TMP_DIR/$id.key"
  final="$WS_TMP_DIR/$id.keyring"
  # A section can run twice in one session; gpg --dearmor refuses to overwrite.
  rm -f -- "$raw" "$final"

  ws_download "$WS_ENTRY_URL" "$raw" "$WS_MAX_KEY_BYTES" || return 1

  if grep -q -- '-----BEGIN PGP PUBLIC KEY BLOCK-----' "$raw" 2>/dev/null; then
    armored=true
  fi

  case "$dest" in
    *.asc)
      if [[ "$armored" != true ]]; then
        error "Key '$id' was not delivered as armored text but $dest needs that format"
        return 1
      fi
      cp -- "$raw" "$final" || return 1
      ;;
    *)
      if [[ "$armored" == true ]]; then
        ws_gpg --dearmor --output "$final" "$raw" || {
          error "Could not convert key '$id' to binary form"
          return 1
        }
      else
        cp -- "$raw" "$final" || return 1
      fi
      ;;
  esac

  if [[ "$pin" == "-" ]]; then
    ws_review_key "$id" "$WS_ENTRY_URL" "$final" || return 1
  else
    if ! ws_verify_key_file "$final" "$pin"; then
      error "Signing key '$id' does NOT match the fingerprint(s) pinned in downloads.conf."
      error "  Pinned : $(printf '%s ' ${pin//,/ })"
      error "  Found  : ${WS_LAST_KEY_FPRS:-none}"
      error "  If the vendor rotated its key, confirm the new fingerprint on the vendor's"
      error "  own page, then update downloads.conf (tools/update-pins.sh helps)."
      return 1
    fi
    info "Signing key '$id' verified: $(ws_fmt_fpr "${WS_LAST_KEY_FPRS%%,*}")"
  fi

  WS_VERIFIED_SHA["$final"]="$(ws_sha256 "$final")"
  ws_stage_for_root "$final" || return 1
  staged="$WS_STAGED_FILE"

  sudo install -d -m 0755 "$(dirname "$dest")" >>"$LOG_FILE" 2>&1 || {
    error "Could not create $(dirname "$dest")"
    return 1
  }
  sudo install -m 0644 -o root -g root "$staged" "${dest}.new" >>"$LOG_FILE" 2>&1 \
    && sudo mv -f "${dest}.new" "$dest" >>"$LOG_FILE" 2>&1 || {
      sudo rm -f "${dest}.new" >>"$LOG_FILE" 2>&1 || true
      error "Could not install the signing key to $dest"
      return 1
    }
  success "Installed signing key '$id' as $dest"
  return 0
}

# ---------------------------------------------------------------------------
# Public: files
# ---------------------------------------------------------------------------

# ws_fetch_verified ID [MAX_BYTES]
#   Download the file registered under ID into the private temp dir and verify it:
#     pinned    -> SHA-256 must match, otherwise hard failure (file deleted)
#     unpinned  -> ws_review_gate (approve once / refuse in non-interactive mode)
#   On success WS_FETCHED_FILE is the path and WS_FETCHED_SHA256 its hash. Under
#   --dry-run nothing is downloaded and WS_FETCHED_FILE stays empty.
ws_fetch_verified() {
  local id="$1" max="${2:-$WS_MAX_FILE_BYTES}" file sha pin
  WS_FETCHED_FILE=""
  WS_FETCHED_SHA256=""

  ws_registry_get "$id" file || return 1
  pin="$WS_ENTRY_PIN"

  if $DRY_RUN; then
    if [[ "$pin" == "-" ]]; then
      info "[DRY-RUN] Would download '$id' from $WS_ENTRY_URL and ask you to approve its SHA-256"
    else
      info "[DRY-RUN] Would download '$id' from $WS_ENTRY_URL and require SHA-256 ${pin}"
    fi
    return 0
  fi

  ws_tmpdir_init || return 1
  file="$WS_TMP_DIR/$id.download"
  ws_download "$WS_ENTRY_URL" "$file" "$max" || return 1
  sha="$(ws_sha256 "$file")"

  if [[ "$pin" != "-" ]]; then
    if [[ "$sha" != "$pin" ]]; then
      rm -f -- "$file"
      error "SHA-256 mismatch for '$id' - NOT using the download."
      error "  Pinned in downloads.conf: $pin"
      error "  Downloaded just now     : $sha"
      if [[ "$WS_ENTRY_FLAG" == "floating" ]]; then
        error "  This URL serves changing content; remove the pin or refresh it."
      else
        error "  If upstream published a new version, review it and run tools/update-pins.sh."
      fi
      return 1
    fi
    info "Verified '$id': SHA-256 matches the pin in downloads.conf"
  else
    ws_review_gate "$id" "download" "$sha" "$WS_ENTRY_URL" "$(ws_file_summary "$file" "$sha")" || {
      rm -f -- "$file"
      return 1
    }
  fi

  # When running as root for a desktop user, let that user read the file (the
  # private dir is theirs too). Root never trusts it again without re-hashing.
  if [[ "$(id -u)" -eq 0 && -n "${STARTING_USER:-}" && "$STARTING_USER" != "root" ]]; then
    chown "$STARTING_USER" "$file" 2>/dev/null || true
  fi

  WS_VERIFIED_SHA["$file"]="$sha"
  WS_FETCHED_FILE="$file"
  WS_FETCHED_SHA256="$sha"
  return 0
}

# ws_stage_for_root FILE
#   Anything root is going to install or unpack (dpkg -i, unzip, flatpak install,
#   apt key) is first copied into a root-only directory and hashed again THERE, so a
#   process running as the normal user cannot swap the file between "verified" and
#   "used". Only files that passed verification (listed in WS_VERIFIED_SHA) are
#   accepted. Sets WS_STAGED_FILE.
ws_stage_for_root() {
  local src="$1" expected actual name
  WS_STAGED_FILE=""

  expected="${WS_VERIFIED_SHA[$src]:-}"
  if [[ -z "$expected" ]]; then
    error "Refusing to hand an unverified file to root: $src"
    return 1
  fi
  if [[ -z "$WS_ROOT_STAGE" ]]; then
    WS_ROOT_STAGE="$(sudo mktemp -d /var/tmp/wssetup-root.XXXXXXXX)" || {
      WS_ROOT_STAGE=""
      error "Could not create the root-only staging directory"
      return 1
    }
  fi
  name="$(basename -- "$src")"
  sudo install -m 0600 -o root -g root "$src" "$WS_ROOT_STAGE/$name" >>"$LOG_FILE" 2>&1 || {
    error "Could not stage $name for root"
    return 1
  }
  actual="$(sudo sha256sum -- "$WS_ROOT_STAGE/$name" | awk '{print tolower($1)}')"
  if [[ "$actual" != "$expected" ]]; then
    sudo rm -f -- "$WS_ROOT_STAGE/$name" >>"$LOG_FILE" 2>&1 || true
    error "File changed after it was verified (expected $expected, got $actual): $name"
    return 1
  fi
  WS_STAGED_FILE="$WS_ROOT_STAGE/$name"
  return 0
}

# ---------------------------------------------------------------------------
# Public: GitHub release assets (used for WinBoat, whose URL changes every release)
# ---------------------------------------------------------------------------

# ws_github_release_asset OWNER/REPO NAME_REGEX
#   Ask the GitHub API for the latest release and pick the first asset whose NAME
#   matches NAME_REGEX. Sets WS_GH_TAG, WS_GH_NAME, WS_GH_URL and WS_GH_SHA256 (the
#   digest GitHub publishes for the asset; empty if GitHub did not publish one).
#   The asset URL must be a github.com release download of the SAME repository.
ws_github_release_asset() {
  local repo="$1" rx="$2" json out
  local -a lines=()
  local repo_rx='^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$'
  local name_rx='^[A-Za-z0-9._+-]+$'
  WS_GH_TAG="" WS_GH_NAME="" WS_GH_URL="" WS_GH_SHA256=""

  [[ "$repo" =~ $repo_rx ]] || { error "Invalid GitHub repository name: $repo"; return 1; }
  ws_tmpdir_init || return 1
  json="$WS_TMP_DIR/release-${repo//\//_}.json"
  ws_download "https://api.github.com/repos/${repo}/releases/latest" "$json" "$WS_MAX_JSON_BYTES" || return 1

  if command_exists python3; then
    out="$(python3 -I - "$json" "$rx" "$repo" <<'PY'
import json, re, sys
path, rx, repo = sys.argv[1:4]
with open(path, encoding="utf-8") as fh:
    data = json.load(fh)
tag = data.get("tag_name") or ""
prefix = "https://github.com/%s/releases/download/" % repo
for asset in data.get("assets") or []:
    name = asset.get("name") or ""
    url = asset.get("browser_download_url") or ""
    if re.search(rx, name) and url.startswith(prefix):
        digest = asset.get("digest") or ""
        digest = digest[7:].lower() if digest.startswith("sha256:") else ""
        print(tag)
        print(name)
        print(url)
        print(digest)
        sys.exit(0)
sys.exit(3)
PY
    )" || { error "No asset matching '$rx' in the latest release of $repo"; return 1; }
    mapfile -t lines <<<"$out"
    WS_GH_TAG="${lines[0]:-}"
    WS_GH_NAME="${lines[1]:-}"
    WS_GH_URL="${lines[2]:-}"
    WS_GH_SHA256="${lines[3]:-}"
  else
    warn "python3 is not available: cannot read GitHub's published digest, falling back to URL matching only."
    WS_GH_URL="$(grep -oE "https://github\.com/${repo}/releases/download/[^\"]+" "$json" | grep -E "$rx" | head -n1)"
    WS_GH_NAME="$(basename -- "$WS_GH_URL")"
  fi

  if [[ -z "$WS_GH_URL" || ! "$WS_GH_NAME" =~ $name_rx ]]; then
    error "No usable release asset matching '$rx' in the latest release of $repo"
    return 1
  fi
  return 0
}

# ws_fetch_github_release ID OWNER/REPO NAME_REGEX
#   Download the matching asset and verify it against the SHA-256 GitHub publishes
#   for it (a mismatch is a hard failure). If GitHub published no digest, fall back
#   to approve-once under ID. Sets WS_FETCHED_FILE / WS_FETCHED_SHA256 and keeps
#   WS_GH_TAG / WS_GH_NAME for messages.
ws_fetch_github_release() {
  local id="$1" repo="$2" rx="$3" file sha
  WS_FETCHED_FILE=""
  WS_FETCHED_SHA256=""

  if $DRY_RUN; then
    info "[DRY-RUN] Would look up the latest ${repo} release, download the asset matching '${rx}' and check it against GitHub's published SHA-256"
    return 0
  fi

  ws_github_release_asset "$repo" "$rx" || return 1
  file="$WS_TMP_DIR/$WS_GH_NAME"
  ws_download "$WS_GH_URL" "$file" "$WS_MAX_FILE_BYTES" || return 1
  sha="$(ws_sha256 "$file")"
  info "Release ${WS_GH_TAG:-?}: ${WS_GH_NAME}  sha256=${sha}"

  if [[ -n "$WS_GH_SHA256" ]]; then
    if [[ "$sha" != "$WS_GH_SHA256" ]]; then
      rm -f -- "$file"
      error "SHA-256 of the download does not match the digest GitHub publishes for it."
      error "  GitHub says : $WS_GH_SHA256"
      error "  Downloaded  : $sha"
      return 1
    fi
    success "Matches the SHA-256 digest GitHub publishes for this release asset"
  else
    warn "GitHub published no digest for ${WS_GH_NAME}; falling back to manual approval."
    ws_review_gate "$id" "release asset" "$sha" "$WS_GH_URL" "$(ws_file_summary "$file" "$sha")" || {
      rm -f -- "$file"
      return 1
    }
  fi

  WS_VERIFIED_SHA["$file"]="$sha"
  WS_FETCHED_FILE="$file"
  WS_FETCHED_SHA256="$sha"
  return 0
}

# ---------------------------------------------------------------------------
# Public: git repositories (zsh plugins, Powerlevel10k)
# ---------------------------------------------------------------------------

# ws_git_checkout ID DEST
#   Registry kind "git": pin is  TAG  or  TAG@COMMIT40  (or '-' = unpinned).
#     fresh DEST    -> shallow clone of TAG into the private temp dir, check that HEAD is
#                      COMMIT (if given), only then move it to DEST. A wrong commit leaves
#                      nothing behind.
#     existing DEST -> fetch TAG and switch to it (old clones that followed the default
#                      branch are moved onto the pinned tag); COMMIT is checked again.
#     unpinned      -> behaves like before (clone_or_update_repo) with a warning.
#   Runs git as the desktop user. A TAG alone protects against accidental drift, but a
#   tag can be moved by its owner; add @COMMIT (tools/update-pins.sh prints it) to pin
#   the exact content. Failure returns 1 and leaves any existing DEST untouched.
ws_git_checkout() {
  local id="$1" dest="$2" ref commit="" url tmp head
  ws_registry_get "$id" git || return 1
  url="$WS_ENTRY_URL"

  if [[ "$WS_ENTRY_PIN" == "-" ]]; then
    warn "'$id' is not pinned in downloads.conf: following the repository's default branch."
    if $DRY_RUN; then
      info "[DRY-RUN] Would clone/update $url into $dest"
      return 0
    fi
    clone_or_update_repo "$url" "$dest"
    return 0
  fi

  ref="${WS_ENTRY_PIN%%@*}"
  [[ "$WS_ENTRY_PIN" == *@* ]] && commit="${WS_ENTRY_PIN#*@}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would check out $url at ${ref}${commit:+ (commit ${commit:0:12})} into $dest"
    return 0
  fi

  if [[ -d "$dest/.git" ]]; then
    if run_as_user git -C "$dest" -c advice.detachedHead=false fetch --depth 1 origin "refs/tags/${ref}:refs/tags/${ref}" >>"$LOG_FILE" 2>&1 \
       && run_as_user git -C "$dest" -c advice.detachedHead=false checkout --force "refs/tags/${ref}" >>"$LOG_FILE" 2>&1; then
      head="$(run_as_user git -C "$dest" rev-parse HEAD 2>/dev/null)"
    else
      warn "Could not move $(basename "$dest") to ${ref}; leaving it as it was"
      return 1
    fi
  else
    ws_tmpdir_init || return 1
    tmp="$WS_TMP_DIR/git-$id"
    if ! run_as_user git -c advice.detachedHead=false clone --depth 1 --branch "$ref" "$url" "$tmp" >>"$LOG_FILE" 2>&1; then
      warn "Could not clone $url at ${ref}"
      return 1
    fi
    head="$(run_as_user git -C "$tmp" rev-parse HEAD 2>/dev/null)"
    if [[ -n "$commit" && "$head" != "$commit" ]]; then
      error "'$id' at ${ref} is commit ${head}, not the pinned ${commit} - NOT installing it."
      return 1
    fi
    if ! run_as_user mv -- "$tmp" "$dest" >>"$LOG_FILE" 2>&1; then
      error "Could not move the verified clone to $dest"
      return 1
    fi
  fi

  if [[ -n "$commit" && "$head" != "$commit" ]]; then
    error "$(basename "$dest") at ${ref} is commit ${head}, not the pinned ${commit}."
    return 1
  fi
  success "$(basename "$dest") at ${ref} (${head:0:12})"
  return 0
}

#### >>>>>>>> module: lib/88-file-helpers.sh
# shellcheck shell=bash
# ============================================================================
# lib/88-file-helpers.sh - File, config and template helpers
# ============================================================================
#
# Safe, repeatable file edits: backup_file (copy to ~/workstation_backups
# before editing), append_if_missing / replace_or_append /
# append_block_if_missing (idempotent edits), write_user_template (writes
# generated files only when content changed), fix_user_file_ownership (chown
# back after sudo writes), clone_or_update_repo, plus small output helpers.
# Running a section twice should not duplicate lines - these helpers are
# why.
#
# FUNCTIONS
#
#   ensure_dir - mkdir -p wrapper.
#   backup_file - Copy a file into ~/workstation_backups (path flattened
#       into the name) before it is edited.
#   fix_user_file_ownership - chown a file back to STARTING_USER after a
#       sudo/root write.
#   append_if_missing - Append a line to a file only if that exact line is
#       not already there (backs up /etc files).
#   replace_or_append - Replace the first line matching a regex, or append
#       the new line if none matches.
#   install_asset - Install a bundled file from assets/ (or the copy embedded in the
#       single-file build) to a root-owned path.
#   clone_or_update_repo - git clone --depth 1 as the user, or git pull
#       --ff-only if already cloned.
#   show_user_file_preview - Print the first N lines of a file between
#       separator lines.
#   ensure_user_dirs - Create directories as the real user (honors dry-run).
#   write_user_template - Write stdin to a file only if the content changed
#       (compares with cmp); used for generated scripts/configs.
#   append_block_if_missing - Append a multi-line block from stdin unless
#       the marker line is already in the file.
#   write_url_note - Write a small text file of access URLs/notes (honors
#       dry-run).
#
# Used by: nearly every module (27 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# mkdir -p wrapper.
ensure_dir() {
  mkdir -p "$1"
}


# Copy a file into ~/workstation_backups (path flattened into the name)
# before it is edited.
backup_file() {
  local file="$1"

  if [[ ! -e "$file" ]]; then
    info "No existing file to back up: $file"
    return 0
  fi

  local backup_root="${HOME}/workstation_backups"
  local sanitized_rel
  sanitized_rel="$(printf '%s' "$file" | sed 's#^/##; s#/#__#g')"
  local backup_path="${backup_root}/${sanitized_rel}.bak.$(date +%Y%m%d%H%M%S)"
  if $DRY_RUN; then
    info "[DRY-RUN] Would back up $file to $backup_path"
    return 0
  fi

  mkdir -p "$backup_root" >>"$LOG_FILE" 2>&1 || true

  if sudo cp -a "$file" "$backup_path" >>"$LOG_FILE" 2>&1; then
    success "Backed up $file to $backup_path"
    return 0
  else
    warn "Failed to back up $file"
    record_failure "backup:$(basename "$file")"
    return 1
  fi
}

# chown a file back to STARTING_USER after a sudo/root write.
fix_user_file_ownership() {
  local file="$1"
  if [[ -e "$file" ]]; then
    sudo chown "$STARTING_USER:$STARTING_USER" "$file" >>"$LOG_FILE" 2>&1 || true
  fi
}

# Append a line to a file only if that exact line is not already there
# (backs up /etc files).
append_if_missing() {
  local file="$1"
  local line="$2"
  touch "$file"

  if grep -Fqx "$line" "$file"; then
    fix_user_file_ownership "$file"
    return 0
  fi

  if [[ "$file" == /etc/* ]]; then
    backup_file "$file" || true
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would append line to $file: $line"
    return 0
  fi

  echo "$line" >> "$file"
  fix_user_file_ownership "$file"
}

# Replace the first line matching a regex, or append the new line if none
# matches.
replace_or_append() {
  local file="$1"
  local regex="$2"
  local newline="$3"

  touch "$file"

  if [[ "$file" == /etc/* ]]; then
    backup_file "$file" || true
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would update $file using regex: $regex"
    return 0
  fi

  if grep -Eq "$regex" "$file"; then
    sed -i -E "s|$regex|$newline|" "$file"
  else
    echo "$newline" >> "$file"
  fi
  fix_user_file_ownership "$file"
}

# git clone --depth 1 as the user, or git pull --ff-only if already cloned.
clone_or_update_repo() {
  local repo_url="$1"
  local target_dir="$2"

  if [[ -d "$target_dir/.git" ]]; then
    run_as_user git -C "$target_dir" pull --ff-only >>"$LOG_FILE" 2>&1 \
      && success "Updated $(basename "$target_dir")" \
      || warn "Could not update $(basename "$target_dir")"
  else
    run_as_user git clone --depth 1 "$repo_url" "$target_dir" >>"$LOG_FILE" 2>&1 \
      && success "Cloned $(basename "$target_dir")" \
      || warn "Could not clone $(basename "$target_dir")"
  fi
}

# install_asset NAME DEST MODE
#   Install a bundled helper file (assets/NAME next to setup.sh) to DEST as root:root
#   with MODE (e.g. 0755). The single-file build has no assets/ directory: build.sh
#   embeds each asset in a variable WS_ASSET_<name with non-alphanumerics as _>, and this
#   function writes that out instead. Dry-run only reports what it would do.
install_asset() {
  local name="$1" dest="$2" mode="${3:-0644}" src var tmp
  src="${SETUP_DIR:-}/assets/${name}"
  var="WS_ASSET_${name//[^A-Za-z0-9]/_}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would install bundled file ${name} to ${dest} (mode ${mode})"
    return 0
  fi

  if [[ -n "${SETUP_DIR:-}" && -f "$src" ]]; then
    sudo install -D -m "$mode" -o root -g root "$src" "$dest" >>"$LOG_FILE" 2>&1
    return
  fi
  if [[ -n "${!var:-}" ]]; then
    ws_tmpdir_init || return 1
    tmp="$WS_TMP_DIR/asset-${name}"
    printf '%s\n' "${!var}" >"$tmp" || return 1
    sudo install -D -m "$mode" -o root -g root "$tmp" "$dest" >>"$LOG_FILE" 2>&1
    return
  fi
  error "Bundled file not found: assets/${name}"
  return 1
}

# Print the first N lines of a file between separator lines.
show_user_file_preview() {
  local file="$1"
  local lines="${2:-10}"

  if [[ -f "$file" ]]; then
    echo "------------------------------------------------------------"
    sed -n "1,${lines}p" "$file"
    echo "------------------------------------------------------------"
  fi
}

# Create directories as the real user (honors dry-run).
ensure_user_dirs() {
  local dir
  for dir in "$@"; do
    if $DRY_RUN; then
      info "[DRY-RUN] Would create directory: $dir"
    else
      run_as_user mkdir -p "$dir" >>"$LOG_FILE" 2>&1 || true
      fix_user_file_ownership "$dir"
    fi
  done
}

# Write stdin to a file only if the content changed (compares with cmp);
# used for generated scripts/configs.
write_user_template() {
  local target="$1"
  local tmp
  tmp="$(mktemp)"
  cat > "$tmp"

  if [[ -f "$target" ]] && cmp -s "$tmp" "$target"; then
    rm -f "$tmp"
    info "Template already up to date: $target"
    return 0
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write template: $target"
    rm -f "$tmp"
    return 0
  fi

  run_as_user mkdir -p "$(dirname "$target")" >>"$LOG_FILE" 2>&1 || true
  cp "$tmp" "$target"
  rm -f "$tmp"
  fix_user_file_ownership "$target"
  success "Wrote template: $target"
}

# Append a multi-line block from stdin unless the marker line is already in
# the file.
append_block_if_missing() {
  local file="$1"
  local marker="$2"
  local tmp
  tmp="$(mktemp)"
  cat > "$tmp"

  touch "$file"
  if grep -Fq "$marker" "$file" 2>/dev/null; then
    rm -f "$tmp"
    info "Block already present in $file: $marker"
    fix_user_file_ownership "$file"
    return 0
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would append block to $file: $marker"
    rm -f "$tmp"
    return 0
  fi

  cat "$tmp" >> "$file"
  rm -f "$tmp"
  fix_user_file_ownership "$file"
  success "Appended block to $file: $marker"
}

# Write a small text file of access URLs/notes (honors dry-run).
write_url_note() {
  local file="$1"
  shift
  if $DRY_RUN; then
    info "[DRY-RUN] Would write URL notes to $file"
    return 0
  fi
  run_as_user bash -c 'cat > "$1"' _ "$file" <<< "$*" >>"$LOG_FILE" 2>&1 || true
  fix_user_file_ownership "$file"
}

#### >>>>>>>> module: lib/90-gsettings.sh
# shellcheck shell=bash
# ============================================================================
# lib/90-gsettings.sh - Desktop settings (gsettings) helpers
# ============================================================================
#
# Defensive gsettings wrappers. Cinnamon, GNOME and Zorin have different
# schemas, so sections never assume a key exists: set_gsetting_if_supported
# checks that the key exists and is writable and otherwise skips quietly.
# All calls run as the real user through run_as_user.
#
# FUNCTIONS
#
#   gsettings_key_exists - True if a gsettings schema has the given key.
#   gsettings_key_writable - True if that gsettings key can be written.
#   set_gsetting_if_supported - gsettings set, but skip quietly when the key
#       does not exist or is not writable on this desktop.
#   get_gsetting_if_available - gsettings get that returns
#       <unavailable>/<read-failed> instead of failing.
#
# Used by: sections/06-monospace-font.sh, sections/09-date-time-privacy.sh,
# sections/11-nemo-preferences.sh, sections/31-desktop-environment.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- GSettings Helpers ----------
# True if a gsettings schema has the given key.
gsettings_key_exists() {
  local schema="$1"
  local key="$2"
  run_as_user gsettings list-keys "$schema" 2>/dev/null | grep -Fxq "$key"
}

# True if that gsettings key can be written.
gsettings_key_writable() {
  local schema="$1"
  local key="$2"
  run_as_user gsettings writable "$schema" "$key" 2>/dev/null | grep -Fxq true
}

# gsettings set, but skip quietly when the key does not exist or is not
# writable on this desktop.
set_gsetting_if_supported() {
  local schema="$1"
  local key="$2"
  local value="$3"

  if ! gsettings_key_exists "$schema" "$key"; then
    info "Skipping unsupported gsettings key: $schema::$key"
    return 0
  fi

  if ! gsettings_key_writable "$schema" "$key"; then
    info "Skipping non-writable gsettings key: $schema::$key"
    return 0
  fi

  if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
    success "Set $schema::$key to $value"
  else
    warn "Could not set $schema::$key"
  fi
}

# gsettings get that returns <unavailable>/<read-failed> instead of failing.
get_gsetting_if_available() {
  local schema="$1"
  local key="$2"

  if gsettings_key_exists "$schema" "$key"; then
    run_as_user gsettings get "$schema" "$key" 2>/dev/null || echo "<read-failed>"
  else
    echo "<unavailable>"
  fi
}

#### >>>>>>>> module: lib/92-app-installers.sh
# shellcheck shell=bash
# ============================================================================
# lib/92-app-installers.sh - Snap, Flatpak and vendor application installers
# ============================================================================
#
# Generic "install this app" building blocks shared by several sections:
# Snap helpers (Ubuntu/Zorin), Flathub setup + Flatpak install, the
# 1Password apt repo, and the Brave installer. App-specific installers live
# with their section (WinBoat, JDownloader, VS Code, Nemo MediaInfo).
#
# Hardened: both repo keys now go through lib/87-secure-downloads.sh
# (ws_install_apt_key), and Brave is installed from its apt repository instead
# of piping Brave's install script into bash. Key ids live in downloads.conf.
#
# FUNCTIONS
#
#   ensure_snap_available - Make sure snapd is usable (Ubuntu/Zorin only;
#       warns on other distros).
#   snap_app_installed - True if a snap is installed.
#   install_snap_app - Install a snap (with optional flags) and record
#       failures.
#   ensure_flatpak_flathub - Install flatpak if needed and add the Flathub
#       remote.
#   flatpak_app_installed - True if a Flatpak app id is installed.
#   install_flatpak_app - Install a Flatpak app id from Flathub
#       (system-wide) and log the result.
#   setup_1password_repo - Add the 1Password apt repo and signing key.
#   install_brave_official - Install Brave from Brave's apt repository
#       (key verified via downloads.conf, repo file written by this script).
#   install_fastfetch - fastfetch from the distro repo when it has one; otherwise
#       the project's GitHub .deb, checked against GitHub's published SHA-256.
#   write_default_tmux_conf - Write a small ~/.tmux.conf, only if none exists.
#   ensure_dialout_membership - Add the desktop user to the dialout group (serial
#       console access for picocom/minicom).
#   configure_shell_history - Append a marked history block to ~/.bashrc (and to
#       ~/.zshrc when it exists): large history, saved immediately, shared between
#       terminals. Added once, never rewritten.
#
# Used by: sections/02-core-and-vendor-apps.sh, sections/03-flatpak-apps.sh,
# sections/13-winboat.sh, sections/14-jdownloader.sh,
# sections/15-vscode-github.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only, except the hardened download code) ----


# ------------------------------------------------------------
# Function: ensure_snap_available
# Purpose:
#   Install/enable snapd only when the user explicitly chooses a Snap-based
#   install path. We do not force Snap on LMDE/Debian.
# ------------------------------------------------------------
ensure_snap_available() {
  if command_exists snap; then
    HAS_SNAP=true
    return 0
  fi

  if [[ "$DISTRO_FAMILY" != "ubuntu" ]]; then
    warn "Snap is not installed and is not the preferred path for this distro."
    return 1
  fi

  if confirm "Snap is not installed. Install snapd now?" "Y"; then
    if pkg_install snapd; then
      sudo systemctl enable --now snapd.socket >>"$LOG_FILE" 2>&1 || true
      HAS_SNAP=true
      success "snapd installed/enabled"
      return 0
    fi
  fi

  warn "Snap is unavailable."
  return 1
}

# ---------- Snap Helpers ----------
# These helpers are used only when the user chooses a Snap install path.
# They keep Snap-specific logic out of individual sections.
# True if a snap is installed.
snap_app_installed() {
  local app_name="$1"
  snap list "$app_name" >/dev/null 2>&1
}

# Install a snap (with optional flags) and record failures.
install_snap_app() {
  local app_name="$1"
  local label="$2"
  shift 2

  if ! ensure_snap_available; then
    record_failure "snap-${app_name}"
    return 1
  fi

  if snap_app_installed "$app_name"; then
    success "Already installed (Snap): $label"
    return 0
  fi

  info "Installing Snap app: $label"
  if sudo snap install "$app_name" "$@" >>"$LOG_FILE" 2>&1; then
    success "Installed (Snap): $label"
    return 0
  else
    error "Failed to install (Snap): $label"
    record_failure "snap-${app_name}"
    return 1
  fi
}

# ---------- Flatpak Helpers ----------
# Install flatpak if needed and add the Flathub remote.
ensure_flatpak_flathub() {
  if ! command_exists flatpak && ! pkg_installed flatpak; then
    info "Installing flatpak..."
    if pkg_install flatpak; then
      success "Installed flatpak"
    else
      error "Failed to install flatpak"
      record_failure "flatpak"
      return 1
    fi
  fi

  if ! sudo flatpak remote-list --system --columns=name 2>/dev/null | grep -Fxq flathub; then
    info "Adding Flathub system remote..."
    if sudo flatpak remote-add --system --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo >>"$LOG_FILE" 2>&1; then
      success "Added Flathub remote"
    else
      error "Failed to add Flathub remote"
      record_failure "flathub-remote"
      return 1
    fi
  else
    success "Flathub remote already configured"
  fi
}

# True if a Flatpak app id is installed.
flatpak_app_installed() {
  local app_id="$1"
  sudo flatpak info --system "$app_id" >/dev/null 2>&1
}

# Install a Flatpak app id from Flathub (system-wide) and log the result.
install_flatpak_app() {
  local app_id="$1"
  local label="$2"

  if flatpak_app_installed "$app_id"; then
    success "Already installed (Flatpak): $label"
    return 0
  fi

  info "Installing Flatpak app: $label"
  if sudo flatpak install --system -y flathub "$app_id" >>"$LOG_FILE" 2>&1; then
    success "Installed (Flatpak): $label"
    return 0
  else
    error "Failed to install (Flatpak): $label"
    record_failure "$app_id"
    return 1
  fi
}

# ---------- Vendor Repo Helpers ----------
# Add the 1Password apt repo and signing key.
setup_1password_repo() {
  local repo_file="/etc/apt/sources.list.d/1password.list"
  local key_file="/usr/share/keyrings/1password-archive-keyring.gpg"

  if [[ -f "$repo_file" ]] && [[ -f "$key_file" ]]; then
    success "1Password repository already configured"
    return 0
  fi

  if ws_install_apt_key 1password-key "$key_file"; then
    :
  else
    error "Failed to install 1Password signing key"
    record_failure "1password-repo"
    return 1
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write $repo_file and refresh package lists"
    return 0
  fi

  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/$(dpkg --print-architecture) stable main" | \
    sudo tee "$repo_file" >/dev/null

  if pkg_update; then
    success "1Password repository configured"
  else
    warn "1Password repository configured, but package refresh reported errors"
  fi
}

# Install Brave using Brave's own install script. (Hardening candidate: it
# is a curl-pipe-to-bash.)
install_brave_official() {
  local keyring="/usr/share/keyrings/brave-browser-archive-keyring.gpg"
  local sources="/etc/apt/sources.list.d/brave-browser-release.sources"

  if command_exists brave-browser || pkg_installed brave-browser; then
    success "Brave Browser is already installed"
    return 0
  fi

  info "Installing Brave Browser from Brave's apt repository..."

  if ! ws_install_apt_key brave-key "$keyring"; then
    error "Failed to install Brave signing key"
    record_failure "brave-browser"
    return 1
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write $sources, refresh package lists and install brave-browser"
    return 0
  fi

  # Skip writing our own file if any Brave repo definition already exists.
  if ! compgen -G "/etc/apt/sources.list.d/brave-browser-release.*" >/dev/null; then
    if ! sudo tee "$sources" >/dev/null <<EOF_BRAVE
Types: deb
URIs: https://brave-browser-apt-release.s3.brave.com/
Suites: stable
Components: main
Signed-By: $keyring
EOF_BRAVE
    then
      error "Could not write $sources"
      record_failure "brave-browser"
      return 1
    fi
  fi

  if ! pkg_update; then
    warn "Package refresh reported errors after adding the Brave repository"
  fi

  if pkg_install brave-browser; then
    success "Brave Browser installed"
    return 0
  else
    error "Failed to install Brave Browser"
    record_failure "brave-browser"
    return 1
  fi
}

# fastfetch: apt if the distro has it (Debian 13, Ubuntu 24.10+); LMDE 6 and
# Zorin 17 do not, so fall back to the project's own amd64 .deb from GitHub. The
# download must match the SHA-256 GitHub publishes for the asset (lib/87).
install_fastfetch() {
  local cand staged

  if command_exists fastfetch || pkg_installed fastfetch; then
    success "Already installed: fastfetch"
    return 0
  fi

  cand="$(apt-cache policy fastfetch 2>/dev/null | awk '/Candidate:/ {print $2; exit}')"
  if [[ -n "$cand" && "$cand" != "(none)" ]]; then
    if pkg_install fastfetch; then
      success "Installed: fastfetch ($cand)"
      return 0
    fi
    warn "apt could not install fastfetch; trying the GitHub package"
  fi

  if [[ "${ARCH:-}" != "amd64" ]]; then
    warn "fastfetch is not in this distro's repositories and the GitHub fallback is amd64 only"
    record_optional_failure "fastfetch"
    return 1
  fi

  info "fastfetch is not in the distro repositories; using the project's GitHub release..."
  if ! ws_fetch_github_release fastfetch-deb fastfetch-cli/fastfetch 'fastfetch-linux-amd64\.deb$'; then
    record_optional_failure "fastfetch"
    return 1
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would install the verified fastfetch package with dpkg"
    return 0
  fi
  if ! ws_stage_for_root "$WS_FETCHED_FILE"; then
    record_optional_failure "fastfetch"
    return 1
  fi
  staged="$WS_STAGED_FILE"

  if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
    success "Installed fastfetch ${WS_GH_TAG:-}"
    return 0
  fi
  warn "dpkg reported dependency issues for fastfetch, attempting repair..."
  pkg_fix_broken
  if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
    success "Installed fastfetch ${WS_GH_TAG:-} after dependency repair"
    return 0
  fi
  warn "fastfetch package install failed; see $LOG_FILE"
  record_optional_failure "fastfetch"
  return 1
}

# A small tmux configuration. Written only when ~/.tmux.conf does not exist, so an
# existing configuration is never touched.
write_default_tmux_conf() {
  local target="${STARTING_HOME}/.tmux.conf"

  if ! command_exists tmux && ! $DRY_RUN; then
    return 0
  fi
  if [[ -e "$target" ]]; then
    info "Keeping your existing $target"
    return 0
  fi

  write_user_template "$target" <<'TMUX_CONF_EOF'
# Written by the workstation setup script because no ~/.tmux.conf existed.
# Edit freely: the script never overwrites an existing file.
set -g mouse on
set -g history-limit 50000
set -g default-terminal "screen-256color"
set -ga terminal-overrides ",*256col*:Tc"
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
set -sg escape-time 10
set -g focus-events on

# prefix + r reloads this file; prefix + | and prefix + - split in the current directory
bind r source-file ~/.tmux.conf \; display "tmux.conf reloaded"
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
TMUX_CONF_EOF
}

# Serial console access (Cisco console cables, USB-serial adapters) needs the dialout
# group. Takes effect at the next login.
ensure_dialout_membership() {
  local user="${STARTING_USER:-}"

  [[ -n "$user" && "$user" != "root" ]] || return 0
  if ! pkg_installed picocom && ! pkg_installed minicom; then
    return 0
  fi
  if id -nG "$user" 2>/dev/null | tr ' ' '\n' | grep -qx dialout; then
    info "$user is already in the dialout group"
    return 0
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would add $user to the dialout group (serial console access)"
    return 0
  fi
  if sudo usermod -aG dialout "$user" >>"$LOG_FILE" 2>&1; then
    success "Added $user to the dialout group (log out and back in for it to apply)"
  else
    warn "Could not add $user to the dialout group; serial consoles will need sudo"
    record_optional_failure "dialout-group"
  fi
}

# Shell history: the defaults (bash 1000/2000 lines, Oh-My-Zsh 10000 saved) cut off
# older commands, and with several terminals open the last one to close can overwrite
# the others' entries. The block is appended once (marker line), after any existing
# settings, so it wins; edit it in place afterwards, it is never touched again.
# ~/.zshrc is only handled when it exists (Section 8 creates it and calls this again).
configure_shell_history() {
  local bashrc="${STARTING_HOME}/.bashrc" zshrc="${STARTING_HOME}/.zshrc"

  append_block_if_missing "$bashrc" "# >>> workstation-setup: shell history >>>" <<'BASH_HIST_EOF'

# >>> workstation-setup: shell history >>>
# Keep a long history, write every command immediately and share it between terminals.
HISTSIZE=100000
HISTFILESIZE=200000
HISTCONTROL=ignoreboth          # skip duplicates and commands that start with a space
HISTTIMEFORMAT='%F %T  '        # 'history' shows the date and time of each command
shopt -s histappend             # append to ~/.bash_history instead of overwriting it
case ";${PROMPT_COMMAND:-};" in
  *";history -a;"*) ;;
  *) PROMPT_COMMAND="history -a${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
esac
# <<< workstation-setup: shell history <<<
BASH_HIST_EOF

  if [[ -f "$zshrc" ]]; then
    append_block_if_missing "$zshrc" "# >>> workstation-setup: shell history >>>" <<'ZSH_HIST_EOF'

# >>> workstation-setup: shell history >>>
# Keep a long history, write every command immediately and share it between terminals.
HISTFILE="$HOME/.zsh_history"
HISTSIZE=1000000
SAVEHIST=1000000
setopt EXTENDED_HISTORY         # store the time of each command
setopt SHARE_HISTORY            # share history between terminals as you type
setopt HIST_IGNORE_SPACE        # commands starting with a space are not saved
# Plain zsh's 'history' prints only the last 16 lines; Oh-My-Zsh already lists them all.
(( $+aliases[history] )) || alias history='fc -il 1'
# <<< workstation-setup: shell history <<<
ZSH_HIST_EOF
  else
    info "No ~/.zshrc yet; the zsh history settings are added when Section 8 creates it"
  fi
}

#### >>>>>>>> module: lib/94-docker-helpers.sh
# shellcheck shell=bash
# ============================================================================
# lib/94-docker-helpers.sh - Docker helper functions
# ============================================================================
#
# Small helpers for the Docker-based sections (26 and friends): find a free
# port, write a compose.yml, and run docker / docker compose directly or
# through sudo when the user is not yet in the docker group.
#
# FUNCTIONS
#
#   find_available_port - Return the first TCP port in a range that nothing
#       is listening on.
#   write_compose_stack - Create <dir>/compose.yml from stdin using
#       write_user_template.
#   docker_compose_cmd - Run "docker compose" directly, or through sudo when
#       the user is not yet in the docker group.
#   docker_cmd - Run "docker" directly, or through sudo when needed.
#   warn_if_docker_group_not_active - Warn that group membership needs a
#       re-login before docker works without sudo.
#
# Used by: sections/26-docker-stack-installer.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Return the first TCP port in a range that nothing is listening on.
find_available_port() {
  local start="${1:-3000}"
  local end="${2:-3999}"
  local port
  for ((port=start; port<=end; port++)); do
    if ! ss -ltn 2>/dev/null | awk '{print $4}' | grep -Eq "(^|:)${port}$"; then
      echo "$port"
      return 0
    fi
  done
  return 1
}

# Create <dir>/compose.yml from stdin using write_user_template.
write_compose_stack() {
  local stack_dir="$1"
  local file="$stack_dir/compose.yml"
  run_as_user mkdir -p "$stack_dir" >>"$LOG_FILE" 2>&1 || true
  write_user_template "$file"
}

# Run "docker compose" directly, or through sudo when the user is not yet in
# the docker group.
docker_compose_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker compose "$@"
  else
    sudo docker compose "$@"
  fi
}

# Run "docker" directly, or through sudo when needed.
docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

# Warn that group membership needs a re-login before docker works without
# sudo.
warn_if_docker_group_not_active() {
  if ! docker ps >/dev/null 2>&1; then
    warn "${STARTING_USER} cannot currently access Docker without sudo. Section 26 will use sudo for Docker commands."
    warn "If you recently ran 'sudo usermod -aG docker ${STARTING_USER}', fully log out/in or reboot before using Docker without sudo."
  fi
}

#### >>>>>>>> module: sections/00-preflight.sh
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

#### >>>>>>>> module: sections/01-system-update.sh
# shellcheck shell=bash
# ============================================================================
# sections/01-system-update.sh - Section 1 - System Update & Upgrade
# ============================================================================
#
# Menu category : Base System Setup (core)
# Menu number   : 1   (legacy section ID 1)
# Entry point   : section_1_system_update()   registered in SECTION_FUNCS[1]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, devops, network, media, full
#
# WHAT IT DOES
#
# Full system update: apt update + full-upgrade (through nala when
# installed, otherwise apt-get).
#
# Also writes two apt tuning files: /etc/apt/apt.conf.d/99releaseinfo (allow
# release-info changes) and 99force-ipv4 (force IPv4, which fixes flaky IPv6
# mirrors). Recovers a half-configured dpkg first and, if the upgrade fails,
# tries grub-pc recovery and retries (see lib/86-grub-recovery.sh).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 1 ----------
section_1_system_update() {
  show_section_header "Section 1 - System Update & Upgrade"

  if ! sudo_run "Create /etc/apt/apt.conf.d" mkdir -p /etc/apt/apt.conf.d; then
    record_failure "apt-conf-dir"
    return 1
  fi

  preseed_noninteractive_apt
  preseed_grub_pc || true

  backup_file /etc/apt/apt.conf.d/99releaseinfo || true
  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would write /etc/apt/apt.conf.d/99releaseinfo"
  else
    info "Allow apt release info version changes"
    if printf '%s\n' 'Acquire::AllowReleaseInfoChange "true";' | sudo tee /etc/apt/apt.conf.d/99releaseinfo >/dev/null 2>>"$LOG_FILE"; then
      success "Allow apt release info version changes"
    else
      error "Allow apt release info version changes"
      return 1
    fi
  fi

  info "Recovering package manager state if needed..."
  wait_for_apt_lock || return 1
  sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a >>"$LOG_FILE" 2>&1 || true

  wait_for_apt_lock || return 1
  sudo DEBIAN_FRONTEND=noninteractive apt-get --fix-broken install -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold >>"$LOG_FILE" 2>&1 || true

  info "Forcing APT to use IPv4 for better repo reliability..."
  backup_file /etc/apt/apt.conf.d/99force-ipv4 || true
  if $DRY_RUN; then
    info "[DRY-RUN] Would write /etc/apt/apt.conf.d/99force-ipv4"
  else
    echo 'Acquire::ForceIPv4 "true";' | sudo tee /etc/apt/apt.conf.d/99force-ipv4 >/dev/null
  fi

  sudo_run_live "Update apt package lists (allow release info version change)" apt-get update -o Acquire::AllowReleaseInfoChange::Version=true || return 1

  if ! sudo_run_live "Run apt full-upgrade" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
    warn "apt full-upgrade failed. Checking whether grub-pc needs recovery..."
    if recover_grub_pc_if_needed && sudo_run_live "Retry apt full-upgrade after grub-pc recovery" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
      success "apt full-upgrade succeeded after grub-pc recovery"
    else
      error "Run apt full-upgrade"
      record_failure "section1-full-upgrade"
      return 1
    fi
  fi

  if ! command_exists nala; then
    sudo_run_live "Install nala" apt-get install -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold nala || return 1
  else
    success "nala is already installed"
  fi

  if command_exists nala; then
    sudo_run_live "Update package lists with nala" nala update || return 1
    if ! sudo_run_live "Upgrade packages with nala" nala upgrade -y; then
      warn "nala upgrade failed. Attempting grub-pc recovery and apt-based retry..."
      if recover_grub_pc_if_needed && sudo_run_live "Retry upgrade with apt-get after grub-pc recovery" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
        success "Upgrade completed after grub-pc recovery"
      else
        return 1
      fi
    fi
  else
    sudo_run_live "Update package lists with apt-get" apt-get update || return 1
    sudo_run_live "Upgrade packages with apt-get" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade || return 1
  fi
}

#### >>>>>>>> module: sections/02-core-and-vendor-apps.sh
# shellcheck shell=bash
# ============================================================================
# sections/02-core-and-vendor-apps.sh - Section 2 - Core Packages and Vendor Apps
# ============================================================================
#
# Menu category : Base System Setup (core)
# Menu number   : 2   (legacy section ID 2)
# Entry point   : section_2_core_and_vendor_apps()   registered in SECTION_FUNCS[2]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, full
#
# WHAT IT DOES
#
# Installs the base package set from the distro repos (curl, ffmpeg, gimp,
# git, htop/btop, ncdu, neovim, nfs-common, ripgrep, shellcheck, tmux, zsh,
# ufw/gufw, timeshift, flatpak, okular, pdfarranger, remmina, fonts...) plus
# an optional list: shell extras (fzf, zoxide, eza, git-delta, duf), network and
# console tools (picocom/minicom, PuTTY, ipcalc, fping, ngrep), homelab and hardware tools
# (ipmitool, virt-viewer, smbclient, sshfs, rclone, nvme-cli, inxi, iotop, nethogs)
# and desktop apps (GParted, Meld, Flameshot). Optional means a package missing from
# an older distro is reported at the end, not treated as a failure.
#
# Also: fastfetch (apt, or a verified GitHub .deb where the distro lacks it), a small
# ~/.tmux.conf written only if you have none, bigger shell history settings
# (~/.bashrc, and ~/.zshrc if present), and dialout group membership for
# serial consoles when picocom/minicom is installed.
#
# Then the vendor apps: 1Password (its own apt repo, lib/92) and Brave
# (Brave's apt repository, lib/92), and enables selected services. Uses
# install-style summaries: installed / skipped / failed.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 2 ----------
section_2_core_and_vendor_apps() {
  show_section_header "Section 2 - Core Packages and Vendor Apps"

  detect_os

  local apt_packages=(
    autofs
    curl
    ffmpeg
    ffmpegthumbnailer
    filezilla
    fonts-font-awesome
    fonts-noto-color-emoji
    gimp
    git
    gnome-font-viewer
    gnome-tweaks
    gufw
    htop
    btop
    ncdu
    neovim
    nfs-common
    "$JAVA_PKG"
    p7zip-full
    remmina
    remmina-plugin-rdp
    ripgrep
    shellcheck
    tmux
    tree
    xdotool
    zsh
    unzip
    ufw
    dconf-cli
    dbus-x11
    ca-certificates
    gnupg
    xdg-utils
    flatpak
    timeshift
    okular
    pdfarranger
  )

  local optional_packages=(
    numix-icon-theme
    preload
    tealdeer
    tlp
    tlp-rdw
    transmission
    fd-find
    bat
    vlc
    unrar
    kodi
    notepadqq
    zsh-autosuggestions
    zsh-syntax-highlighting
    # shell quality of life
    fzf
    zoxide
    eza
    git-delta
    bash-completion
    pv
    duf
    # network and console work
    picocom
    minicom
    putty
    putty-tools
    ipcalc
    sipcalc
    fping
    ngrep
    # homelab and hardware
    ipmitool
    virt-viewer
    smbclient
    sshfs
    rclone
    nvme-cli
    inxi
    iotop
    nethogs
    # desktop (apt, not Flatpak: GParted needs real root access)
    gparted
    meld
    flameshot
  )

  local installed_now=()
  local skipped=()
  local failed=()
  local optional_failed=()

  if pkg_update; then
    success "Package lists refreshed."
  else
    warn "Package update returned errors; some installs may fail."
  fi

  setup_1password_repo || true

  local pkg

  info "Installing core packages..."
  for pkg in "${apt_packages[@]}"; do
    if pkg_installed "$pkg"; then
      success "Already installed: $pkg"
      skipped+=("$pkg")
      continue
    fi

    info "Installing package: $pkg"
    if pkg_install "$pkg"; then
      success "Installed: $pkg"
      installed_now+=("$pkg")
    else
      warn "Failed to install: $pkg"
      failed+=("$pkg")
      record_failure "$pkg"
    fi
  done

  info "Installing optional packages..."
  for pkg in "${optional_packages[@]}"; do
    if pkg_installed "$pkg"; then
      success "Already installed: $pkg"
      skipped+=("$pkg")
      continue
    fi

    info "Installing optional package: $pkg"
    if pkg_install "$pkg"; then
      success "Installed: $pkg"
      installed_now+=("$pkg")
    else
      warn "Optional package not installed: $pkg"
      optional_failed+=("$pkg")
      record_optional_failure "$pkg"
    fi
  done

  # fastfetch (apt, or the verified GitHub package on distros that lack it)
  if install_fastfetch; then
    installed_now+=("fastfetch")
  else
    optional_failed+=("fastfetch")
  fi

  write_default_tmux_conf || true
  configure_shell_history || true
  ensure_dialout_membership || true

  if command_exists systemctl && pkg_installed tlp; then
    sudo systemctl enable --now tlp >>"$LOG_FILE" 2>&1 || true
  fi

  if pkg_installed 1password; then
    success "Already installed: 1password"
    skipped+=("1password")
  else
    info "Installing package: 1password"
    if pkg_install 1password; then
      success "Installed: 1password"
      installed_now+=("1password")
    else
      warn "Failed to install 1password"
      failed+=("1password")
      record_failure "1password"
    fi
  fi

  if install_brave_official; then
    installed_now+=("brave-browser")
  else
    failed+=("brave-browser")
  fi

  echo
  info "Section 2 summary:"
  echo "  Installed now     : ${#installed_now[@]}"
  echo "  Already there     : ${#skipped[@]}"
  echo "  Core failed       : ${#failed[@]}"
  echo "  Optional failed   : ${#optional_failed[@]}"
  section_result_summary "Section 2" "${#failed[@]}" "${#optional_failed[@]}" "${#skipped[@]}"

  if ((${#failed[@]} > 0)); then
    warn "Core package failures: ${failed[*]}"
  fi

  if ((${#optional_failed[@]} > 0)); then
    warn "Optional package failures: ${optional_failed[*]}"
  fi

  return 0
}

#### >>>>>>>> module: sections/03-flatpak-apps.sh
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

#### >>>>>>>> module: sections/04-docker-repo.sh
# shellcheck shell=bash
# ============================================================================
# sections/04-docker-repo.sh - Section 4 - Docker Repo Setup / Validation
# ============================================================================
#
# Menu category : Base System Setup (core)
# Menu number   : 4   (legacy section ID 4)
# Entry point   : section_4_docker_repo()   registered in SECTION_FUNCS[4]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : power, devops, media, full
#
# WHAT IT DOES
#
# Sets up Docker Engine from Docker's official apt repo for the detected
# distro (DOCKER_DISTRO:APT_CODENAME). Removes conflicting distro packages,
# writes /etc/apt/sources.list.d/docker.sources, disables a legacy
# docker.list, checks that docker-ce is visible, warns if the codename may
# not be published yet.
#
# Optionally installs the Docker packages and adds the user to the docker
# group (needs a log out/in to take effect).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: docker-key-debian / docker-key-ubuntu (pinned fingerprint).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 4 ----------
section_4_docker_repo() {
  show_section_header "Section 4 - Docker Repo Setup / Validation"

  detect_os

  if [[ -z "$APT_CODENAME" ]]; then
    error "Could not determine package codename."
    record_failure "docker-codename"
    return 1
  fi

  if [[ "$ARCH" != "amd64" && "$ARCH" != "arm64" && "$ARCH" != "armhf" && "$ARCH" != "ppc64el" ]]; then
    warn "Architecture $ARCH may not be supported by Docker's official packages."
  fi

  sudo_run_live "Install Docker repo prerequisites" apt-get install -y ca-certificates curl gnupg

  local conflicting=(docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc)
  local pkg
  for pkg in "${conflicting[@]}"; do
    if pkg_installed "$pkg"; then
      warn "Removing conflicting package: $pkg"
      sudo apt-get remove -y "$pkg" >>"$LOG_FILE" 2>&1 || true
    fi
  done

  if ! sudo_run "Create /etc/apt/keyrings" install -m 0755 -d /etc/apt/keyrings; then
    record_failure "docker-keyring-dir"
    return 1
  fi

  local docker_gpg="/etc/apt/keyrings/docker.asc"
  local docker_uri
  if [[ "$DOCKER_DISTRO" == "ubuntu" ]]; then
    docker_uri="https://download.docker.com/linux/ubuntu"
  else
    docker_uri="https://download.docker.com/linux/debian"
  fi

  # Key is downloaded over HTTPS, checked against the fingerprint pinned in
  # downloads.conf (docker-key-debian / docker-key-ubuntu) and installed
  # root:root 0644 by ws_install_apt_key (lib/87-secure-downloads.sh).
  if ! ws_install_apt_key "docker-key-${DOCKER_DISTRO}" "$docker_gpg"; then
    error "Docker GPG key could not be verified/installed. Repo setup cannot continue."
    record_failure "docker-gpg-download"
    return 1
  fi

  info "Writing Docker repo source for ${DOCKER_DISTRO}:${APT_CODENAME}"
  backup_file /etc/apt/sources.list.d/docker.sources || true
  if $DRY_RUN; then
    info "[DRY-RUN] Would write /etc/apt/sources.list.d/docker.sources"
  else
    sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: ${docker_uri}
Suites: ${APT_CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: ${docker_gpg}
EOF
  fi

  if [[ -f /etc/apt/sources.list.d/docker.list ]]; then
    sudo mv /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.list.disabled >>"$LOG_FILE" 2>&1 || true
    warn "Disabled legacy docker.list to avoid duplicate/conflicting entries."
  fi

  if ! sudo_run_live "Update package lists after Docker repo setup" apt-get update; then
    error "Docker repository metadata update failed."
    record_failure "docker-repo-update"
    return 1
  fi

  info "Docker repo file:"
  sudo cat /etc/apt/sources.list.d/docker.sources | tee -a "$LOG_FILE"

  info "Checking docker-ce package visibility..."
  local docker_madison docker_candidate
  docker_madison="$(apt-cache madison docker-ce 2>&1)"
  docker_candidate="$(apt-cache policy docker-ce 2>/dev/null | awk '/Candidate:/ {print $2; exit}')"
  echo "$docker_madison" | tee -a "$LOG_FILE"
  echo "Candidate: ${docker_candidate:-<none>}" | tee -a "$LOG_FILE"

  if [[ -n "$docker_madison" && -n "$docker_candidate" && "$docker_candidate" != "(none)" ]]; then
    success "docker-ce package is visible from configured repositories."
  else
    error "docker-ce package is still not visible after repo setup."
    warn "Detected Docker repo target: ${DOCKER_DISTRO}:${APT_CODENAME}. This codename may not be published by Docker yet."
    record_failure "docker-package-visible"
    return 1
  fi


  if confirm "Install Docker Engine packages now?" "N"; then
    if sudo_run_live "Install Docker Engine packages" \
      apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; then

      sudo systemctl enable --now docker >>"$LOG_FILE" 2>&1 || true
      success "Docker service enabled/started (if supported)."

      if confirm "Add ${STARTING_USER} to the docker group?" "Y"; then
        sudo groupadd docker >>"$LOG_FILE" 2>&1 || true
        sudo usermod -aG docker "$STARTING_USER" >>"$LOG_FILE" 2>&1 || true
        warn "You may need to log out and back in for docker group membership to apply."
      fi

      if [[ -d "${STARTING_HOME}/.docker" ]]; then
        sudo chown "$STARTING_USER":"$STARTING_USER" "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
        sudo chmod g+rwx "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
      fi
    else
      error "Docker package installation failed."
      record_failure "docker-engine"
      return 1
    fi
  else
    warn "Skipped Docker package installation. Repo is configured."
  fi
}

#### >>>>>>>> module: sections/05-fonts.sh
# shellcheck shell=bash
# ============================================================================
# sections/05-fonts.sh - Section 5 - Fonts Installation
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 5   (legacy section ID 5)
# Entry point   : section_5_install_fonts()   registered in SECTION_FUNCS[5]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Installs fonts: pre-accepts the Microsoft core-fonts EULA and installs
# ttf-mscorefonts-installer, then downloads and installs the Meslo Nerd Font
# (needed by Powerlevel10k). May need contrib/multiverse repos enabled.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: meslo-font (floating URL: review and approve once).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 5 ----------
section_5_install_fonts() {
  show_section_header "Section 5 - Fonts Installation"

  local zip_file="(downloaded archive)"   # real path is set by ws_fetch_verified
  local fonts_dir="/usr/local/share/fonts/MesloLGNerdFont"

  info "Pre-accepting Microsoft core fonts EULA for automated install..."
  if command_exists debconf-set-selections; then
    echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | sudo debconf-set-selections
    echo "ttf-mscorefonts-installer msttcorefonts/present-mscorefonts-eula note" | sudo debconf-set-selections
  fi

  if pkg_installed ttf-mscorefonts-installer; then
    success "Already installed: ttf-mscorefonts-installer"
  else
    info "Installing Microsoft core fonts..."
    if sudo DEBIAN_FRONTEND=noninteractive apt-get install -y ttf-mscorefonts-installer 2>&1 | tee -a "$LOG_FILE"; then
      success "Installed: ttf-mscorefonts-installer"
    else
      warn "Failed to install ttf-mscorefonts-installer. On some systems this requires contrib/multiverse repositories."
      record_failure "ttf-mscorefonts-installer"
    fi
  fi

  info "Installing Meslo Nerd Font..."
  # The URL lives in downloads.conf (id: meslo-font). It is a floating "latest"
  # URL, so it cannot be pinned: you review/approve the SHA-256 once, and a later
  # change is flagged. The archive is then handed to root via a root-owned copy.
  if ! ws_fetch_verified meslo-font; then
    record_failure "Meslo Nerd Font"
    return 1
  fi
  if [[ -n "$WS_FETCHED_FILE" ]]; then
    ws_stage_for_root "$WS_FETCHED_FILE" || {
      record_failure "Meslo Nerd Font"
      return 1
    }
    zip_file="$WS_STAGED_FILE"
  fi
  sudo_run "Create Meslo font directory" mkdir -p "$fonts_dir"
  sudo_run "Extract Meslo Nerd Font archive" unzip -o "$zip_file" -d "$fonts_dir"
  sudo_run "Refresh font cache" fc-cache -fv
  success "Fonts installation section completed."
}

#### >>>>>>>> module: sections/06-monospace-font.sh
# shellcheck shell=bash
# ============================================================================
# sections/06-monospace-font.sh - Section 6 - Set Monospace Font
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 6   (legacy section ID 6)
# Entry point   : section_6_set_monospace_font()   registered in SECTION_FUNCS[6]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Finds the installed Meslo font family through fontconfig and sets it as
# the desktop monospace font (gsettings), then prints verification. Run
# Section 5 first. A terminal profile can override the system font - the
# section reminds you to check that.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 6 ----------
section_6_set_monospace_font() {
  show_section_header "Section 6 - Set Monospace Font"

  local chosen_font=""
  local fc_meslo=""
  local actual_font=""

  info "Detecting installed Meslo font family..."

  fc_meslo="$(run_as_user fc-list 2>/dev/null | grep -i "Meslo" || true)"

  if [[ -z "$fc_meslo" ]]; then
    warn "Meslo font family was not detected by fontconfig."
    warn "Run Section 5 first, then retry."
    record_failure "meslo-font-detect"
    return 1
  fi

  printf '%s\n' "$fc_meslo" >>"$LOG_FILE"

  if grep -Fqi "MesloLGS Nerd Font Mono" <<< "$fc_meslo"; then
    chosen_font="MesloLGS Nerd Font Mono 14"
  elif grep -Fqi "MesloLGS Nerd Font" <<< "$fc_meslo"; then
    chosen_font="MesloLGS Nerd Font 14"
  else
    chosen_font="$(printf '%s\n' "$fc_meslo" | head -n1 | sed 's/.*: \(.*\):.*/\1/' | awk -F, '{print $1 " 14"}')"
  fi

  info "Using detected monospace font: $chosen_font"

  if ! gsettings_key_exists org.gnome.desktop.interface monospace-font-name; then
    error "GNOME monospace-font-name key is not available"
    record_failure "gnome-monospace-key"
    return 1
  fi

  if ! run_as_user gsettings set org.gnome.desktop.interface monospace-font-name "$chosen_font" >>"$LOG_FILE" 2>&1; then
    error "Could not set org.gnome.desktop.interface::monospace-font-name"
    record_failure "gnome-monospace-font"
    return 1
  fi

  actual_font="$(get_gsetting_if_available org.gnome.desktop.interface monospace-font-name)"

  echo
  info "Verification:"
  echo "  GNOME monospace   : $actual_font"

  echo
  info "Installed Meslo-related fonts detected by fontconfig:"
  printf '%s\n' "$fc_meslo" | tee -a "$LOG_FILE"

  if [[ "$actual_font" == "'$chosen_font'" ]]; then
    success "Verified org.gnome.desktop.interface::monospace-font-name = $chosen_font"
  else
    error "Font setting did not stick. Expected '$chosen_font' but found $actual_font"
    record_failure "gnome-monospace-font-verify"
    warn "Your terminal profile may also have its own font override."
    return 1
  fi

  warn "If your terminal profile overrides the system font, set the terminal profile font manually."
}

#### >>>>>>>> module: sections/07-zsh-default-shell.sh
# shellcheck shell=bash
# ============================================================================
# sections/07-zsh-default-shell.sh - Section 7 - ZSH Default Shell Setup
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 7   (legacy section ID 7)
# Entry point   : section_7_zsh_default_shell()   registered in SECTION_FUNCS[7]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Verifies zsh is installed and makes it the login shell for the real user
# (usermod -s). The current session keeps the old shell until you log out/in
# or run "exec zsh -l".
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 7 ----------
section_7_zsh_default_shell() {
  show_section_header "Section 7 - ZSH Setup"

  if ! command_exists zsh; then
    if pkg_install zsh; then
      success "Installed zsh"
    else
      error "Failed to install zsh"
      record_failure "zsh"
      return 1
    fi
  fi

  info "Detected zsh version:"
  zsh --version | tee -a "$LOG_FILE"

  local zsh_path current_shell
  zsh_path="$(command -v zsh)"
  current_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"

  if [[ "$current_shell" == "$zsh_path" ]]; then
    success "Default shell is already zsh for $STARTING_USER."
  else
    info "Changing default shell for $STARTING_USER to $zsh_path using usermod -s"
    if sudo usermod -s "$zsh_path" "$STARTING_USER" >>"$LOG_FILE" 2>&1; then
      local updated_shell
      updated_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"
      if [[ "$updated_shell" == "$zsh_path" ]]; then
        success "Default login shell updated successfully to $zsh_path for $STARTING_USER."
      else
        error "usermod completed, but verification failed. Expected $zsh_path and found ${updated_shell:-<unknown>}."
        record_failure "usermod-zsh-verify"
        return 1
      fi
    else
      error "Failed to change default shell with usermod -s. Try manually: sudo usermod -s $zsh_path $STARTING_USER"
      record_failure "usermod-zsh"
      return 1
    fi
  fi

  local session_shell login_shell
  session_shell="$(run_as_user printenv SHELL 2>/dev/null || true)"
  login_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"

  info "Current shell (this session): ${session_shell:-<unknown>}"
  info "Login shell (system): ${login_shell:-<unknown>}"

  if [[ -n "$session_shell" && "$session_shell" != "$login_shell" ]]; then
    warn "Current session is still using the old shell. Log out and back in or run: exec zsh -l"
  fi

  warn "If your terminal profile runs a custom command, set it to: /usr/bin/zsh -l"
}

#### >>>>>>>> module: sections/08-oh-my-zsh-p10k.sh
# shellcheck shell=bash
# ============================================================================
# sections/08-oh-my-zsh-p10k.sh - Section 8 - Oh-My-Zsh + Powerlevel10k + Plugins
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 8   (legacy section ID 8)
# Entry point   : section_8_oh_my_zsh_and_plugins()   registered in SECTION_FUNCS[8]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Installs Oh-My-Zsh unattended, the Powerlevel10k theme and plugins (including the
# bundled fzf and zoxide plugins, added when those programs are installed; the
# theme and third-party plugins are pinned git checkouts, see downloads.conf), and
# optionally launches the
# Powerlevel10k configuration wizard (which does not always start cleanly in
# scripted installs, so manual steps are printed).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: ohmyzsh-installer (floating URL: review and approve once).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 8 ----------
section_8_oh_my_zsh_and_plugins() {
  show_section_header "Section 8 - Oh-My-Zsh, Powerlevel10k, and Plugins"

  local omz_dir="${STARTING_HOME}/.oh-my-zsh"
  local zsh_custom="${omz_dir}/custom"
  local zshrc="${STARTING_HOME}/.zshrc"
  local p10k_file="${STARTING_HOME}/.p10k.zsh"

  if [[ ! -d "$omz_dir" ]]; then
    info "Installing Oh-My-Zsh unattended..."
    # Installer script comes from downloads.conf (id: ohmyzsh-installer); you see
    # its SHA-256 and approve it once instead of piping it straight into a shell.
    if ! ws_fetch_verified ohmyzsh-installer; then
      error "Oh-My-Zsh installer was not approved/verified"
      record_failure "oh-my-zsh"
      return 1
    fi
    if $DRY_RUN; then
      info "[DRY-RUN] Would run the verified Oh-My-Zsh installer as ${STARTING_USER}"
    else
      run_as_user env RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh "$WS_FETCHED_FILE" \
        >>"$LOG_FILE" 2>&1 \
        && success "Installed Oh-My-Zsh" \
        || {
          error "Oh-My-Zsh installation failed"
          record_failure "oh-my-zsh"
          return 1
        }
    fi
  else
    success "Oh-My-Zsh is already installed"
  fi

  # Theme/plugin repositories: pinned tags from downloads.conf (ws_git_checkout).
  ensure_dir "${zsh_custom}/themes"
  ensure_dir "${zsh_custom}/plugins"

  ws_git_checkout p10k-repo \
    "${zsh_custom}/themes/powerlevel10k"

  ws_git_checkout zsh-autosuggestions-repo \
    "${zsh_custom}/plugins/zsh-autosuggestions"

  ws_git_checkout zsh-syntax-highlighting-repo \
    "${zsh_custom}/plugins/zsh-syntax-highlighting"

  ws_git_checkout fast-syntax-highlighting-repo \
    "${zsh_custom}/plugins/fast-syntax-highlighting"


  touch "$zshrc"
  fix_user_file_ownership "$zshrc"

  replace_or_append "$zshrc" '^export ZSH=.*' 'export ZSH="$HOME/.oh-my-zsh"'
  replace_or_append "$zshrc" '^ZSH_THEME=.*' 'ZSH_THEME="powerlevel10k/powerlevel10k"'
  # fzf (key bindings: Ctrl-T files, Alt-C directories, Ctrl-R history) and zoxide
  # (the "z" command) are Oh-My-Zsh's bundled plugins. They only work when the
  # programs exist, so install them if missing and add each plugin only when its
  # program is present (otherwise the plugin prints a warning at every shell start).
  local plugin_list="git" extra_pkg
  for extra_pkg in fzf zoxide; do
    if ! command_exists "$extra_pkg" && ! pkg_installed "$extra_pkg"; then
      pkg_install "$extra_pkg" || warn "Could not install $extra_pkg; its zsh plugin will be skipped"
    fi
    if $DRY_RUN || command_exists "$extra_pkg" || pkg_installed "$extra_pkg"; then
      plugin_list+=" $extra_pkg"
    fi
  done
  plugin_list+=" zsh-autosuggestions zsh-syntax-highlighting fast-syntax-highlighting"
  replace_or_append "$zshrc" '^plugins=\(.*\)' "plugins=(${plugin_list})"
  replace_or_append "$zshrc" '^source \$ZSH/oh-my-zsh\.sh$' 'source $ZSH/oh-my-zsh.sh'

  append_if_missing "$zshrc" ''
  append_if_missing "$zshrc" '# Added by workstation setup script'
  append_if_missing "$zshrc" '[[ -r "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"'

  # History settings (also added by Section 2 for bash; zsh needs the file to exist)
  configure_shell_history || true
  append_if_missing "$zshrc" 'command -v batcat >/dev/null 2>&1 && alias bat=batcat'
  append_if_missing "$zshrc" 'command -v fdfind >/dev/null 2>&1 && alias fd=fdfind'

  success "Updated .zshrc"

  if [[ -f "$p10k_file" ]]; then
    success "Powerlevel10k config already exists: $p10k_file"
  else
    warn "Powerlevel10k config file does not exist yet: $p10k_file"
    warn "The wizard does not always auto-start in unattended/scripted installs."

    if $DRY_RUN; then
      info "[DRY-RUN] Would offer to launch the Powerlevel10k configuration wizard"
    elif $NON_INTERACTIVE; then
      info "Skipping the Powerlevel10k wizard in non-interactive mode. Run it later with: p10k configure"
    elif confirm "Launch the Powerlevel10k configuration wizard now?" "Y"; then
      info "Starting Powerlevel10k wizard..."
      warn "If the wizard does not appear cleanly, run: exec zsh -l"
      if run_as_user_shell 'exec zsh -i -c "source ~/.zshrc >/dev/null 2>&1; type p10k >/dev/null 2>&1 && p10k configure"' ; then
        if [[ -f "$p10k_file" ]]; then
          success "Powerlevel10k wizard completed and created $p10k_file"
        else
          warn "Wizard exited, but $p10k_file was not created."
          record_optional_failure "p10k-config"
        fi
      else
        warn "Powerlevel10k wizard did not complete successfully."
        warn "Run these manually in your terminal:"
        echo '  exec zsh -l'
        echo '  p10k configure'
        record_optional_failure "p10k-config"
      fi
    else
      warn "Skipped Powerlevel10k wizard."
      warn "Run these manually later:"
      echo '  exec zsh -l'
      echo '  p10k configure'
    fi
  fi
}

#### >>>>>>>> module: sections/09-date-time-privacy.sh
# shellcheck shell=bash
# ============================================================================
# sections/09-date-time-privacy.sh - Section 9 - Date/Time and Privacy Preferences
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 9   (legacy section ID 9)
# Entry point   : section_9_date_time()   registered in SECTION_FUNCS[9]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Applies date/time and privacy preferences through gsettings on
# Cinnamon/GNOME. It discovers which schema keys exist and only applies
# those that are valid and writable. Optionally disables "remember recently
# accessed files" and clears the recent-files history
# (~/.local/share/recently-used.xbel).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 9 ----------
section_9_date_time() {
  show_section_header "Section 9 - Date/Time and Privacy Preferences"

  info "Discovering supported Cinnamon/GNOME date, time, and privacy settings..."
  info "Only valid and writable keys will be applied."

  local settings=(
    "org.cinnamon.desktop.interface|clock-use-24h|true"
    "org.cinnamon.desktop.interface|clock-show-date|true"
    "org.cinnamon.desktop.calendar|first-day-of-week|'sunday'"
    "org.gnome.desktop.interface|clock-format|'24h'"
    "org.gnome.desktop.interface|clock-show-date|true"
  )

  local entry schema key value
  local applied_count=0
  local skipped_count=0
  local privacy_applied=0
  local privacy_skipped=0

  for entry in "${settings[@]}"; do
    IFS='|' read -r schema key value <<< "$entry"

    if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
      if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
        success "Set $schema::$key to $value"
        ((applied_count++))
      else
        warn "Could not set $schema::$key"
      fi
    else
      info "Skipping unsupported or non-writable key: $schema::$key"
      ((skipped_count++))
    fi
  done

  echo
  info "Privacy option: disable remembering recently accessed files."
  if confirm "Disable 'Remember recently accessed files' for this user?" "Y"; then
    local privacy_settings=(
      "org.cinnamon.desktop.privacy|remember-recent-files|false"
      "org.gnome.desktop.privacy|remember-recent-files|false"
    )

    for entry in "${privacy_settings[@]}"; do
      IFS='|' read -r schema key value <<< "$entry"

      if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
        if run_as_user gsettings set "$schema" "$key" "$value" >>"$LOG_FILE" 2>&1; then
          success "Set $schema::$key to $value"
          ((privacy_applied++))
        else
          warn "Could not set $schema::$key"
        fi
      else
        info "Skipping unsupported or non-writable privacy key: $schema::$key"
        ((privacy_skipped++))
      fi
    done

    if [[ -f "${STARTING_HOME}/.local/share/recently-used.xbel" ]]; then
      if confirm "Clear the existing recent files history now?" "Y"; then
        if run_as_user truncate -s 0 "${STARTING_HOME}/.local/share/recently-used.xbel" >>"$LOG_FILE" 2>&1; then
          success "Cleared recent files history: ${STARTING_HOME}/.local/share/recently-used.xbel"
        else
          warn "Could not clear ${STARTING_HOME}/.local/share/recently-used.xbel"
          record_failure "recent-files-history-clear"
        fi
      else
        warn "Existing recent files history was left in place. New recent file tracking should still be disabled."
      fi
    else
      info "No existing recent files history file found at ${STARTING_HOME}/.local/share/recently-used.xbel"
    fi
  else
    warn "Leaving 'Remember recently accessed files' unchanged."
  fi

  echo
  info "Verification:"
  echo "  Cinnamon 24h               : $(get_gsetting_if_available org.cinnamon.desktop.interface clock-use-24h)"
  echo "  Cinnamon show date         : $(get_gsetting_if_available org.cinnamon.desktop.interface clock-show-date)"
  echo "  First day of week          : $(get_gsetting_if_available org.cinnamon.desktop.calendar first-day-of-week)"
  echo "  GNOME clock format         : $(get_gsetting_if_available org.gnome.desktop.interface clock-format)"
  echo "  GNOME show date            : $(get_gsetting_if_available org.gnome.desktop.interface clock-show-date)"
  echo "  Cinnamon recent files      : $(get_gsetting_if_available org.cinnamon.desktop.privacy remember-recent-files)"
  echo "  GNOME recent files         : $(get_gsetting_if_available org.gnome.desktop.privacy remember-recent-files)"

  echo
  info "Section 9 summary:"
  echo "  Applied date/time settings : $applied_count"
  echo "  Skipped date/time settings : $skipped_count"
  echo "  Applied privacy settings   : $privacy_applied"
  echo "  Skipped privacy settings   : $privacy_skipped"

  success "Date/time and privacy preferences section completed."
}

#### >>>>>>>> module: sections/10-firewall-ufw.sh
# shellcheck shell=bash
# ============================================================================
# sections/10-firewall-ufw.sh - Section 10 - Firewall (UFW)
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 18   (legacy section ID 10)
# Entry point   : section_10_firewall()   registered in SECTION_FUNCS[10]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, network, privacy, full
#
# WHAT IT DOES
#
# Enables UFW and prints its verbose status. Because Docker publishes ports
# around UFW, it can also write a conservative /etc/docker/daemon.json -
# only if that file does not already exist, so existing Docker config is
# never overwritten.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 10 ----------
section_10_firewall() {
  show_section_header "Section 10 - Firewall (UFW)"

  if ! command_exists ufw; then
    if pkg_install ufw; then
      success "Installed ufw"
    else
      error "Failed to install ufw"
      record_failure "ufw"
      return 1
    fi
  fi

  if pkg_installed gufw; then
    success "GUFW is installed for GUI firewall management."
  fi

  if sudo ufw status | grep -qi "Status: active"; then
    success "UFW is already enabled"
  else
    info "Enabling UFW..."
    if sudo ufw --force enable >>"$LOG_FILE" 2>&1; then
      success "UFW enabled"
    else
      error "Failed to enable UFW"
      record_failure "ufw-enable"
      return 1
    fi
  fi

  echo
  info "UFW verbose status:"
  sudo ufw status verbose | tee -a "$LOG_FILE"

  if command_exists docker || pkg_installed docker-ce || pkg_installed docker.io; then
    warn "Docker can bypass expected UFW behavior when publishing container ports."

    if confirm "Apply basic Docker/UFW hardening defaults in /etc/docker/daemon.json if no file exists?" "N"; then
      local daemon_json="/etc/docker/daemon.json"
      if [[ -e "$daemon_json" ]]; then
        warn "$daemon_json already exists. Leaving it unchanged to avoid overwriting your Docker configuration."
      else
        if sudo tee "$daemon_json" >/dev/null <<'EOF'
{
  "iptables": true,
  "ip-forward": true,
  "userland-proxy": false
}
EOF
        then
          success "Wrote basic Docker daemon defaults to $daemon_json"
          warn "Restart Docker after installation for daemon.json changes to apply."
        else
          warn "Could not write $daemon_json"
          record_failure "docker-ufw-hardening"
        fi
      fi
    fi
  else
    warn "If you later install Docker and publish container ports, Docker can bypass expected UFW behavior."
  fi
}

#### >>>>>>>> module: sections/11-nemo-preferences.sh
# shellcheck shell=bash
# ============================================================================
# sections/11-nemo-preferences.sh - Section 11 - Nemo File Manager Preferences
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 11   (legacy section ID 11)
# Entry point   : section_11_nemo_preferences()   registered in SECTION_FUNCS[11]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Nemo (Cinnamon file manager) preferences via gsettings, discovering which
# keys exist first and reporting applied/skipped keys. Intentionally
# Nemo-only: on Nautilus systems (Ubuntu/Zorin) the section exits safely.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 11 ----------
section_11_nemo_preferences() {
  show_section_header "Section 11 - Nemo File Manager Preferences"

  detect_desktop_environment
  info "Detected desktop/file manager: $DESKTOP_ENVIRONMENT / $FILE_MANAGER"
  # v45 note: this section is intentionally Nemo-only. On Zorin/Ubuntu
  # systems that use Nautilus, the section exits safely instead of applying
  # Cinnamon/Nemo keys that do not exist.
  if ! nemo_available; then
    warn "Nemo is not installed on this system. Skipping Nemo preferences."
    return 0
  fi

  info "Discovering supported Nemo settings on this build..."
  info "Only valid and writable keys will be applied."

  local settings=(
    "org.nemo.preferences|default-folder-viewer|'list-view'"
    "org.nemo.preferences|click-policy|'double'"
    "org.nemo.preferences|executable-text-activation|'display'"
    "org.nemo.window-state|start-with-toolbar|true"
    "org.nemo.window-state|start-with-sidebar|true"
    "org.nemo.window-state|start-with-status-bar|true"
    "org.nemo.preferences|show-full-path-titles|true"
    "org.nemo.preferences|show-location-entry|true"
    "org.nemo.preferences|show-open-in-terminal-toolbar|true"
    "org.nemo.preferences|show-new-folder-toolbar|true"
    "org.nemo.preferences|show-search-icon-toolbar|true"
    "org.nemo.preferences|show-icon-view|true"
    "org.nemo.preferences|show-list-view|true"
    "org.nemo.preferences|show-open-in-new-tab|true"
    "org.nemo.preferences|show-open-in-new-window|true"
    "org.nemo.preferences|show-open-in-terminal|true"
    "org.nemo.preferences|show-edit-icon-toolbar|true"
    "org.nemo.preferences|show-home-icon-toolbar|true"
    "org.nemo.preferences|show-computer-icon-toolbar|true"
    "org.nemo.preferences|show-up-icon-toolbar|true"
    "org.nemo.preferences|show-reload-icon-toolbar|true"
    "org.nemo.preferences|show-back-icon-toolbar|true"
    "org.nemo.preferences|show-forward-icon-toolbar|true"
    "org.nemo.preferences|show-hidden-files|true"
    "org.nemo.preferences|sort-directories-first|true"
  )

  local entry schema key value
  local applied_count=0
  local skipped_count=0
  local skipped_keys=()

  for entry in "${settings[@]}"; do
    IFS='|' read -r schema key value <<< "$entry"

    if gsettings_key_exists "$schema" "$key" && gsettings_key_writable "$schema" "$key"; then
      set_gsetting_if_supported "$schema" "$key" "$value"
      ((applied_count++))
    else
      skipped_keys+=("$schema::$key")
      ((skipped_count++))
    fi
  done

  echo
  info "Verification:"
  echo "  default-folder-viewer: $(get_gsetting_if_available org.nemo.preferences default-folder-viewer)"
  echo "  click-policy         : $(get_gsetting_if_available org.nemo.preferences click-policy)"
  echo "  executable-text-act. : $(get_gsetting_if_available org.nemo.preferences executable-text-activation)"
  echo "  show-location-entry  : $(get_gsetting_if_available org.nemo.preferences show-location-entry)"
  echo "  show-hidden-files    : $(get_gsetting_if_available org.nemo.preferences show-hidden-files)"
  echo "  sort-directories-first: $(get_gsetting_if_available org.nemo.preferences sort-directories-first)"
  echo "  start-with-toolbar   : $(get_gsetting_if_available org.nemo.window-state start-with-toolbar)"

  echo
  info "Section 11 summary:"
  echo "  Applied settings : $applied_count"
  echo "  Skipped settings : $skipped_count"
  section_result_summary "Section 11" "0" "0" "$skipped_count"

  if ((${#skipped_keys[@]} > 0)); then
    info "Skipped Nemo keys (${#skipped_keys[@]}):"
    printf '  - %s
' "${skipped_keys[@]}"
  fi

  run_as_user_shell "nemo -q >/dev/null 2>&1 || true"
  success "Nemo preferences section completed."
}

#### >>>>>>>> module: sections/12-nemo-enhancements.sh
# shellcheck shell=bash
# ============================================================================
# sections/12-nemo-enhancements.sh - Section 12 - Nemo Enhancements
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 12   (legacy section ID 12)
# Entry point   : section_12_nemo_enhancements()   registered in SECTION_FUNCS[12]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Installs Nemo enhancement dependencies, optionally the nemo-mediainfo-tab
# extension (pinned .deb from GitHub), and offers to restart Nemo ("nemo
# -q"). Skips cleanly when Nemo is not installed.
#
# FUNCTIONS
#
#   install_nemo_mediainfo_tab - Download (via downloads.conf) the nemo-mediainfo-tab .deb
#       from GitHub and install it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: nemo-mediainfo-tab (fixed release; pin it with tools/update-pins.sh).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 12 ----------
# Download (via downloads.conf) the nemo-mediainfo-tab .deb from GitHub and install it.
install_nemo_mediainfo_tab() {
  local tmp_deb

  info "Downloading nemo-mediainfo-tab..."
  # URL and (optional) SHA-256 pin: downloads.conf, id nemo-mediainfo-tab.
  if ! ws_fetch_verified nemo-mediainfo-tab; then
    warn "Download/verification failed for nemo-mediainfo-tab"
    record_failure "nemo-mediainfo-tab-download"
    return 1
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would install the verified nemo-mediainfo-tab package with dpkg"
    return 0
  fi
  if ! ws_stage_for_root "$WS_FETCHED_FILE"; then
    record_failure "nemo-mediainfo-tab-download"
    return 1
  fi
  tmp_deb="$WS_STAGED_FILE"

  info "Installing nemo-mediainfo-tab package..."
  if sudo dpkg -i "$tmp_deb" >>"$LOG_FILE" 2>&1; then
    success "Installed nemo-mediainfo-tab package"
  else
    warn "dpkg reported dependency issues, attempting repair..."
    pkg_fix_broken
    if sudo dpkg -i "$tmp_deb" >>"$LOG_FILE" 2>&1; then
      success "Installed nemo-mediainfo-tab package after dependency repair"
    else
      warn "nemo-mediainfo-tab did not finish installing cleanly"
      record_failure "nemo-mediainfo-tab-install"
      return 1
    fi
  fi

  if dpkg -s nemo-mediainfo-tab >/dev/null 2>&1; then
    success "nemo-mediainfo-tab is installed"
  else
    warn "nemo-mediainfo-tab package is not detected as installed"
    record_failure "nemo-mediainfo-tab-install-verify"
    return 1
  fi

  return 0
}

section_12_nemo_enhancements() {
  show_section_header "Section 12 - Nemo Enhancements"

  if ! nemo_available; then
    warn "Nemo is not installed on this system. Skipping Nemo enhancements."
    return 0
  fi

  local nemo_enhancement_pkgs=(
    nemo-media-columns
    libmediainfo0v5
    libmms0
    libtinyxml2-11
    libzen0t64
    python3-mediainfodll
    python3-pymediainfo
    python3-pypdf
    python3-stopit
    gir1.2-gexiv2-0.10
  )

  info "Installing Nemo enhancement dependencies..."
  if ! pkg_install "${nemo_enhancement_pkgs[@]}"; then
    warn "Some Nemo enhancement dependencies failed to install."
    record_failure "nemo-enhancement-dependencies"
  else
    success "Installed Nemo enhancement dependencies"
  fi

  if confirm "Install Nemo MediaInfo tab enhancement?" "Y"; then
    if install_nemo_mediainfo_tab; then
      success "Nemo enhancement installation complete."
    else
      warn "Nemo enhancement section completed with warnings."
    fi
  else
    warn "Skipped nemo-mediainfo-tab installation."
    success "Nemo enhancement installation complete."
  fi

  echo
  if pgrep -x nemo >/dev/null 2>&1; then
    if confirm "Restart Nemo now to apply enhancements?" "Y"; then
      info "Restarting Nemo..."
      if run_as_user nemo -q >>"$LOG_FILE" 2>&1; then
        success "Nemo restarted successfully"
      else
        warn "Failed to restart Nemo automatically"
        warn "You can restart manually with: nemo -q"
        record_failure "nemo-restart"
      fi
    else
      warn "Skipping Nemo restart."
      warn "Run 'nemo -q' manually to apply changes."
    fi
  else
    info "Nemo is not currently running — no restart needed."
  fi
}

#### >>>>>>>> module: sections/13-winboat.sh
# shellcheck shell=bash
# ============================================================================
# sections/13-winboat.sh - Section 13 - WinBoat
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 16   (legacy section ID 13)
# Entry point   : section_13_winboat()   registered in SECTION_FUNCS[13]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# WinBoat (Windows apps in a container/VM). Validates prerequisites - KVM
# available, Docker Engine and Docker Compose v2 installed, daemon running
# and enabled at boot, user in the docker group - offering to fix each. Then
# downloads and installs the latest WinBoat .deb from GitHub releases and
# optionally launches it. Requires Section 4 first.
#
# FUNCTIONS
#
#   install_latest_winboat_deb - Query the GitHub API for the latest WinBoat
#       release, download the amd64 .deb and install it with dpkg.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh; the .deb is checked against the SHA-256 GitHub publishes
# for the release asset (ws_fetch_github_release, id winboat-deb).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# Query the GitHub API for the latest WinBoat release, download the amd64
# .deb and install it with dpkg.
install_latest_winboat_deb() {
  local deb_file=""
  local staged=""

  info "Fetching latest WinBoat release and checking it against GitHub's published SHA-256..."
  # GitHub publishes a SHA-256 digest for every release asset; the download must
  # match it (mismatch = hard failure). See ws_fetch_github_release in
  # lib/87-secure-downloads.sh. This proves the file is what GitHub holds for the
  # release, not that the project is trustworthy.
  if ! ws_fetch_github_release winboat-deb TibixDev/winboat 'winboat[-_].*amd64\.deb$'; then
    error "Could not obtain a verified WinBoat package"
    record_failure "winboat-download"
    return 1
  fi
  if $DRY_RUN; then
    info "[DRY-RUN] Would keep a copy in ${DOWNLOAD_DIR} and install it with dpkg"
    return 0
  fi

  # Keep a copy in the Downloads folder, as before (the verified file stays private).
  ensure_dir "$DOWNLOAD_DIR"
  deb_file="${DOWNLOAD_DIR}/${WS_GH_NAME}"
  if cp -f -- "$WS_FETCHED_FILE" "$deb_file"; then
    fix_user_file_ownership "$deb_file" 2>/dev/null || true
  else
    warn "Could not copy the package to ${DOWNLOAD_DIR}; installing from the private copy only"
  fi

  if ! ws_stage_for_root "$WS_FETCHED_FILE"; then
    record_failure "winboat-download"
    return 1
  fi
  staged="$WS_STAGED_FILE"

  info "Installing WinBoat package..."
  if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
    success "Installed WinBoat package"
  else
    warn "dpkg reported dependency issues, attempting repair..."
    pkg_fix_broken
    if sudo dpkg -i "$staged" >>"$LOG_FILE" 2>&1; then
      success "Installed WinBoat package after dependency repair"
    else
      warn "WinBoat package install may require manual review"
      record_failure "winboat-install"
      return 1
    fi
  fi

  return 0
}

# ---------- Section 13 ----------
section_13_winboat() {
  show_section_header "Section 13 - WinBoat"

  detect_os

  info "Validating WinBoat prerequisites..."

  if kvm_available; then
    success "KVM device detected: /dev/kvm"
  else
    warn "KVM device not detected. WinBoat requires virtualization/KVM support."
    warn "Check BIOS/UEFI virtualization settings and that your system supports KVM."
    record_failure "winboat-kvm"
  fi

  if command_exists docker; then
    success "Docker is installed"
  else
    warn "Docker is not installed. Run Section 4 first."
    record_failure "winboat-docker"
  fi

  if docker compose version >>"$LOG_FILE" 2>&1; then
    success "Docker Compose v2 is available"
  else
    warn "Docker Compose v2 is not available. Run Section 4 first."
    record_failure "winboat-docker-compose"
  fi

  if systemctl is-active --quiet docker; then
    success "Docker daemon is running"
  else
    warn "Docker daemon is not running"
    if confirm "Start Docker now?" "Y"; then
      if sudo systemctl start docker >>"$LOG_FILE" 2>&1; then
        success "Docker daemon started"
      else
        warn "Could not start Docker daemon"
        record_failure "winboat-docker-start"
      fi
    fi
  fi

  if systemctl is-enabled --quiet docker 2>/dev/null; then
    success "Docker service is enabled at boot"
  else
    warn "Docker service is not enabled at boot"
    if confirm "Enable Docker at boot now?" "Y"; then
      sudo systemctl enable docker.service containerd.service >>"$LOG_FILE" 2>&1 || true
    fi
  fi

  if user_in_group "$STARTING_USER" docker; then
    success "User ${STARTING_USER} is already in the docker group"
  else
    warn "User ${STARTING_USER} is not in the docker group"
    if confirm "Add ${STARTING_USER} to the docker group now?" "Y"; then
      sudo groupadd docker >>"$LOG_FILE" 2>&1 || true
      sudo usermod -aG docker "$STARTING_USER" >>"$LOG_FILE" 2>&1 || true
      warn "Log out and back in before using Docker without sudo."
    fi
  fi

  if [[ -d "${STARTING_HOME}/.docker" ]]; then
    sudo chown "$STARTING_USER":"$STARTING_USER" "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
    sudo chmod g+rwx "${STARTING_HOME}/.docker" -R >>"$LOG_FILE" 2>&1 || true
  fi

  if flatpak_app_installed "com.freerdp.FreeRDP"; then
    success "FreeRDP Flatpak is installed"
  else
    warn "FreeRDP Flatpak is not installed. Run Section 3 first."
    record_failure "winboat-freerdp"
  fi

  if command_exists docker; then
    info "Running Docker hello-world test with sudo..."
    if sudo docker run --rm hello-world >>"$LOG_FILE" 2>&1; then
      success "Docker hello-world test passed"
    else
      warn "Docker hello-world test failed"
      record_failure "winboat-docker-hello-world"
    fi
  fi

  warn "WinBoat requires Docker, Docker Compose v2, Docker daemon running, user in docker group, KVM, and FreeRDP."
  warn "If you were just added to the docker group, log out and back in before trying Docker without sudo."

  if confirm "Download and install the latest WinBoat Debian package now?" "Y"; then
    install_latest_winboat_deb || return 1
  else
    warn "Skipped WinBoat package installation."
  fi

  if command_exists winboat; then
    success "WinBoat command detected"
    if confirm "Launch WinBoat now?" "N"; then
      run_as_user winboat >>"$LOG_FILE" 2>&1 &
      success "WinBoat launched"
    fi
  else
    warn "WinBoat command not found in PATH yet. You may need to log out/in or launch it from the app menu."
  fi
}

#### >>>>>>>> module: sections/14-jdownloader.sh
# shellcheck shell=bash
# ============================================================================
# sections/14-jdownloader.sh - Section 14 - JDownloader
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 15   (legacy section ID 14)
# Entry point   : section_14_jdownloader()   registered in SECTION_FUNCS[14]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# Installs JDownloader either from Flathub or with the official no-JRE
# installer into ~/JDownloader (Java is installed first if needed). Creates
# a desktop launcher for the official install. The profile variable
# JD_INSTALL_MODE (flatpak|official) can pre-select the method. Warns when
# running as root because desktop apps should be installed for the normal
# user.
#
# FUNCTIONS
#
#   ensure_jdownloader_java - Make sure a Java runtime exists (installs
#       JAVA_PKG) for the official installer.
#   install_jdownloader_flatpak_method - Install JDownloader from Flathub.
#   create_jdownloader_desktop_launcher - Write
#       ~/.local/share/applications/jdownloader.desktop for the official
#       install.
#   install_jdownloader_official_method - Download and run the official
#       no-JRE installer into ~/JDownloader.
#   choose_jdownloader_install_method - Pick flatpak vs official
#       (JD_INSTALL_MODE override, otherwise ask).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: jdownloader-flatpakref and jdownloader-installer (review and approve once); a local installer in Downloads is copied to the private temp dir and its SHA-256 is logged.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- JDownloader Helpers (v61) ----------
# These helpers support two JDownloader install styles:
#   1) Flatpak: safest and easiest for most desktops.
#   2) Official no-JRE installer: better for power users who want the classic
#      JDownloader installation under ~/JDownloader with fewer sandbox limits.
# The official installer requires Java, so we verify/install Java first.
# Make sure a Java runtime exists (installs JAVA_PKG) for the official
# installer.
ensure_jdownloader_java() {
  if command_exists java; then
    success "Java runtime detected: $(java -version 2>&1 | head -n1)"
    return 0
  fi

  info "Java runtime not detected. Installing ${JAVA_PKG:-default-jre} for JDownloader..."
  if pkg_install "${JAVA_PKG:-default-jre}"; then
    success "Installed Java runtime for JDownloader"
    return 0
  fi

  warn "Primary Java package failed. Trying default-jre fallback..."
  pkg_install default-jre
}

# Install JDownloader from Flathub.
install_jdownloader_flatpak_method() {
  local app_id="org.jdownloader.JDownloader"

  if ! ensure_flatpak_flathub; then
    error "Flatpak/Flathub setup failed; cannot install JDownloader via Flatpak."
    record_failure "jdownloader-flatpak-setup"
    return 1
  fi

  if flatpak_app_installed "$app_id"; then
    success "JDownloader is already installed via Flatpak"
  else
    info "Installing JDownloader from Flathub..."
    if sudo flatpak install --system -y flathub "$app_id" >>"$LOG_FILE" 2>&1; then
      success "Installed JDownloader via Flatpak"
    else
      warn "Flatpak install from Flathub failed. Trying .flatpakref fallback..."
      # URL in downloads.conf (id: jdownloader-flatpakref). The file is small, so
      # the review shows its full content before you approve it.
      if ws_fetch_verified jdownloader-flatpakref; then
        if $DRY_RUN; then
          info "[DRY-RUN] Would install JDownloader from the verified .flatpakref"
        elif ws_stage_for_root "$WS_FETCHED_FILE"; then
          if sudo flatpak install --system -y "$WS_STAGED_FILE" >>"$LOG_FILE" 2>&1; then
            success "Installed JDownloader from .flatpakref"
          else
            error "Failed to install JDownloader from .flatpakref"
            record_failure "jdownloader-flatpakref-install"
            return 1
          fi
        else
          record_failure "jdownloader-flatpakref-download"
          return 1
        fi
      else
        error "Failed to download/verify JDownloader .flatpakref file"
        record_failure "jdownloader-flatpakref-download"
        return 1
      fi
    fi
  fi

  if sudo flatpak info --system "$app_id" >/dev/null 2>&1; then
    success "Verified JDownloader Flatpak installation"
    state_record_event "jdownloader_install" "14" "JDownloader" "Applications and Productivity" "flatpak" "0" 2>/dev/null || true
    return 0
  fi

  error "JDownloader Flatpak installation could not be verified"
  record_failure "jdownloader-verify"
  return 1
}

# Write ~/.local/share/applications/jdownloader.desktop for the official
# install.
create_jdownloader_desktop_launcher() {
  local jd_dir="$1"
  local launcher_dir="${STARTING_HOME}/.local/share/applications"
  local desktop_file="${launcher_dir}/jdownloader.desktop"
  local exec_cmd="${jd_dir}/JDownloader2"

  run_as_user mkdir -p "$launcher_dir" >>"$LOG_FILE" 2>&1 || true

  # Some official installer builds create JDownloader2; others primarily use
  # JDownloader.jar. Prefer the native launcher if present and fallback to Java.
  if [[ ! -x "$exec_cmd" && -f "${jd_dir}/JDownloader.jar" ]]; then
    exec_cmd="java -jar ${jd_dir}/JDownloader.jar"
  fi

  if run_as_user bash -c 'cat > "$1" <<EOF
[Desktop Entry]
Name=JDownloader
Comment=JDownloader Download Manager
Exec=$2
Icon=jdownloader
Terminal=false
Type=Application
Categories=Network;FileTransfer;
StartupNotify=true
EOF' _ "$desktop_file" "$exec_cmd" >>"$LOG_FILE" 2>&1; then
    run_as_user chmod 0644 "$desktop_file" >>"$LOG_FILE" 2>&1 || true
    success "Created desktop launcher: $desktop_file"
  else
    warn "Could not create JDownloader desktop launcher"
    record_optional_failure "jdownloader-desktop-launcher"
  fi
}

# Download and run the official no-JRE installer into ~/JDownloader.
install_jdownloader_official_method() {
  local jd_dir="${STARTING_HOME}/JDownloader"
  local local_installer="${DOWNLOAD_DIR}/JDownloader2Setup_unix_nojre.sh"
  local installer=""

  ensure_jdownloader_java || {
    error "Java is required for the official JDownloader installer."
    record_failure "jdownloader-java"
    return 1
  }

  ensure_dir "$DOWNLOAD_DIR"

  if [[ -s "$local_installer" ]]; then
    # A copy you downloaded yourself: it is used as-is (you chose it), but it is
    # copied into the private temp dir first, its SHA-256 is logged, and a file
    # that other users can modify is called out.
    info "Using local installer: $local_installer"
    if $DRY_RUN; then
      info "[DRY-RUN] Would run the local installer as ${STARTING_USER}"
      return 0
    fi
    ws_tmpdir_init || return 1
    installer="${WS_TMP_DIR}/JDownloader2Setup_unix_nojre.sh"
    cp -- "$local_installer" "$installer" || return 1
    info "Local installer SHA-256: $(ws_sha256 "$installer")"
    if [[ -n "$(find "$local_installer" -maxdepth 0 -perm /022 2>/dev/null)" ]]; then
      warn "The local installer is writable by group/others; make sure nobody else could have changed it."
    fi
  else
    info "Downloading official JDownloader no-JRE installer..."
    # URL in downloads.conf (id: jdownloader-installer): approve its SHA-256 once.
    if ! ws_fetch_verified jdownloader-installer; then
      error "Failed to download/verify JDownloader official installer"
      record_failure "jdownloader-official-download"
      return 1
    fi
    if $DRY_RUN; then
      info "[DRY-RUN] Would run the verified installer as ${STARTING_USER}"
      return 0
    fi
    installer="$WS_FETCHED_FILE"
  fi

  chmod +x "$installer"
  run_as_user mkdir -p "$jd_dir" >>"$LOG_FILE" 2>&1 || true

  info "Running official JDownloader installer into: $jd_dir"
  warn "The installer may still open an interactive wizard depending on the current upstream installer behavior."

  if run_as_user bash "$installer" -q -dir "$jd_dir" >>"$LOG_FILE" 2>&1; then
    success "Official JDownloader installer completed in quiet mode"
  else
    warn "Quiet install did not complete. Starting interactive installer as ${STARTING_USER}."
    if ! run_as_user bash "$installer" >>"$LOG_FILE" 2>&1; then
      error "Official JDownloader installer failed"
      record_failure "jdownloader-official-install"
      return 1
    fi
  fi

  if [[ -d "$jd_dir" ]]; then
    fix_user_file_ownership "$jd_dir"
    create_jdownloader_desktop_launcher "$jd_dir"
    success "JDownloader official install path: $jd_dir"
    state_record_event "jdownloader_install" "14" "JDownloader" "Applications and Productivity" "official:${jd_dir}" "0" 2>/dev/null || true
  else
    warn "JDownloader install directory was not found after installer run: $jd_dir"
    record_failure "jdownloader-official-verify"
    return 1
  fi

  if confirm "Create JDownloader autostart entry for ${STARTING_USER}?" "N"; then
    local autostart_dir="${STARTING_HOME}/.config/autostart"
    run_as_user mkdir -p "$autostart_dir" >>"$LOG_FILE" 2>&1 || true
    if run_as_user cp "${STARTING_HOME}/.local/share/applications/jdownloader.desktop" "${autostart_dir}/jdownloader.desktop" >>"$LOG_FILE" 2>&1; then
      success "Created JDownloader autostart entry"
    else
      warn "Could not create JDownloader autostart entry"
      record_optional_failure "jdownloader-autostart"
    fi
  fi

  return 0
}

# Pick flatpak vs official (JD_INSTALL_MODE override, otherwise ask).
# NOTE: this function is called as method="$(...)", so everything except the final
# printf (the chosen method) goes to stderr; otherwise the menu text would end up in the variable.
choose_jdownloader_install_method() {
  local method=""

  # Profile-aware default: the Media / Download Workstation profile can set
  # JD_INSTALL_MODE=official to prefer the classic installer automatically.
  case "${JD_INSTALL_MODE:-}" in
    flatpak)  printf '%s\n' "flatpak"; return 0 ;;
    official) printf '%s\n' "official"; return 0 ;;
  esac

  echo >&2
  info "Choose JDownloader install method:" >&2
  echo "  1) Flatpak (recommended for most users)" >&2
  echo "  2) Official installer - JDownloader2Setup_unix_nojre.sh (classic install under ~/JDownloader)" >&2
  echo "  3) Skip install and only show notes" >&2
  ask "Select method [1/2/3, default 1]: " "1" >&2
  method="$ASK_REPLY"
  case "${method:-1}" in
    2) printf '%s\n' "official" ;;
    3) printf '%s\n' "skip" ;;
    *) printf '%s\n' "flatpak" ;;
  esac
}

# ---------- Section 14 ----------
section_14_jdownloader() {
  show_section_header "Section 14 - JDownloader"

  detect_os

  if [[ "$STARTING_USER" == "root" ]]; then
    warn "The script is currently using STARTING_USER=root."
    warn "Desktop apps should normally be installed for your desktop user."
    warn "Best practice: run this script with sudo from your normal user session, not from a root shell."
  fi

  ensure_dir "$DOWNLOAD_DIR"

  local method=""
  method="$(choose_jdownloader_install_method)"

  case "$method" in
    official)
      install_jdownloader_official_method || return 1
      ;;
    flatpak)
      install_jdownloader_flatpak_method || return 1
      ;;
    skip)
      warn "Skipped JDownloader installation."
      ;;
  esac

  echo
  info "JDownloader integration notes:"
  echo "  - Flatpak launch command : flatpak run org.jdownloader.JDownloader"
  echo "  - Official install path  : ${STARTING_HOME}/JDownloader"
  echo "  - MyJDownloader browser extension is recommended for Brave/Chrome link handoff."
  echo "  - Real-Debrid can be added under JDownloader > Settings > Account Manager."
  echo "  - FlareSolverr is available from your Docker stack if you installed it, commonly at http://localhost:8192."

  if [[ "$method" == "flatpak" ]] && confirm "Launch JDownloader now?" "Y"; then
    if run_as_user flatpak run org.jdownloader.JDownloader >>"$LOG_FILE" 2>&1 & then
      success "Launched JDownloader"
    else
      warn "Could not launch JDownloader automatically"
      record_optional_failure "jdownloader-launch"
    fi
  elif [[ "$method" == "official" ]] && confirm "Launch JDownloader now?" "N"; then
    if [[ -x "${STARTING_HOME}/JDownloader/JDownloader2" ]]; then
      run_as_user "${STARTING_HOME}/JDownloader/JDownloader2" >>"$LOG_FILE" 2>&1 &
      success "Launched JDownloader official install"
    elif [[ -f "${STARTING_HOME}/JDownloader/JDownloader.jar" ]]; then
      run_as_user java -jar "${STARTING_HOME}/JDownloader/JDownloader.jar" >>"$LOG_FILE" 2>&1 &
      success "Launched JDownloader official install with Java"
    else
      warn "Could not find official JDownloader launcher under ${STARTING_HOME}/JDownloader"
    fi
  fi

  success "JDownloader section completed."
}

#### >>>>>>>> module: sections/15-vscode-github.sh
# shellcheck shell=bash
# ============================================================================
# sections/15-vscode-github.sh - Section 15 - VS Code + GitHub Setup
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 14   (legacy section ID 15)
# Entry point   : section_15_vscode()   registered in SECTION_FUNCS[15]
# Pre-change backup prompt : no
# In build profiles       : power, devops, full
#
# WHAT IT DOES
#
# VS Code and GitHub workflow setup: choose the install method (Microsoft
# apt repo, Snap on Ubuntu/Zorin, or Flatpak), verify Git, set the global
# Git identity, create a projects folder, generate an Ed25519 SSH key and
# test GitHub access, install recommended extensions, and optionally make VS
# Code the default terminal editor (update-alternatives).
#
# FUNCTIONS
#
#   setup_vscode_repo - Add the Microsoft VS Code apt repo and key.
#   install_vscode_from_repo - Install the "code" package from the Microsoft
#       repo.
#   install_vscode_from_snap - Install VS Code as a snap (--classic).
#   install_vscode_from_flatpak - Install VS Code from Flathub.
#   choose_vscode_install_method - Menu: Microsoft APT repo / Snap /
#       Flatpak.
#   install_vscode_extensions - Install the recommended VS Code extensions
#       through the "code" CLI.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: microsoft-key (pinned fingerprints).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- VS Code Helpers ----------
# Add the Microsoft VS Code apt repo and key.
setup_vscode_repo() {
  local keyring="/usr/share/keyrings/microsoft.gpg"
  local repo_file="/etc/apt/sources.list.d/vscode.sources"

  info "Configuring the official VS Code apt repository..."

  if ! sudo_run_live "Install VS Code repo prerequisites" apt-get install -y wget gpg apt-transport-https; then
    record_failure "vscode-repo-prereqs"
    return 1
  fi

  # Key id microsoft-key in downloads.conf: both published Microsoft signing
  # fingerprints are allowed, any other key in the file is rejected.
  if ! ws_install_apt_key microsoft-key "$keyring"; then
    error "Failed to download, verify or install the Microsoft signing key"
    record_failure "vscode-signing-key"
    return 1
  fi

  backup_file "$repo_file" || true
  if $DRY_RUN; then
    info "[DRY-RUN] Would write $repo_file"
  elif ! sudo tee "$repo_file" >/dev/null <<'EOF'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64 arm64 armhf
Signed-By: /usr/share/keyrings/microsoft.gpg
EOF
  then
    error "Failed to write $repo_file"
    record_failure "vscode-repo-file"
    return 1
  fi

  if ! sudo_run_live "Update apt after adding the VS Code repo" apt update; then
    record_failure "vscode-repo-update"
    return 1
  fi

  success "Official VS Code repository is configured"
  return 0
}

# Install the "code" package from the Microsoft repo.
install_vscode_from_repo() {
  if ! setup_vscode_repo; then
    error "VS Code repository setup failed"
    return 1
  fi
  sudo_run_live "Install Visual Studio Code from Microsoft APT repo" apt install -y code
}

# Install VS Code as a snap (--classic).
install_vscode_from_snap() {
  install_snap_app code "Visual Studio Code" --classic
}

# Install VS Code from Flathub.
install_vscode_from_flatpak() {
  ensure_flatpak_flathub || return 1
  install_flatpak_app com.visualstudio.code "Visual Studio Code"
}

# Menu: Microsoft APT repo / Snap / Flatpak.
# NOTE: this function is called as method="$(...)", so everything except the final
# printf (the chosen method) goes to stderr; otherwise the menu text would end up in the variable.
choose_vscode_install_method() {
  local method=""
  echo >&2
  info "Choose VS Code install method:" >&2
  echo "  1) Microsoft APT repo (recommended)" >&2
  echo "  2) Snap (Ubuntu/Zorin only, if Snap is available)" >&2
  echo "  3) Flatpak (cross-distro fallback)" >&2
  if [[ "$DISTRO_FAMILY" == "ubuntu" && "$HAS_SNAP" == true ]]; then
    ask "Select method [1/2/3, default 1]: " "1" >&2
    method="$ASK_REPLY"
  else
    ask "Select method [1/3, default 1]: " "1" >&2
    method="$ASK_REPLY"
  fi
  case "${method:-1}" in
    2) printf '%s\n' "snap" ;;
    3) printf '%s\n' "flatpak" ;;
    *) printf '%s\n' "repo" ;;
  esac
}

# Install the recommended VS Code extensions through the "code" CLI.
install_vscode_extensions() {
  local failed=()
  local ext

  if ! command_exists code; then
    warn "VS Code command 'code' is not available yet. Skipping extension install."
    record_failure "vscode-extensions-code-cli"
    return 1
  fi

  local extensions=(
    "GitHub.vscode-pull-request-github|GitHub Pull Requests and Issues"
    "GitHub.remotehub|GitHub Repositories"
    "ms-vscode.remote-repositories|Remote Repositories"
  )

  for ext in "${extensions[@]}"; do
    local ext_id ext_label
    IFS='|' read -r ext_id ext_label <<< "$ext"
    info "Installing VS Code extension: $ext_label"
    if run_as_user code --install-extension "$ext_id" >>"$LOG_FILE" 2>&1; then
      success "Installed VS Code extension: $ext_label"
    else
      warn "Could not install VS Code extension: $ext_label"
      failed+=("$ext_id")
      record_optional_failure "$ext_id"
    fi
  done

  if ((${#failed[@]} > 0)); then
    warn "Some VS Code extensions failed: ${failed[*]}"
    return 1
  fi

  return 0
}

# ---------- Section 15 ----------
section_15_vscode() {
  show_section_header "Section 15 - VS Code + GitHub Setup"

  detect_os

  local git_name=""
  local git_email=""
  local current_git_name=""
  local current_git_email=""
  local ssh_dir="${STARTING_HOME}/.ssh"
  local ssh_key="${ssh_dir}/id_ed25519"
  local ssh_pub="${ssh_key}.pub"
  local ssh_config="${ssh_dir}/config"
  local projects_root="${STARTING_HOME}/Projects"
  local projects_dir="${projects_root}/github"
  local final_steps_file="${projects_root}/vscode_final_steps.txt"
  local vscode_pkg="code"

  if [[ "$ARCH" != "amd64" && "$ARCH" != "arm64" && "$ARCH" != "armhf" ]]; then
    warn "Official VS Code packages are typically provided for amd64, arm64, and armhf. Detected architecture: $ARCH"
  fi

  info "VS Code section will install the official Microsoft package, verify Git, and optionally help set up GitHub SSH access."

  if ! command_exists git; then
    if confirm "Git is not installed. Install Git now?" "Y"; then
      if pkg_install git; then
        success "Installed Git"
      else
        error "Failed to install Git"
        record_failure "git"
        return 1
      fi
    else
      warn "Git install skipped. VS Code can still be installed, but GitHub workflows will be limited."
    fi
  else
    success "Git is already installed"
    git --version | tee -a "$LOG_FILE"
  fi

  if pkg_installed "$vscode_pkg" || command_exists code || flatpak_app_installed com.visualstudio.code || snap_app_installed code; then
    success "VS Code is already installed"
  else
    local vscode_method
    vscode_method="$(choose_vscode_install_method)"
    case "$vscode_method" in
      snap)
        install_vscode_from_snap || { record_failure "vscode-install-snap"; return 1; }
        ;;
      flatpak)
        install_vscode_from_flatpak || { record_failure "vscode-install-flatpak"; return 1; }
        ;;
      *)
        install_vscode_from_repo || { record_failure "vscode-install-repo"; return 1; }
        ;;
    esac
    success "Visual Studio Code installation step completed using method: $vscode_method"
  fi

  if command_exists code; then
    success "VS Code command detected: $(command -v code)"
    run_as_user code --version | head -n1 | tee -a "$LOG_FILE" || true
  else
    warn "VS Code package installed, but 'code' is not currently in PATH"
    record_failure "vscode-code-cli"
  fi

  if confirm "Configure global Git identity for ${STARTING_USER}?" "Y"; then
    current_git_name="$(run_as_user git config --global user.name 2>/dev/null || true)"
    current_git_email="$(run_as_user git config --global user.email 2>/dev/null || true)"

    ask "Git user.name [${current_git_name:-Your Name}]: " "${current_git_name:-}"

    git_name="$ASK_REPLY"
    git_name="${git_name:-${current_git_name:-}}"

    ask "Git user.email [${current_git_email:-your-email@example.com}]: " "${current_git_email:-}"

    git_email="$ASK_REPLY"
    git_email="${git_email:-${current_git_email:-}}"

    if [[ -n "$git_name" ]]; then
      run_as_user git config --global user.name "$git_name" >>"$LOG_FILE" 2>&1 \
        && success "Set git user.name to $git_name" \
        || warn "Could not set git user.name"
    else
      warn "Git user.name was left unchanged"
    fi

    if [[ -n "$git_email" ]]; then
      run_as_user git config --global user.email "$git_email" >>"$LOG_FILE" 2>&1 \
        && success "Set git user.email to $git_email" \
        || warn "Could not set git user.email"
    else
      warn "Git user.email was left unchanged"
    fi

    info "Current global Git settings:"
    run_as_user git config --global --list | tee -a "$LOG_FILE" || true
  fi

  if confirm "Create a default GitHub projects folder at ${projects_dir}?" "Y"; then
    if run_as_user mkdir -p "$projects_dir" >>"$LOG_FILE" 2>&1; then
      success "Created or confirmed: $projects_dir"
    else
      warn "Could not create $projects_dir"
      record_failure "vscode-projects-dir"
    fi
  fi

  info "Creating VS Code final steps reference file at ${final_steps_file}"
  if run_as_user mkdir -p "$projects_root" >>"$LOG_FILE" 2>&1; then
    if run_as_user bash -c 'cat > "$1" <<'"'"'EOF'"'"'
1. Sign into GitHub from VS Code
Open VS Code
Look at the Accounts icon in the bottom-left corner (little person icon).
Click it → Sign in with GitHub.
It’ll open a browser asking you to authorize VS Code / GitHub extension – accept.
Once done, VS Code should show you as signed in with your GitHub account.
If needed, install GitHub-related extensions:
Go to Extensions (square icon on left)
Search and install:
GitHub Pull Requests and Issues
(Optional) GitHub Repositories
These make interaction with GitHub much smoother.

2. Clone your GitHub repos into VS Code

Your repos are at:
https://github.com/sprite007-stack?tab=repositories
Pick one repo (say my-repo as an example).

Option A – Using VS Code UI (recommended)
In VS Code, press Ctrl+Shift+P to open the Command Palette.
Type: Git: Clone → select Clone from Github "remote sources"


For URL, use either:

SSH (recommended):
git@github.com:sprite007-stack/my-repo.git

Or HTTPS:
https://github.com/sprite007-stack/my-repo.git
https://github.com/sprite007-stack/debian_system
EOF' _ "$final_steps_file" >>"$LOG_FILE" 2>&1; then
      success "Created VS Code final steps file: $final_steps_file"
    else
      warn "Could not create $final_steps_file"
      record_failure "vscode-final-steps-file"
    fi
  else
    warn "Could not create ${projects_root}"
    record_failure "vscode-projects-root"
  fi

  if confirm "Set up GitHub SSH authentication guidance now?" "Y"; then
    if [[ ! -d "$ssh_dir" ]]; then
      run_as_user mkdir -p "$ssh_dir" >>"$LOG_FILE" 2>&1 || true
      run_as_user chmod 700 "$ssh_dir" >>"$LOG_FILE" 2>&1 || true
    fi

    if [[ -f "$ssh_key" && -f "$ssh_pub" ]]; then
      success "An Ed25519 SSH key already exists: $ssh_key"
    else
      local ssh_comment=""
      ask "GitHub email/comment for the new SSH key [${git_email:-your-github-email@example.com}]: " "${git_email:-}"
      ssh_comment="$ASK_REPLY"
      ssh_comment="${ssh_comment:-${git_email:-your-github-email@example.com}}"

      if confirm "Generate a new Ed25519 SSH key at ${ssh_key}?" "Y"; then
        if run_as_user ssh-keygen -t ed25519 -C "$ssh_comment" -f "$ssh_key"; then
          success "Created SSH keypair: $ssh_key"
        else
          error "Failed to generate SSH keypair"
          record_failure "github-ssh-keygen"
        fi
      fi
    fi

    if [[ -f "$ssh_pub" ]]; then
      info "Ensuring SSH uses your Ed25519 key automatically..."
      touch "$ssh_config"
      fix_user_file_ownership "$ssh_config"
      run_as_user chmod 600 "$ssh_config" >>"$LOG_FILE" 2>&1 || true
      append_if_missing "$ssh_config" 'Host *'
      append_if_missing "$ssh_config" '    AddKeysToAgent yes'
      append_if_missing "$ssh_config" '    IdentityFile ~/.ssh/id_ed25519'
      append_if_missing "$ssh_config" 'Host github.com'
      append_if_missing "$ssh_config" '    HostName github.com'
      append_if_missing "$ssh_config" '    User git'
      append_if_missing "$ssh_config" '    IdentityFile ~/.ssh/id_ed25519'

      info "Attempting to add the SSH key to an agent for this session..."
      if run_as_user_shell 'eval "$(ssh-agent -s)" >/dev/null 2>&1 && ssh-add ~/.ssh/id_ed25519' >>"$LOG_FILE" 2>&1; then
        success "SSH key added to a session agent"
      else
        warn "Could not add the SSH key to an agent automatically. Your desktop session may still manage keys for you."
        record_failure "github-ssh-agent"
      fi

      info "Copy this public key into GitHub > Settings > SSH and GPG keys:"
      show_user_file_preview "$ssh_pub" 5
      warn "After adding the key in GitHub, test it with: ssh -T git@github.com"

      if confirm "Test SSH access to GitHub now?" "N"; then
        local ssh_test_output=""
        ssh_test_output="$(run_as_user ssh -o StrictHostKeyChecking=accept-new -T git@github.com </dev/null 2>&1 | tee -a "$LOG_FILE")"
        if grep -Fqi "successfully authenticated" <<< "$ssh_test_output"; then
          success "GitHub SSH authentication succeeded. GitHub does not provide shell access, so that message is expected."
        else
          warn "SSH test did not show a GitHub authentication success message. This is common if the key is not yet added to GitHub."
          record_failure "github-ssh-test"
        fi
      fi
    else
      warn "No SSH public key is available to show or test."
    fi
  fi

  if confirm "Install recommended GitHub-related VS Code extensions now?" "Y"; then
    install_vscode_extensions || true
  fi

  if confirm "Set VS Code as the default terminal editor using update-alternatives?" "N"; then
    if command_exists code; then
      sudo update-alternatives --install /usr/bin/editor editor "$(command -v code)" 10 >>"$LOG_FILE" 2>&1 || true
      if sudo update-alternatives --set editor "$(command -v code)" >>"$LOG_FILE" 2>&1; then
        success "VS Code is now configured as the default editor"
      else
        warn "Could not set VS Code as the default editor"
        record_failure "vscode-default-editor"
      fi
    else
      warn "Cannot set VS Code as default editor because the code command is unavailable"
    fi
  fi

  echo
  info "VS Code quick-start reminders:"
  echo "  1. Open VS Code and sign in with GitHub from the Accounts menu if desired."
  echo "  2. Clone repos with Ctrl+Shift+P -> Git: Clone"
  echo "  3. Recommended local repo folder: ${projects_dir}"
  echo "  4. Open a repo and use the Source Control panel to commit and push"

  if confirm "Launch VS Code now?" "Y"; then
    if command_exists code; then
      if [[ -d "$projects_dir" ]]; then
        run_as_user code "$projects_dir" >>"$LOG_FILE" 2>&1 &
      else
        run_as_user code >>"$LOG_FILE" 2>&1 &
      fi
      success "VS Code launched"
    else
      warn "VS Code could not be launched because the code command is unavailable"
      record_failure "vscode-launch"
    fi
  fi
}

#### >>>>>>>> module: sections/16-openssh-server.sh
# shellcheck shell=bash
# ============================================================================
# sections/16-openssh-server.sh - Section 16 - OpenSSH Server
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 19   (legacy section ID 16)
# Entry point   : section_16_openssh_server()   registered in SECTION_FUNCS[16]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : basic, power, devops, network, privacy, full
#
# WHAT IT DOES
#
# Installs and enables the OpenSSH server, shows service status and
# listening sockets, optionally opens port 22/tcp in UFW, and optionally
# applies basic SSH hardening including key-only authentication. It edits
# sshd_config, so a pre-change backup is offered first. Keep a second
# session open when disabling password login.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 16 ----------
section_16_openssh_server() {
  show_section_header "Section 16 - OpenSSH Server"

  local ssh_pkgs=(
    openssh-server
    openssh-client
    openssh-sftp-server
    libwtmpdb0
    ncurses-term
  )
  local primary_ip=""
  local sshd_conf="/etc/ssh/sshd_config"
  local sshd_backup=""

  info "Installing OpenSSH Server packages..."
  if pkg_install "${ssh_pkgs[@]}"; then
    success "Installed OpenSSH Server packages"
  else
    error "Failed to install OpenSSH Server packages"
    record_failure "openssh-server-install"
    return 1
  fi

  info "Enabling SSH service..."
  if sudo systemctl enable ssh >>"$LOG_FILE" 2>&1; then
    success "SSH service enabled at boot"
  else
    error "Failed to enable SSH service"
    record_failure "openssh-server-enable"
    return 1
  fi

  info "Starting SSH service..."
  if sudo systemctl start ssh >>"$LOG_FILE" 2>&1; then
    success "SSH service started"
  else
    error "Failed to start SSH service"
    record_failure "openssh-server-start"
    return 1
  fi

  echo
  info "SSH service status:"
  if sudo systemctl status ssh --no-pager | tee -a "$LOG_FILE"; then
    :
  else
    warn "Could not display full SSH service status"
  fi

  if systemctl is-active --quiet ssh; then
    success "SSH service is active and running"
  else
    error "SSH service is not active"
    record_failure "openssh-server-active"
    return 1
  fi

  if systemctl is-enabled --quiet ssh 2>/dev/null; then
    success "SSH service is enabled"
  else
    warn "SSH service is not enabled"
    record_failure "openssh-server-enabled-check"
  fi

  info "Listening SSH sockets:"
  (sudo ss -tulpn 2>/dev/null | grep -E '(:22\s|sshd)' | tee -a "$LOG_FILE") || warn "Could not confirm SSH listener with ss"

  echo
  if command_exists ufw && sudo ufw status | grep -q "Status: active"; then
    warn "UFW is active and may block SSH access."

    if sudo ufw status | grep -Eq '(^|[[:space:]])22/tcp[[:space:]]'; then
      success "UFW already allows SSH on port 22/tcp"
    elif confirm "Allow SSH (port 22/tcp) through the firewall?" "Y"; then
      if sudo ufw allow 22/tcp >>"$LOG_FILE" 2>&1; then
        success "Allowed SSH through UFW firewall"
      else
        warn "Failed to update UFW rules for SSH"
        record_failure "ufw-ssh-rule"
      fi
    else
      warn "SSH may not be accessible remotely due to firewall rules."
    fi
  fi

  primary_ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  if [[ -n "$primary_ip" ]]; then
    info "To connect from another machine:"
    echo "  ssh ${STARTING_USER}@${primary_ip}"
  else
    warn "Could not determine the primary IP address automatically."
  fi

  echo
  if confirm "Apply basic SSH hardening now?" "N"; then
    sshd_backup="/etc/ssh/sshd_config.bak.$(date +%Y%m%d%H%M%S)"

    if sudo cp "$sshd_conf" "$sshd_backup" >>"$LOG_FILE" 2>&1; then
      success "Backed up sshd_config to $sshd_backup"
    else
      error "Failed to back up sshd_config"
      record_failure "sshd-config-backup"
      return 1
    fi

    if ! set_sshd_config_value PermitRootLogin no; then
      error "Failed to set PermitRootLogin"
      record_failure "sshd-permitrootlogin"
      return 1
    fi

    if ! set_sshd_config_value MaxAuthTries 3; then
      error "Failed to set MaxAuthTries"
      record_failure "sshd-maxauthtries"
      return 1
    fi

    success "Applied basic SSH hardening settings"

    if [[ -f "${STARTING_HOME}/.ssh/authorized_keys" ]]; then
      if confirm "Disable SSH password authentication and require keys only?" "N"; then
        if set_sshd_config_value PasswordAuthentication no \
          && set_sshd_config_value KbdInteractiveAuthentication no \
          && set_sshd_config_value ChallengeResponseAuthentication no; then
          success "Configured SSH for key-based authentication only"
        else
          error "Failed to apply key-only SSH authentication settings"
          record_failure "sshd-key-only-auth"
          return 1
        fi
      fi
    else
      warn "No ${STARTING_HOME}/.ssh/authorized_keys file detected; leaving password authentication enabled."
    fi

    info "Validating sshd configuration..."
    if sudo sshd -t >>"$LOG_FILE" 2>&1; then
      success "sshd configuration validation passed"
    else
      error "sshd configuration validation failed; restoring backup"
      sudo cp "$sshd_backup" "$sshd_conf" >>"$LOG_FILE" 2>&1 || true
      record_failure "sshd-config-validate"
      return 1
    fi

    info "Restarting SSH service after hardening..."
    if sudo systemctl restart ssh >>"$LOG_FILE" 2>&1; then
      success "SSH service restarted successfully"
    else
      error "Failed to restart SSH service after hardening"
      sudo cp "$sshd_backup" "$sshd_conf" >>"$LOG_FILE" 2>&1 || true
      sudo systemctl restart ssh >>"$LOG_FILE" 2>&1 || true
      record_failure "sshd-restart-hardened"
      return 1
    fi

    if systemctl is-active --quiet ssh; then
      success "SSH service is active after hardening"
    else
      error "SSH service is not active after hardening"
      record_failure "sshd-active-after-hardening"
      return 1
    fi
  fi
}

#### >>>>>>>> module: sections/17-timeshift.sh
# shellcheck shell=bash
# ============================================================================
# sections/17-timeshift.sh - Section 17 - Timeshift Snapshot / Rollback
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 30   (legacy section ID 17)
# Entry point   : section_17_timeshift_snapshot()   registered in SECTION_FUNCS[17]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Timeshift snapshot management: install if missing, show status and
# existing snapshots, detect the snapshot device and free space, create a
# new snapshot, and delete older snapshots by count. The first RSYNC
# snapshot can sit at 0% for a long time - that is normal.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 17 ----------
section_17_timeshift_snapshot() {
  show_section_header "Section 17 - Timeshift Snapshot / Rollback"

  local snapshot_tag snapshot_comment delete_count existing_count
  local timeshift_list_output="" timeshift_check_output="" timeshift_create_log=""
  local first_run_mode=false selected_device="" selected_path="" selected_mode="" free_space_human=""
  local run_id="" create_rc=0

  if ! command_exists timeshift; then
    if confirm "Timeshift is not installed. Install it now?" "Y"; then
      if pkg_install timeshift; then
        success "Installed Timeshift"
      else
        error "Failed to install Timeshift"
        record_failure "timeshift-install"
        return 1
      fi
    else
      warn "Skipped Timeshift installation."
      return 0
    fi
  fi

  info "Checking Timeshift status..."
  timeshift_check_output="$(sudo timeshift --check 2>&1 || true)"
  printf '%s\n' "$timeshift_check_output" | tee -a "$LOG_FILE" >/dev/null

  echo
  info "Existing Timeshift snapshots:"
  timeshift_list_output="$(sudo timeshift --list 2>&1 || true)"
  printf '%s\n' "$timeshift_list_output" | tee -a "$LOG_FILE"

  if grep -Fqi "First run mode (config file not found)" <<< "$timeshift_list_output"; then
    first_run_mode=true
    warn "Timeshift is in first-run mode and has not been fully configured yet."
    warn "The first RSYNC snapshot can take a long time and may appear to sit at 0.00% for quite a while."
  fi

  if grep -Fq "No snapshots found" <<< "$timeshift_list_output"; then
    warn "No snapshots were found on the selected Timeshift device yet."
  fi

  selected_device="$(awk -F': ' '/^Device[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"
  selected_path="$(awk -F': ' '/^Path[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"
  selected_mode="$(awk -F': ' '/^Mode[[:space:]]*:/{print $2; exit}' <<< "$timeshift_list_output")"

  if [[ -n "$selected_device" ]]; then
    info "Selected snapshot device : $selected_device"
  fi
  if [[ -n "$selected_path" ]]; then
    info "Snapshot path            : $selected_path"
    free_space_human="$(df -h "$selected_path" 2>/dev/null | awk 'NR==2 {print $4 " free of " $2}')"
    if [[ -n "$free_space_human" ]]; then
      info "Free space on device     : $free_space_human"
    fi
  fi
  if [[ -n "$selected_mode" ]]; then
    info "Snapshot mode            : $selected_mode"
  fi

  existing_count="$(grep -Ec '^>[[:space:]]|^[[:space:]]*[0-9]{4}-' <<< "$timeshift_list_output" || true)"
  info "Detected snapshot count: ${existing_count:-0}"

  echo
  info "Recommended flow:"
  echo "  1) Confirm the snapshot device/path above are correct"
  echo "  2) Create the first snapshot only when you are ready to let it run"
  echo "  3) Expect the first RSYNC snapshot to be much slower than later ones"

  if ! confirm "Create a new Timeshift snapshot now?" "Y"; then
    warn "Skipped snapshot creation."
  else
    ask "Snapshot tag [O]=On-demand or [B]=Boot (default O): " "O"
    snapshot_tag="$ASK_REPLY"
    snapshot_tag="${snapshot_tag:-O}"
    case "${snapshot_tag^^}" in
      B) snapshot_tag="B" ;;
      *) snapshot_tag="O" ;;
    esac

    ask "Snapshot comment [Workstation setup manual snapshot]: " "Workstation setup manual snapshot"

    snapshot_comment="$ASK_REPLY"
    snapshot_comment="${snapshot_comment:-Workstation setup manual snapshot}"

    echo
    if $first_run_mode; then
      warn "This appears to be your first Timeshift snapshot."
      warn "It may stay at 0.00% for several minutes while Timeshift scans and builds the initial RSYNC baseline."
    fi

    info "Creating Timeshift snapshot. Leave this running until Timeshift exits."
    run_id="$(date +%Y%m%d%H%M%S)"
    timeshift_create_log="/tmp/timeshift_create_${run_id}.log"
    : > "$timeshift_create_log"

    if sudo timeshift --create --comments "$snapshot_comment" --tags "$snapshot_tag" 2>&1 | tee -a "$LOG_FILE" "$timeshift_create_log"; then
      create_rc=0
    else
      create_rc=$?
    fi

    if (( create_rc != 0 )); then
      error "Timeshift snapshot command exited with a non-zero status."
      record_failure "timeshift-create"
      warn "Review the output above and $timeshift_create_log for the exact Timeshift error."
      return 1
    fi

    if grep -Eqi 'snapshot saved successfully|Tagged snapshot|created successfully|created new snapshot' "$timeshift_create_log"; then
      success "Timeshift snapshot created"
    else
      success "Timeshift command completed. Verifying snapshot list next."
    fi
  fi

  if confirm "Show Timeshift snapshots again now?" "Y"; then
    sudo timeshift --list 2>&1 | tee -a "$LOG_FILE" || true
  fi

  if confirm "Delete older snapshots by count?" "N"; then
    ask "How many oldest snapshots would you like to delete? [0]: " "0"
    delete_count="$ASK_REPLY"
    delete_count="${delete_count:-0}"
    if [[ "$delete_count" =~ ^[0-9]+$ ]] && (( delete_count > 0 )); then
      warn "Automated delete-by-count behavior varies across Timeshift builds."
      warn "Use the Timeshift GUI or 'sudo timeshift --delete' manually if you want tightly controlled cleanup."
    else
      info "No snapshots selected for deletion."
    fi
  fi

  echo
  warn "To restore a snapshot later, boot into a safe environment if needed and run: sudo timeshift --restore"
  success "Timeshift snapshot / rollback section completed."
}

#### >>>>>>>> module: sections/18-mounts-and-fstab.sh
# shellcheck shell=bash
# ============================================================================
# sections/18-mounts-and-fstab.sh - Section 18 - NFS/SMB Mounts and fstab Validation
# ============================================================================
#
# Menu category : Storage / Mounting (storage)
# Menu number   : 20   (legacy section ID 18)
# Entry point   : section_18_mounts_and_fstab()   registered in SECTION_FUNCS[18]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : network, full
#
# WHAT IT DOES
#
# Network storage: installs NFS/SMB (CIFS) helper packages, shows
# /etc/fstab, can build and test a new NFS or SMB mount, previews the
# proposed fstab line and appends it only after confirmation, and validates
# fstab with "mount -a". A bad fstab can prevent boot, hence the pre-change
# backup prompt.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 18 ----------
section_18_mounts_and_fstab() {
  show_section_header "Section 18 - NFS/SMB Mounts and fstab Validation"

  local mount_pkgs=(nfs-common cifs-utils)
  local mount_type="" remote_path="" mount_point="" options="" fstab_entry="" username="" password_file=""
  local smb_version="3.0"

  info "Installing mount helper packages..."
  if pkg_install "${mount_pkgs[@]}"; then
    success "Mount helper packages are installed"
  else
    warn "Some mount helper packages may not have installed cleanly"
    record_failure "mount-helper-packages"
  fi

  if [[ -f /etc/fstab ]]; then
    sudo cp /etc/fstab "/etc/fstab.bak.$(date +%Y%m%d%H%M%S)" >>"$LOG_FILE" 2>&1 || true
    success "Backed up /etc/fstab"
  fi

  echo
  info "Current /etc/fstab entries:"
  sudo grep -Ev '^[[:space:]]*#|^[[:space:]]*$' /etc/fstab 2>/dev/null | tee -a "$LOG_FILE" || true

  if ! confirm "Create and test a new network mount now?" "N"; then
    if confirm "Run fstab validation only with mount -a?" "Y"; then
      if sudo mount -a 2>&1 | tee -a "$LOG_FILE"; then
        success "mount -a completed"
      else
        warn "mount -a reported errors. Review the output above."
        record_failure "fstab-validation"
        return 1
      fi
    fi
    return 0
  fi

  ask "Choose mount type [nfs/smb] (default nfs): " "nfs"

  mount_type="$ASK_REPLY"
  mount_type="${mount_type:-nfs}"

  if [[ "$mount_type" == "smb" ]]; then
    ask "Enter SMB share (example //server/share): " ""
    remote_path="$ASK_REPLY"
    ask "Enter local mount point (example /mnt/share): " ""
    mount_point="$ASK_REPLY"
    ask "SMB username: " ""
    username="$ASK_REPLY"
    password_file="${STARTING_HOME}/.smbcredentials_$(date +%Y%m%d%H%M%S)"
    ask_secret "SMB password: "
    smb_password="$ASK_REPLY"
    echo
    if [[ -z "${remote_path:-}" || -z "${mount_point:-}" || -z "${username:-}" ]]; then
      error "SMB setup requires share path, mount point, and username."
      record_failure "smb-input"
      return 1
    fi
    printf 'username=%s\npassword=%s\n' "$username" "$smb_password" | run_as_user tee "$password_file" >/dev/null
    chmod 600 "$password_file"
    fix_user_file_ownership "$password_file"
    ask "SMB version to use [3.0]: " "3.0"
    smb_version="$ASK_REPLY"
    smb_version="${smb_version:-3.0}"
    options="credentials=${password_file},iocharset=utf8,uid=$(id -u "$STARTING_USER"),gid=$(id -g "$STARTING_USER"),vers=${smb_version},nofail,x-systemd.automount"
    fstab_entry="${remote_path} ${mount_point} cifs ${options} 0 0"
    sudo mkdir -p "$mount_point"
    info "Testing SMB mount..."
    if sudo mount -t cifs "$remote_path" "$mount_point" -o "$options" 2>&1 | tee -a "$LOG_FILE"; then
      success "SMB mount test succeeded"
      sudo umount "$mount_point" >>"$LOG_FILE" 2>&1 || true
    else
      error "SMB mount test failed"
      record_failure "smb-mount-test"
      return 1
    fi
  else
    ask "Enter NFS export (example 10.0.0.49:/mnt/data): " ""
    remote_path="$ASK_REPLY"
    ask "Enter local mount point (example /mnt/data): " ""
    mount_point="$ASK_REPLY"
    ask "NFS mount options [rw,noatime,hard,intr,nofail,x-systemd.automount]: " "rw,noatime,hard,intr,nofail,x-systemd.automount"
    options="$ASK_REPLY"
    options="${options:-rw,noatime,hard,intr,nofail,x-systemd.automount}"
    if [[ -z "${remote_path:-}" || -z "${mount_point:-}" ]]; then
      error "NFS setup requires export path and mount point."
      record_failure "nfs-input"
      return 1
    fi
    fstab_entry="${remote_path} ${mount_point} nfs ${options} 0 0"
    sudo mkdir -p "$mount_point"
    info "Testing NFS mount..."
    if sudo mount -t nfs -o "$options" "$remote_path" "$mount_point" 2>&1 | tee -a "$LOG_FILE"; then
      success "NFS mount test succeeded"
      sudo umount "$mount_point" >>"$LOG_FILE" 2>&1 || true
    else
      error "NFS mount test failed"
      record_failure "nfs-mount-test"
      return 1
    fi
  fi

  echo
  info "Proposed fstab entry:"
  echo "  $fstab_entry"

  if confirm "Append this entry to /etc/fstab?" "Y"; then
    if grep -Fqx "$fstab_entry" /etc/fstab 2>/dev/null; then
      success "That exact /etc/fstab entry already exists"
    else
      backup_file /etc/fstab || true
      if $DRY_RUN; then
        info "[DRY-RUN] Would append entry to /etc/fstab: $fstab_entry"
      else
        echo "$fstab_entry" | sudo tee -a /etc/fstab >/dev/null
      fi
      success "Appended entry to /etc/fstab"
    fi

    info "Validating /etc/fstab with mount -a..."
    if sudo mount -a 2>&1 | tee -a "$LOG_FILE"; then
      success "fstab validation succeeded"
    else
      error "fstab validation failed"
      record_failure "fstab-append-validate"
      warn "Review /etc/fstab and remove or correct the new entry if needed."
      return 1
    fi
  else
    warn "Skipped editing /etc/fstab. Test mount only was completed."
  fi
}

#### >>>>>>>> module: sections/19-dev-cli-tools.sh
# shellcheck shell=bash
# ============================================================================
# sections/19-dev-cli-tools.sh - Section 19 - Developer CLI Tools
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 25   (legacy section ID 19)
# Entry point   : section_19_dev_tools_profile()   registered in SECTION_FUNCS[19]
# Pre-change backup prompt : no
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Developer command-line tools: build-essential, python3 (+pip, venv, pipx),
# jq, yq, git-lfs, gh, ripgrep, fd-find, tmux, shellcheck, pre-commit and
# friends. Asks whether to install Node.js alone, Node.js + npm, or skip
# (Debian's Node pulls many dependencies), and optionally kubectl if the
# configured repos provide it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 19 ----------
section_19_dev_tools_profile() {
  show_section_header "Section 19 - Developer CLI Tools"

  local base_pkgs=(
    build-essential
    python3
    python3-pip
    python3-venv
    pipx
    jq
    yq
    git-lfs
    gh
    curl
    wget
    unzip
    zip
    ripgrep
    fd-find
    tmux
    shellcheck
    pre-commit
  )
  local installed_now=()
  local already_installed=()
  local failed_required=()
  local failed_optional=()
  local node_mode="skip"
  local reply=""
  local want_kubectl=false
  local node_requested=false

  dev_tool_cmd_exists() {
    command -v "$1" >/dev/null 2>&1
  }

  dev_tool_install_pkg() {
    local pkg="$1"
    local label="$2"
    local required_flag="${3:-required}"

    if pkg_installed "$pkg"; then
      success "Already installed: $label"
      already_installed+=("$label")
      return 0
    fi

    info "Installing package: $label"
    if pkg_install "$pkg" && pkg_installed "$pkg"; then
      success "Installed: $label"
      installed_now+=("$label")
      return 0
    fi

    warn "Failed to install: $label"
    if [[ "$required_flag" == "optional" ]]; then
      failed_optional+=("$label")
      record_optional_failure "$label"
    else
      failed_required+=("$label")
      record_failure "$label"
    fi
    return 1
  }

  verify_dev_tool() {
    local label="$1"
    local cmd="$2"
    if dev_tool_cmd_exists "$cmd"; then
      success "$label is installed"
    else
      warn "$label is not installed"
    fi
  }

  info "Installing developer CLI packages..."
  local pkg
  for pkg in "${base_pkgs[@]}"; do
    dev_tool_install_pkg "$pkg" "$pkg" "required" || true
  done

  if dev_tool_cmd_exists pipx; then
    run_as_user pipx ensurepath >>"$LOG_FILE" 2>&1 || true
    success "pipx path setup attempted"
  fi

  echo
  warn "Node.js from Debian/LMDE repositories can pull in a large dependency set."
  while true; do
    ask "Node.js install mode [1=Node.js only, 2=Node.js + npm, 3=Skip] (default 2): " "2"
    reply="$ASK_REPLY"
    reply="${reply:-2}"
    case "$reply" in
      1) node_mode="node_only"; node_requested=true; break ;;
      2) node_mode="node_and_npm"; node_requested=true; break ;;
      3) node_mode="skip"; break ;;
      *) warn "Invalid selection. Enter 1, 2, or 3." ;;
    esac
  done

  case "$node_mode" in
    node_only)
      if confirm "Proceed with Node.js only installation?" "Y"; then
        dev_tool_install_pkg nodejs "nodejs" "optional" || true
      fi
      ;;
    node_and_npm)
      if confirm "Proceed with Node.js + npm installation?" "Y"; then
        dev_tool_install_pkg nodejs "nodejs" "optional" || true
        dev_tool_install_pkg npm "npm" "optional" || true
      fi
      ;;
    *)
      info "Skipping Node.js installation by user choice."
      ;;
  esac

  if confirm "Install kubectl from distro repositories if available?" "N"; then
    want_kubectl=true
    if pkg_installed kubectl; then
      success "Already installed: kubectl"
      already_installed+=("kubectl")
    else
      info "Checking whether kubectl is available from configured repositories..."
      if apt-cache policy kubectl 2>/dev/null | awk '/Candidate:/ {print $2}' | grep -vq '(none)'; then
        dev_tool_install_pkg kubectl "kubectl" "optional" || true
      else
        warn "kubectl is not available from the currently configured repositories."
        failed_optional+=("kubectl (repo unavailable)")
        record_optional_failure "kubectl-repo-unavailable"
      fi
    fi
  fi

  echo
  info "Development tool verification:"
  verify_dev_tool "Python 3" python3
  verify_dev_tool "pipx" pipx
  verify_dev_tool "GitHub CLI" gh
  if $want_kubectl; then
    verify_dev_tool "kubectl" kubectl
  fi
  if $node_requested; then
    verify_dev_tool "Node.js" node
    [[ "$node_mode" == "node_and_npm" ]] && verify_dev_tool "npm" npm
  fi

  echo
  info "Development tool versions:"
  dev_tool_cmd_exists python3 && python3 --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists pip3 && pip3 --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists pipx && pipx --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists node && node --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists npm && npm --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists kubectl && kubectl version --client=true --output=yaml | head -n3 | tee -a "$LOG_FILE"
  dev_tool_cmd_exists gh && gh --version | head -n1 | tee -a "$LOG_FILE"

  echo
  section_result_summary "Section 19 - Developer CLI Tools" "${#failed_required[@]}" "${#failed_optional[@]}" "${#already_installed[@]}"

  if (( ${#failed_required[@]} > 0 )); then
    warn "Developer CLI tools completed with required package warnings."
  elif (( ${#failed_optional[@]} > 0 )); then
    warn "Developer CLI tools completed with optional package warnings."
  elif (( ${#installed_now[@]} > 0 )); then
    success "Developer CLI tools section completed."
  else
    warn "No new developer CLI tools were installed."
  fi
}

#### >>>>>>>> module: sections/20-diagnostics-bundle.sh
# shellcheck shell=bash
# ============================================================================
# sections/20-diagnostics-bundle.sh - Section 20 - System Diagnostics Bundle
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 33   (legacy section ID 20)
# Entry point   : section_20_system_diagnostics_bundle()   registered in SECTION_FUNCS[20]
# Pre-change backup prompt : no
# In build profiles       : basic, power, network, full
#
# WHAT IT DOES
#
# Collects a plain-text diagnostics bundle (OS info, firewall status,
# listening sockets, Timeshift list, package and service state...) into a
# folder and can pack it into a tar.gz to send to someone for
# troubleshooting.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 20 ----------
section_20_system_diagnostics_bundle() {
  show_section_header "Section 20 - System Diagnostics Bundle"

  local ts bundle_dir archive_file
  ts="$(date +%Y%m%d_%H%M%S)"
  bundle_dir="${STARTING_HOME}/Projects/system_diagnostics_${ts}"
  archive_file="${STARTING_HOME}/Projects/system_diagnostics_${ts}.tar.gz"

  ensure_dir "${STARTING_HOME}/Projects"
  mkdir -p "$bundle_dir"

  info "Collecting system diagnostics into: $bundle_dir"

  {
    echo "Generated: $(date)"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "OS: $OS_PRETTY_NAME"
    echo "Distro name: $DISTRO_NAME"
    echo "Distro family: $DISTRO_FAMILY"
    echo "Zorin: $IS_ZORIN"
    echo "Ageless overlay: $IS_AGELESS"
    echo "Kernel: $(uname -r)"
    echo "Architecture: $ARCH"
  } > "${bundle_dir}/summary.txt"

  uname -a > "${bundle_dir}/uname.txt" 2>&1 || true
  lsblk -f > "${bundle_dir}/lsblk.txt" 2>&1 || true
  df -hT > "${bundle_dir}/df_hT.txt" 2>&1 || true
  free -h > "${bundle_dir}/free_h.txt" 2>&1 || true
  ip addr > "${bundle_dir}/ip_addr.txt" 2>&1 || true
  ip route > "${bundle_dir}/ip_route.txt" 2>&1 || true
  resolvectl status > "${bundle_dir}/resolvectl_status.txt" 2>&1 || true
  systemctl --failed > "${bundle_dir}/systemctl_failed.txt" 2>&1 || true
  journalctl -p 3 -xb > "${bundle_dir}/journal_errors_boot.txt" 2>&1 || true
  dpkg -l > "${bundle_dir}/dpkg_l.txt" 2>&1 || true
  apt-cache policy > "${bundle_dir}/apt_cache_policy.txt" 2>&1 || true
  sudo ufw status verbose > "${bundle_dir}/ufw_status.txt" 2>&1 || true
  sudo ss -tulpn > "${bundle_dir}/ss_tulpn.txt" 2>&1 || true
  cp "$LOG_FILE" "${bundle_dir}/workstation_setup.log" 2>/dev/null || true
  [[ -f "$REPORT_FILE" ]] && cp "$REPORT_FILE" "${bundle_dir}/workstation_setup_report.txt" 2>/dev/null || true
  [[ -f "$FAILED_FILE" ]] && cp "$FAILED_FILE" "${bundle_dir}/workstation_failed_items.txt" 2>/dev/null || true

  if command_exists docker; then
    docker version > "${bundle_dir}/docker_version.txt" 2>&1 || true
    docker info > "${bundle_dir}/docker_info.txt" 2>&1 || true
    docker ps -a > "${bundle_dir}/docker_ps_a.txt" 2>&1 || true
  fi

  if command_exists flatpak; then
    flatpak list --system > "${bundle_dir}/flatpak_list_system.txt" 2>&1 || true
  fi

  if command_exists timeshift; then
    sudo timeshift --list > "${bundle_dir}/timeshift_list.txt" 2>&1 || true
  fi

  if command_exists code; then
    code --version > "${bundle_dir}/code_version.txt" 2>&1 || true
  fi

  if confirm "Create a compressed tar.gz archive of the diagnostics bundle?" "Y"; then
    tar -czf "$archive_file" -C "${STARTING_HOME}/Projects" "$(basename "$bundle_dir")" 2>>"$LOG_FILE" \
      && success "Diagnostics archive created: $archive_file" \
      || warn "Could not create diagnostics archive"
  fi

  fix_user_file_ownership "$bundle_dir"
  [[ -f "$archive_file" ]] && fix_user_file_ownership "$archive_file"

  success "Diagnostics bundle created at: $bundle_dir"
}

#### >>>>>>>> module: sections/21-validation-report.sh
# shellcheck shell=bash
# ============================================================================
# sections/21-validation-report.sh - Section 21 - Validation Report
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 34   (legacy section ID 21)
# Entry point   : section_21_validation_report()   registered in SECTION_FUNCS[21]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Audits what is installed and configured (packages, apps, services,
# firewall, settings, tool versions) and writes the human-readable report to
# REPORT_FILE (~/workstation_setup_report.txt) together with section status.
# Run it last; the first-run wizard does.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 21 ----------
section_21_validation_report() {

  show_section_header "Section 21 - Validation Report"

  detect_os

  {
    echo "Workstation Setup Report"
    echo "Generated: $(date)"
    echo
    echo "System"
    echo "------"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "OS: $OS_PRETTY_NAME"
    echo "Distro name: $DISTRO_NAME"
    echo "Distro family: $DISTRO_FAMILY"
    echo "Zorin: $IS_ZORIN"
    echo "Ageless overlay: $IS_AGELESS"
    echo "Architecture: $ARCH"
    echo "APT codename: $APT_CODENAME"
    echo "Docker distro: $DOCKER_DISTRO"
    echo "Java package target: $JAVA_PKG"
    echo

    echo "Command Checks"
echo "--------------"
for cmd in nala apt-get zsh flatpak docker brave-browser 1password winboat code ssh nmap iperf3 tcpdump brightnessctl xrandr ageless-linux-tool git rsync stow; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "$cmd: present ($(command -v "$cmd"))"
  else
    echo "$cmd: not found"
  fi
done

if dpkg -s ufw >/dev/null 2>&1; then
  echo "ufw: installed"
else
  echo "ufw: not installed"
fi

if command -v sshd >/dev/null 2>&1; then
  echo "sshd: present ($(command -v sshd))"
elif [[ -x /usr/sbin/sshd ]]; then
  echo "sshd: present (/usr/sbin/sshd)"
else
  echo "sshd: not found"
fi
echo

    echo "APT Packages"
    echo "------------"
    for pkg in zsh tlp ufw gufw timeshift okular pdfarranger kodi 1password nfs-common cifs-utils openssh-server openssh-client openssh-sftp-server btrfs-progs mdadm lvm2 smartmontools testdisk nmap tcpdump wireshark tshark iperf3 mtr bind9-dnsutils dnsutils snmp lldpd lnav multitail ccze grc brightnessctl x11-xserver-utils git rsync stow; do
      if pkg_installed "$pkg"; then
        echo "$pkg: installed"
      else
        echo "$pkg: not installed"
      fi
    done
    echo

    echo "Flatpak Apps"
    echo "------------"
    if command_exists flatpak; then
      sudo flatpak list --system --app --columns=application,name 2>/dev/null || true
    else
      echo "flatpak not installed"
    fi
    echo

    echo "Docker Repo"
    echo "-----------"
    if [[ -f /etc/apt/sources.list.d/docker.sources ]]; then
      cat /etc/apt/sources.list.d/docker.sources
    else
      echo "docker.sources not present"
    fi
    echo
    echo "Proxmox Toolkit"
    echo "---------------"
    [[ -d "${STARTING_HOME}/Projects/proxmox" ]] && echo "Projects/proxmox: present" || echo "Projects/proxmox: not present"
    [[ -f "${STARTING_HOME}/Projects/proxmox/commands_reference.txt" ]] && echo "commands_reference.txt: present" || echo "commands_reference.txt: not present"
    echo

    echo "Synology Toolkit"
    echo "----------------"
    [[ -d "/mnt/synology" ]] && echo "/mnt/synology: present" || echo "/mnt/synology: not present"
    [[ -f "${STARTING_HOME}/Projects/storage/synology_mount_templates.txt" ]] && echo "synology_mount_templates.txt: present" || echo "synology_mount_templates.txt: not present"
    echo

    echo "Docker Stacks"
    echo "-------------"
    [[ -d "${STARTING_HOME}/docker/stacks" ]] && find "${STARTING_HOME}/docker/stacks" -maxdepth 2 -name compose.yml -printf '%h
' 2>/dev/null || echo "No docker stacks directory found"
    command_exists docker && docker ps --format 'table {{.Names}}	{{.Status}}' 2>/dev/null || true
    echo

    echo "Network Toolkit"
    echo "---------------"
    [[ -d "${STARTING_HOME}/Projects/network-tools" ]] && ls -1 "${STARTING_HOME}/Projects/network-tools" 2>/dev/null || echo "Projects/network-tools: not present"
    echo

    echo "Logging / Diagnostics Toolkit"
    echo "-----------------------------"
    for cmd in lnav multitail ccze grc brightnessctl x11-xserver-utils git rsync stow; do
      if command -v "$cmd" >/dev/null 2>&1; then
        echo "$cmd: present ($(command -v "$cmd"))"
      else
        echo "$cmd: not found"
      fi
    done
    [[ -d "${STARTING_HOME}/Projects/logging-diagnostics" ]] && echo "logging diagnostics folder: ${STARTING_HOME}/Projects/logging-diagnostics"
    echo

    echo "Laptop Brightness / Backlight"
    echo "-----------------------------"
    if [[ -d /sys/class/backlight ]]; then
      echo "Backlight interfaces:"
      ls -1 /sys/class/backlight 2>/dev/null || true
      for bl in /sys/class/backlight/*; do
        [[ -d "$bl" ]] || continue
        echo "$(basename "$bl"): brightness=$(cat "$bl/brightness" 2>/dev/null || echo n/a) max=$(cat "$bl/max_brightness" 2>/dev/null || echo n/a) actual=$(cat "$bl/actual_brightness" 2>/dev/null || echo n/a)"
      done
    else
      echo "/sys/class/backlight not present"
    fi
    command -v brightnessctl >/dev/null 2>&1 && brightnessctl info 2>/dev/null || echo "brightnessctl not available or no controllable device detected"
    [[ -d "${STARTING_HOME}/Projects/display-brightness" ]] && echo "display-brightness folder: ${STARTING_HOME}/Projects/display-brightness"
    echo

    echo "Diagnostics Dashboard / Auto-Fix"
    echo "--------------------------------"
    if [[ -d "${STARTING_HOME}/Projects/system-health-dashboard" ]]; then
      echo "system-health-dashboard folder: ${STARTING_HOME}/Projects/system-health-dashboard"
      find "${STARTING_HOME}/Projects/system-health-dashboard" -maxdepth 3 -type f \( -name "dashboard.html" -o -name "dashboard.txt" -o -name "*.sh" \) 2>/dev/null | sort | tail -n 20
    else
      echo "system-health-dashboard folder: not present"
    fi
    echo



    echo "Ageless Linux Compatibility"
    echo "----------------------------"
    if [[ -f /etc/agelesslinux.conf ]]; then
      echo "/etc/agelesslinux.conf: present"
      grep -E '^(AGELESS_VERSION|AGELESS_BASE_NAME|AGELESS_BASE_ID|AGELESS_PERSISTENT)=' /etc/agelesslinux.conf 2>/dev/null || true
    else
      echo "/etc/agelesslinux.conf: not present"
    fi
    [[ -f /usr/local/sbin/ageless-linux-tool ]] && echo "ageless-linux-tool: installed" || echo "ageless-linux-tool: not installed"
    [[ -d /etc/ageless ]] && echo "/etc/ageless: present" || echo "/etc/ageless: not present"
    [[ -f /etc/os-release.pre-ageless ]] && echo "/etc/os-release.pre-ageless: present" || echo "/etc/os-release.pre-ageless: not present"
    echo
    echo "Firewall"
    echo "--------"
    sudo ufw status verbose 2>/dev/null || echo "ufw status unavailable"
    echo

    echo "Required Failed Items"
    echo "---------------------"
    if [[ -s "$REQUIRED_FAILED_FILE" ]]; then
      sort -u "$REQUIRED_FAILED_FILE"
    else
      echo "None recorded."
    fi
    echo

    echo "Optional Failed Items"
    echo "---------------------"
    if [[ -s "$OPTIONAL_FAILED_FILE" ]]; then
      sort -u "$OPTIONAL_FAILED_FILE"
    else
      echo "None recorded."
    fi
    echo

    echo "All Failed Items"
    echo "----------------"
    if [[ -s "$FAILED_FILE" ]]; then
      sort -u "$FAILED_FILE"
    else
      echo "None recorded."
    fi
    echo

    echo "SSH"
    echo "---"
    systemctl is-enabled ssh 2>/dev/null || echo "ssh enabled status unavailable"
    systemctl is-active ssh 2>/dev/null || echo "ssh active status unavailable"
    sudo ss -tulpn 2>/dev/null | grep -E '(:22\s|sshd)' || echo "ssh listener not confirmed"
    echo "Suggested SSH command:"
    if hostname -I 2>/dev/null | awk '{print $1}' | grep -q .; then
      echo "ssh ${STARTING_USER}@$(hostname -I | awk '{print $1}')"
    else
      echo "IP address unavailable"
    fi
    echo

    echo "Desktop Environment"
    echo "-------------------"
    detect_desktop_environment
    echo "Desktop environment: $DESKTOP_ENVIRONMENT"
    echo "Display server: $DISPLAY_SERVER"
    echo "File manager: $FILE_MANAGER"
    if [[ -f "${STARTING_HOME}/Projects/desktop-awareness/desktop_environment_report.txt" ]]; then
      echo "Desktop awareness report: ${STARTING_HOME}/Projects/desktop-awareness/desktop_environment_report.txt"
    fi
    echo


    echo "State Tracking"
    echo "--------------"
    echo "State snapshot: $STATE_FILE"
    echo "History file: $HISTORY_FILE"
    if [[ -f "$STATE_FILE" ]]; then
      echo "State file present: yes"
    else
      echo "State file present: no"
    fi
    if [[ -f "$HISTORY_FILE" ]]; then
      echo "History events: $(wc -l < "$HISTORY_FILE" 2>/dev/null || echo 0)"
    else
      echo "History events: 0"
    fi
    echo

    echo "Pre-Change Backups"
    echo "------------------"
    echo "Backup root: $PRECHANGE_BACKUP_DIR"
    if [[ -d "$PRECHANGE_BACKUP_DIR" ]]; then
      find "$PRECHANGE_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | tail -10 || true
    else
      echo "No pre-change backup directory found."
    fi
    echo

    echo "Dotfiles / Settings Sync"
    echo "------------------------"
    echo "Dotfiles root: ${STARTING_HOME}/Projects/dotfiles"
    if [[ -d "${STARTING_HOME}/Projects/dotfiles" ]]; then
      find "${STARTING_HOME}/Projects/dotfiles" -maxdepth 3 -type f 2>/dev/null | sort | head -50
    else
      echo "Dotfiles project: not present"
    fi
    echo
    echo "Notes"
    echo "-----"
    echo "- If Docker was installed and group membership was changed, log out/in before testing docker without sudo."
    echo "- If terminal font does not change, check your terminal profile font override."
    echo "- If Microsoft fonts failed, enable the needed optional repository components for your distro and rerun Section 5."
    echo "- WinBoat requires KVM support, Docker, Docker Compose v2, FreeRDP, and a working docker group setup."
    echo "- OpenSSH Server should show enabled and active when Section 16 completes successfully."
    echo "- Zorin OS 18+ is treated as Ubuntu-family for repo/package handling; Nemo sections may skip if Nemo is not installed."
    echo "- Timeshift snapshots, diagnostics bundles, and backup helpers are available in Sections 17, 20, 32, and 35."
    echo "- Logging / diagnostics tools including lnav are available in Section 28."
    echo "- If SSH is running but remote login fails, confirm UFW allows 22/tcp."
    echo "- Ansible Export Mode writes a migration scaffold to ~/Projects/workstation-ansible."
    echo "- Dotfiles / Settings Sync creates a safe local dotfiles scaffold in ~/Projects/dotfiles."
  } > "$REPORT_FILE"

  success "Report written to: $REPORT_FILE"
  echo
  cat "$REPORT_FILE"
}

#### >>>>>>>> module: sections/22-ansible-setup.sh
# shellcheck shell=bash
# ============================================================================
# sections/22-ansible-setup.sh - Section 22 - Ansible Automation Setup
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 26   (legacy section ID 22)
# Entry point   : section_22_ansible_setup()   registered in SECTION_FUNCS[22]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Installs Ansible from the distro repos (ansible, sshpass,
# python3-jmespath, python3-apt) - deliberately not from a PPA - and removes
# leftover Ansible PPA files from earlier runs. Optionally installs
# ansible-lint with pipx and creates a starter project in
# ~/Projects/ansible.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 22 ----------
section_22_ansible_setup() {
  show_section_header "Section 22 - Ansible Automation Setup"

  local ansible_pkgs=(ansible sshpass python3-jmespath python3-apt)
  local optional_pkgs=(ansible-lint)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local project_root="${STARTING_HOME}/Projects/ansible"
  local inventory_file="${project_root}/inventory.ini"
  local cfg_file="${project_root}/ansible.cfg"
  local ping_playbook="${project_root}/ping.yml"

  detect_os

  info "Using distro repositories for Ansible by default."
  warn "v43 uses distro repositories for Ansible by default across LMDE/Debian/Ubuntu/Zorin to avoid third-party PPA signing-policy issues."

  if [[ -f /etc/apt/sources.list.d/ansible.list || -f /usr/share/keyrings/ansible-archive-keyring.gpg ]]; then
    warn "Existing Ansible PPA files were detected from an earlier run."
    if confirm "Disable/remove the older Ansible PPA files before continuing?" "Y"; then
      backup_file /etc/apt/sources.list.d/ansible.list || true
      backup_file /usr/share/keyrings/ansible-archive-keyring.gpg || true
      if $DRY_RUN; then
        info "[DRY-RUN] Would remove Ansible PPA files"
      else
        sudo rm -f /etc/apt/sources.list.d/ansible.list /usr/share/keyrings/ansible-archive-keyring.gpg >>"$LOG_FILE" 2>&1 || true
      fi
      sudo_run_live "Update apt after removing Ansible PPA files" apt-get update || true
    fi
  fi

  install_package_group "Ansible Automation Setup" ansible_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  if command_exists ansible; then
    ansible --version | head -n3 | tee -a "$LOG_FILE"
  else
    error "Ansible command was not found after installation"
    record_failure "ansible-verify"
    return 1
  fi

  if confirm "Install or update ansible-lint with pipx instead of only the distro package?" "Y"; then
    if command_exists pipx || pkg_installed pipx; then
      run_as_user pipx install --force ansible-lint >>"$LOG_FILE" 2>&1 \
        && success "Installed/updated ansible-lint with pipx" \
        || warn "Could not install ansible-lint with pipx"
    else
      warn "pipx is not available. Run Section 19 first if you want pipx-managed automation tools."
    fi
  fi

  if confirm "Create a starter Ansible project in ${project_root}?" "Y"; then
    ensure_user_dirs "$project_root"
    write_user_template "$inventory_file" <<'EOT'
[local]
localhost ansible_connection=local

[linux]
# server1 ansible_host=192.168.1.10 ansible_user=bryan
EOT
    write_user_template "$cfg_file" <<'EOT'
[defaults]
inventory = ./inventory.ini
host_key_checking = False
retry_files_enabled = False
stdout_callback = yaml
EOT
    write_user_template "$ping_playbook" <<'EOT'
---
- name: Test Ansible connectivity
  hosts: all
  gather_facts: false
  tasks:
    - name: Ping host
      ansible.builtin.ping:
EOT
  fi

  echo
  section_result_summary "Section 22 - Ansible Automation Setup" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Ansible automation section completed."
}

#### >>>>>>>> module: sections/23-terraform-setup.sh
# shellcheck shell=bash
# ============================================================================
# sections/23-terraform-setup.sh - Section 23 - Terraform Setup
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 27   (legacy section ID 23)
# Entry point   : section_23_terraform_setup()   registered in SECTION_FUNCS[23]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Adds the official HashiCorp apt repo (apt.releases.hashicorp.com) for the
# detected codename, installs Terraform, and optionally creates
# ~/Projects/terraform-starter and runs terraform fmt + init in it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: hashicorp-key (pinned fingerprint).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 23 ----------
section_23_terraform_setup() {
  show_section_header "Section 23 - Terraform Setup"

  local keyring="/usr/share/keyrings/hashicorp-archive-keyring.gpg"
  local repo_file="/etc/apt/sources.list.d/hashicorp.list"
  local hashicorp_codename=""
  local project_root="${STARTING_HOME}/Projects/terraform-starter"
  local main_tf="${project_root}/main.tf"
  local gitignore_file="${project_root}/.gitignore"

  detect_os

  hashicorp_codename="$(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release 2>/dev/null || true)"
  if [[ -z "$hashicorp_codename" && "$DISTRO_FAMILY" == "ubuntu" ]]; then
    hashicorp_codename="$APT_CODENAME"
  fi

  if [[ -z "$hashicorp_codename" ]]; then
    case "$APT_CODENAME" in
      trixie) hashicorp_codename="noble" ;;
      bookworm) hashicorp_codename="jammy" ;;
      bullseye) hashicorp_codename="focal" ;;
      *) hashicorp_codename="$APT_CODENAME" ;;
    esac
  fi

  info "Configuring the official HashiCorp apt repository using codename: $hashicorp_codename"

  if ! sudo_run_live "Install Terraform repo prerequisites" apt-get install -y wget gpg ca-certificates; then
    record_failure "terraform-repo-prereqs"
    return 1
  fi

  backup_file "$keyring" || true
  backup_file "$repo_file" || true

  # Key id hashicorp-key in downloads.conf (pinned fingerprint).
  if ! ws_install_apt_key hashicorp-key "$keyring"; then
    error "Failed to download, verify or install the HashiCorp signing key"
    record_failure "terraform-signing-key"
    return 1
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write ${repo_file}"
  else
    echo "deb [arch=$(dpkg --print-architecture) signed-by=${keyring}] https://apt.releases.hashicorp.com ${hashicorp_codename} main" | sudo tee "$repo_file" >/dev/null
  fi

  if ! sudo_run_live "Update apt after adding the HashiCorp repository" apt-get update; then
    record_failure "terraform-repo-update"
    return 1
  fi

  if ! pkg_install terraform; then
    error "Failed to install Terraform"
    record_failure "terraform-install"
    return 1
  fi

  if command_exists terraform; then
    terraform version | head -n1 | tee -a "$LOG_FILE"
    success "Terraform command verified"
  else
    error "Terraform command was not found after installation"
    record_failure "terraform-verify"
    return 1
  fi

  if confirm "Create a starter Terraform project in ${project_root}?" "Y"; then
    run_as_user mkdir -p "$project_root" >>"$LOG_FILE" 2>&1 || true

    run_as_user bash -c 'cat > "$1" <<"EOF"
terraform {
  required_version = ">= 1.0.0"
}

locals {
  hostname = "terraform-control-node"
}

output "hostname" {
  value = local.hostname
}
EOF' _ "$main_tf" >>"$LOG_FILE" 2>&1 || true

    run_as_user bash -c 'cat > "$1" <<"EOF"
.terraform/
.terraform.lock.hcl
terraform.tfstate
terraform.tfstate.*
*.tfvars
*.tfplan
crash.log
EOF' _ "$gitignore_file" >>"$LOG_FILE" 2>&1 || true

    success "Created starter Terraform project: $project_root"
  fi

  if confirm "Run terraform fmt and terraform init in the starter project now?" "Y"; then
    if [[ -d "$project_root" ]]; then
      run_as_user terraform -chdir="$project_root" fmt >>"$LOG_FILE" 2>&1 || true
      if run_as_user terraform -chdir="$project_root" init 2>&1 | tee -a "$LOG_FILE"; then
        success "Terraform starter project initialized"
      else
        warn "Terraform init failed in the starter project"
        record_failure "terraform-init"
      fi
    else
      warn "Starter project does not exist yet. Skipping terraform init."
    fi
  fi
}

#### >>>>>>>> module: sections/24-proxmox-toolkit.sh
# shellcheck shell=bash
# ============================================================================
# sections/24-proxmox-toolkit.sh - Section 24 - Proxmox Toolkit
# ============================================================================
#
# Menu category : Full Infrastructure Toolkit (infrastructure)
# Menu number   : 22   (legacy section ID 24)
# Entry point   : section_24_proxmox_toolkit()   registered in SECTION_FUNCS[24]
# Pre-change backup prompt : no
# In build profiles       : devops, network, full
#
# WHAT IT DOES
#
# Proxmox admin helpers: installs openssh-client, sshpass, nfs-common,
# cifs-utils, jq, rsync, tmux, bridge-utils, netcat (optional
# python3-proxmoxer, libguestfs-tools). Creates ~/Projects/proxmox with a
# commands reference and quick-command scripts, and can append example SSH
# config entries for Proxmox hosts.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 24 ----------
section_24_proxmox_toolkit() {
  show_section_header "Section 24 - Proxmox Toolkit"

  local required_pkgs=(openssh-client sshpass nfs-common cifs-utils jq curl wget rsync tmux bridge-utils netcat-openbsd)
  local optional_pkgs=(python3-proxmoxer libguestfs-tools)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local prox_root="${STARTING_HOME}/Projects/proxmox"
  local ssh_config="${STARTING_HOME}/.ssh/config"

  install_package_group "Proxmox Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$prox_root" "$prox_root/scripts" "$prox_root/notes" "$prox_root/terraform"
  ensure_user_dirs "/mnt/proxmox-backups" "/mnt/proxmox-iso" "/mnt/proxmox-shares"

  if confirm "Append example SSH config entries for Proxmox hosts?" "Y"; then
    append_block_if_missing "$ssh_config" "# Added by workstation setup script - Proxmox" <<'EOF'

# Added by workstation setup script - Proxmox
Host proxmox-main
    HostName 192.168.1.10
    User root
    ServerAliveInterval 30
    IdentitiesOnly yes

Host proxmox-lab
    HostName 192.168.1.11
    User root
    ServerAliveInterval 30
    IdentitiesOnly yes
EOF
  fi

  write_user_template "$prox_root/commands_reference.txt" <<'EOF'
Proxmox quick reference
=======================
SSH:
  ssh root@proxmox-main
  ssh root@proxmox-lab

Common commands:
  pvesm status
  qm list
  pct list
  pveversion -v
  journalctl -u pveproxy -n 100

API examples:
  curl -k https://proxmox-main:8006/api2/json/version
EOF

  write_user_template "$prox_root/scripts/proxmox_quick_commands.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
ssh "${1:-root@proxmox-main}" 'hostname; pveversion; echo; qm list; echo; pct list; echo; pvesm status'
EOF
  if [[ ! "$DRY_RUN" == true ]]; then run_as_user chmod +x "$prox_root/scripts/proxmox_quick_commands.sh" >>"$LOG_FILE" 2>&1 || true; fi

  echo
  section_result_summary "Section 24 - Proxmox Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Proxmox toolkit section completed."
}

#### >>>>>>>> module: sections/25-synology-toolkit.sh
# shellcheck shell=bash
# ============================================================================
# sections/25-synology-toolkit.sh - Section 25 - Synology Toolkit
# ============================================================================
#
# Menu category : Storage / Mounting (storage)
# Menu number   : 21   (legacy section ID 25)
# Entry point   : section_25_synology_toolkit()   registered in SECTION_FUNCS[25]
# Pre-change backup prompt : no
# In build profiles       : network, full
#
# WHAT IT DOES
#
# Synology/NAS helpers: nfs-common, cifs-utils, rsync, btrfs-progs, mdadm,
# lvm2, smartmontools, testdisk, lm-sensors, ncdu, pv. Creates
# ~/Projects/storage with rsync backup/sync wrapper scripts that run with
# --dry-run first.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 25 ----------
section_25_synology_toolkit() {
  show_section_header "Section 25 - Synology Toolkit"

  local required_pkgs=(nfs-common cifs-utils rsync btrfs-progs mdadm lvm2 smartmontools testdisk lm-sensors ncdu tree pv curl wget)
  local optional_pkgs=()
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local storage_root="${STARTING_HOME}/Projects/storage"

  install_package_group "Synology Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$storage_root" "/mnt/synology" "/mnt/synology/media" "/mnt/synology/backups" "/mnt/synology/downloads"

  write_user_template "$storage_root/synology_mount_templates.txt" <<'EOF'
Synology mount templates
========================
NFS example:
  192.168.1.50:/volume1/media /mnt/synology/media nfs rw,noatime,hard,intr,nofail,x-systemd.automount 0 0

SMB example:
  //192.168.1.50/media /mnt/synology/media cifs credentials=$HOME/.smbcredentials_synology,iocharset=utf8,uid=1000,gid=1000,vers=3.0,nofail,x-systemd.automount 0 0
EOF

  write_user_template "$storage_root/rsync_synology_backup.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SRC="${1:-$HOME}"
DST="${2:-/mnt/synology/backups/home-backup}"
rsync -avh --delete --progress --dry-run "$SRC" "$DST"
EOF

  write_user_template "$storage_root/rsync_media_sync.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SRC="${1:-/mnt/synology/downloads}"
DST="${2:-/mnt/synology/media}"
rsync -avh --progress --dry-run "$SRC" "$DST"
EOF

  write_user_template "$storage_root/recovery_notes.txt" <<'EOF'
Storage recovery quick notes
============================
Commands to verify availability:
  mdadm --version
  btrfs --version
  lvm version
  testdisk /list
  smartctl --scan

Common checks:
  lsblk -f
  cat /proc/mdstat
  pvs
  vgs
  lvs
EOF
  if [[ ! "$DRY_RUN" == true ]]; then
    run_as_user chmod +x "$storage_root/rsync_synology_backup.sh" "$storage_root/rsync_media_sync.sh" >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  section_result_summary "Section 25 - Synology Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  success "Synology toolkit section completed."
}

#### >>>>>>>> module: sections/26-docker-stack-installer.sh
# shellcheck shell=bash
# ============================================================================
# sections/26-docker-stack-installer.sh - Section 26 - Home Lab Docker Stack Installer
# ============================================================================
#
# Menu category : Full Infrastructure Toolkit (infrastructure)
# Menu number   : 23   (legacy section ID 26)
# Entry point   : section_26_docker_stack_installer()   registered in SECTION_FUNCS[26]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : devops, media, full
#
# WHAT IT DOES
#
# Home-lab Docker stacks. Lets you choose stacks by number (for example
# Portainer), picks free ports (find_available_port), writes a compose.yml
# for each under ~/docker/stacks/<name>, optionally runs "docker compose up
# -d", and writes a URL/notes file. Offers to run Section 4 when Docker is
# missing.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 26 ----------
section_26_docker_stack_installer() {
  show_section_header "Section 26 - Home Lab Docker Stack Installer"

  local extra_pkgs=(jq curl wget)
  local optional_pkgs=()
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local docker_root="${STARTING_HOME}/docker/stacks"
  local selection=""
  local chosen=()
  local chosen_dirs=()
  local stack_urls=()
  local uid gid
  uid="$(id -u "$STARTING_USER")"
  gid="$(id -g "$STARTING_USER")"

  if ! command_or_pkg_present docker; then
    warn "Docker is not installed yet. Section 26 works best after Section 4."
    if confirm "Run Section 4 - Docker Repo Setup / Validation now?" "Y"; then
      run_registered_section 4
    fi
  fi

  if ! command_or_pkg_present docker; then
    error "Docker is still not available. Cannot continue with Docker stacks."
    record_failure "docker-stacks-docker-missing"
    return 1
  fi

  warn_if_docker_group_not_active
  install_package_group "Docker Stack Installer" extra_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$docker_root" "$docker_root/portainer" "$docker_root/watchtower" "$docker_root/uptime-kuma" "$docker_root/dozzle" "$docker_root/filebrowser" "$docker_root/flaresolverr"

  echo
  echo "Choose Docker stacks to generate (space-separated numbers):"
  echo "  1) Portainer"
  echo "  2) Watchtower"
  echo "  3) Uptime Kuma"
  echo "  4) Dozzle"
  echo "  5) Filebrowser"
  echo "  6) FlareSolverr"
  ask "Selection [1 3 4]: " "1 3 4"
  selection="$ASK_REPLY"
  selection="${selection:-1 3 4}"

  local portainer_port kuma_port dozzle_port filebrowser_port flaresolverr_port
  portainer_port="$(find_available_port 9000 9099 || echo 9000)"
  kuma_port="$(find_available_port 3001 3099 || echo 3001)"
  dozzle_port="$(find_available_port 8085 8185 || echo 8085)"
  filebrowser_port="$(find_available_port 8080 8180 || echo 8080)"
  flaresolverr_port="$(find_available_port 8191 8291 || echo 8191)"

  for item in $selection; do
    case "$item" in
      1) chosen+=("Portainer"); chosen_dirs+=("portainer"); stack_urls+=("Portainer: http://localhost:${portainer_port}"); write_compose_stack "$docker_root/portainer" <<EOT
services:
  portainer:
    image: portainer/portainer-ce:latest
    container_name: portainer
    restart: unless-stopped
    ports:
      - "${portainer_port}:9000"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - ./data:/data
EOT
      ;;
      2) chosen+=("Watchtower"); chosen_dirs+=("watchtower"); stack_urls+=("Watchtower: no web UI; check logs with docker logs watchtower"); write_compose_stack "$docker_root/watchtower" <<'EOT'
services:
  watchtower:
    image: ghcr.io/containrrr/watchtower:latest
    container_name: watchtower
    restart: unless-stopped
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
    command: --cleanup --interval 86400
EOT
      ;;
      3) chosen+=("Uptime Kuma"); chosen_dirs+=("uptime-kuma"); stack_urls+=("Uptime Kuma: http://localhost:${kuma_port}"); write_compose_stack "$docker_root/uptime-kuma" <<EOT
services:
  uptime-kuma:
    image: louislam/uptime-kuma:latest
    container_name: uptime-kuma
    restart: unless-stopped
    ports:
      - "${kuma_port}:3001"
    volumes:
      - ./data:/app/data
EOT
      ;;
      4) chosen+=("Dozzle"); chosen_dirs+=("dozzle"); stack_urls+=("Dozzle: http://localhost:${dozzle_port}"); write_compose_stack "$docker_root/dozzle" <<EOT
services:
  dozzle:
    image: amir20/dozzle:latest
    container_name: dozzle
    restart: unless-stopped
    ports:
      - "${dozzle_port}:8080"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
EOT
      ;;
      5)
        chosen+=("Filebrowser"); chosen_dirs+=("filebrowser"); stack_urls+=("Filebrowser: http://localhost:${filebrowser_port}")
        ensure_user_dirs "$docker_root/filebrowser/srv" "$docker_root/filebrowser/database" "$docker_root/filebrowser/config"
        if ! $DRY_RUN; then
          sudo chown -R "${uid}:${gid}" "$docker_root/filebrowser" >>"$LOG_FILE" 2>&1 || true
          sudo chmod -R u+rwX,g+rwX "$docker_root/filebrowser" >>"$LOG_FILE" 2>&1 || true
        fi
        write_compose_stack "$docker_root/filebrowser" <<EOT
services:
  filebrowser:
    image: filebrowser/filebrowser:latest
    container_name: filebrowser
    restart: unless-stopped
    user: "${uid}:${gid}"
    ports:
      - "${filebrowser_port}:80"
    volumes:
      - ./srv:/srv
      - ./database:/database
      - ./config:/config
    command: --database /database/filebrowser.db --config /config/settings.json --address 0.0.0.0
EOT
      ;;
      6) chosen+=("FlareSolverr"); chosen_dirs+=("flaresolverr"); stack_urls+=("FlareSolverr: http://localhost:${flaresolverr_port}  API: http://localhost:${flaresolverr_port}/v1"); write_compose_stack "$docker_root/flaresolverr" <<EOT
services:
  flaresolverr:
    image: ghcr.io/flaresolverr/flaresolverr:latest
    container_name: flaresolverr
    restart: unless-stopped
    ports:
      - "${flaresolverr_port}:8191"
    environment:
      - LOG_LEVEL=info
EOT
      ;;
      *) warn "Unknown Docker stack selection: $item" ;;
    esac
  done

  if [[ ${#chosen[@]} -eq 0 ]]; then
    warn "No Docker stacks selected."
    return 0
  fi

  write_url_note "$docker_root/stack_urls.txt" "$(printf '%s\n' "${stack_urls[@]}")"

  if confirm "Start only the selected/generated Docker stacks now with docker compose up -d?" "N"; then
    local stack
    for stack in "${chosen_dirs[@]}"; do
      [[ -f "$docker_root/$stack/compose.yml" ]] || continue
      if $DRY_RUN; then
        info "[DRY-RUN] Would start stack: $stack"
      else
        info "Starting Docker stack: $stack"
        (cd "$docker_root/$stack" && docker_compose_cmd pull && docker_compose_cmd up -d) >>"$LOG_FILE" 2>&1 \
          && success "Started Docker stack: $stack" \
          || warn "Could not start stack: $stack. Review: $docker_root/$stack/compose.yml and $LOG_FILE"
      fi
    done
  fi

  info "Generated Docker stacks: ${chosen[*]}"
  echo
  info "Access URLs / notes:"
  printf '  - %s\n' "${stack_urls[@]}"
  echo
  section_result_summary "Section 26 - Home Lab Docker Stack Installer" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  success "Docker stack installer section completed."
}

#### >>>>>>>> module: sections/27-network-engineer-toolkit.sh
# shellcheck shell=bash
# ============================================================================
# sections/27-network-engineer-toolkit.sh - Section 27 - Network Engineer Toolkit
# ============================================================================
#
# Menu category : Full Infrastructure Toolkit (infrastructure)
# Menu number   : 24   (legacy section ID 27)
# Entry point   : section_27_network_engineer_toolkit()   registered in SECTION_FUNCS[27]
# Pre-change backup prompt : no
# In build profiles       : devops, network, full
#
# WHAT IT DOES
#
# Network troubleshooting tools: nmap, tcpdump, wireshark/tshark, iperf3,
# mtr, traceroute, whois, snmp, expect, lldpd, ethtool, arp-scan, netcat,
# socat, telnet and more. Creates helper scripts in ~/Projects/network-tools
# (DNS check, ping test, port test, SNMP query) and optionally enables
# lldpd.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 27 ----------
section_27_network_engineer_toolkit() {
  show_section_header "Section 27 - Network Engineer Toolkit"

  local dns_pkg
  dns_pkg="$(pkg_name_dns_tools)"
  local required_pkgs=(nmap tcpdump wireshark tshark iperf3 mtr traceroute net-tools iputils-ping "$dns_pkg" whois snmp snmpd sshpass expect lldpd ethtool arp-scan netcat-openbsd telnet socat curl jq)
  local optional_pkgs=()
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local tools_root="${STARTING_HOME}/Projects/network-tools"

  install_package_group "Network Engineer Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$tools_root"

  write_user_template "$tools_root/network_quick_check.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
echo "Host: $(hostname)"
echo
ip -brief address
echo
ip route
echo
ss -tulpn | head -n 40
echo
ping -c 3 8.8.8.8 || true
echo
dig +short openai.com || true
EOT

  write_user_template "$tools_root/dns_test.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
DOMAIN="${1:-openai.com}"
echo "Testing DNS for: $DOMAIN"
for resolver in 1.1.1.1 8.8.8.8 9.9.9.9; do
  echo
  echo "Resolver: $resolver"
  dig @"$resolver" "$DOMAIN" +short || true
done
EOT

  write_user_template "$tools_root/latency_monitor.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
TARGET="${1:-8.8.8.8}"
ping "$TARGET"
EOT

  write_user_template "$tools_root/port_test.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
HOST="${1:?Usage: port_test.sh host port}"
PORT="${2:?Usage: port_test.sh host port}"
nc -vz "$HOST" "$PORT"
EOT

  write_user_template "$tools_root/snmp_walk_template.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
HOST="${1:-192.168.1.1}"
COMMUNITY="${2:-public}"
snmpwalk -v2c -c "$COMMUNITY" "$HOST" sysDescr
EOT

  if [[ ! "$DRY_RUN" == true ]]; then
    run_as_user chmod +x "$tools_root"/*.sh >>"$LOG_FILE" 2>&1 || true
  fi

  if command_exists systemctl && pkg_installed lldpd; then
    if confirm "Enable/start LLDP daemon for network discovery?" "Y"; then
      sudo systemctl enable --now lldpd >>"$LOG_FILE" 2>&1 \
        && success "lldpd enabled and started" \
        || warn "Could not enable/start lldpd"
    fi
  fi

  echo
  section_result_summary "Section 27 - Network Engineer Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  success "Network engineer toolkit section completed."
}

#### >>>>>>>> module: sections/28-logging-diagnostics-toolkit.sh
# shellcheck shell=bash
# ============================================================================
# sections/28-logging-diagnostics-toolkit.sh - Section 28 - Logging / Diagnostics Toolkit
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 31   (legacy section ID 28)
# Entry point   : section_28_logging_diagnostics_toolkit()   registered in SECTION_FUNCS[28]
# Pre-change backup prompt : no
# In build profiles       : power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Log reading tools: lnav, jq, curl, less (optional multitail, ccze, grc)
# plus helper scripts under ~/Projects/logging-diagnostics, including a
# container log helper.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 28 ----------
section_28_logging_diagnostics_toolkit() {
  show_section_header "Section 28 - Logging / Diagnostics Toolkit"

  local required_pkgs=(lnav jq curl less)
  local optional_pkgs=(multitail ccze grc)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local log_root="${STARTING_HOME}/Projects/logging-diagnostics"

  install_package_group "Logging / Diagnostics Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$log_root"

  write_user_template "$log_root/journal_errors.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
journalctl -p 3 -xb --no-pager
EOT

  write_user_template "$log_root/apt_dpkg_errors.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
sudo lnav /var/log/apt/history.log /var/log/apt/term.log /var/log/dpkg.log
EOT

  write_user_template "$log_root/docker_logs_helper.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
CONTAINER="${1:-}"
if [[ -z "$CONTAINER" ]]; then
  docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
  echo
  echo "Usage: $0 <container-name>"
  exit 0
fi
docker logs "$CONTAINER" --tail 200 -f
EOT

  write_user_template "$log_root/auth_log_review.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ -f /var/log/auth.log ]]; then
  sudo lnav /var/log/auth.log
else
  journalctl _COMM=sshd --no-pager | lnav
fi
EOT

  write_user_template "$log_root/logging_quick_reference.txt" <<'EOT'
Logging / diagnostics quick reference
=====================================
lnav examples:
  sudo lnav /var/log/syslog
  sudo lnav /var/log/apt/history.log /var/log/apt/term.log /var/log/dpkg.log
  journalctl -p 3 -xb --no-pager
  journalctl -u docker --since today

Docker logs:
  docker ps
  docker logs <container> --tail 100 -f

APT/dpkg repair clues:
  sudo dpkg --audit
  sudo apt-get install -f
EOT

  if [[ ! "$DRY_RUN" == true ]]; then
    run_as_user chmod +x "$log_root"/*.sh >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  section_result_summary "Section 28 - Logging / Diagnostics Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  [[ ${#failed_required[@]} -gt 0 ]] && warn "Required package failures: ${failed_required[*]}"
  [[ ${#failed_optional[@]} -gt 0 ]] && warn "Optional package failures: ${failed_optional[*]}"
  success "Logging / diagnostics toolkit section completed."
}

#### >>>>>>>> module: sections/29-media-download-toolkit.sh
# shellcheck shell=bash
# ============================================================================
# sections/29-media-download-toolkit.sh - Section 29 - Media / Download Power Toolkit
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 17   (legacy section ID 29)
# Entry point   : section_29_media_download_power_toolkit()   registered in SECTION_FUNCS[29]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# Media/download tooling: yt-dlp, ffmpeg, mediainfo, jq, aria2 (optional
# handbrake-cli, atomicparsley, python3-mutagen). Creates the folder layout
# (~/Projects/media-tools with scripts/config, ~/Downloads/Media,
# ~/Downloads/Temp, a JDownloader folder) and example scripts.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 29 ----------
section_29_media_download_power_toolkit() {
  show_section_header "Section 29 - Media / Download Power Toolkit"

  local required_pkgs=(yt-dlp ffmpeg mediainfo jq aria2)
  local optional_pkgs=(handbrake-cli atomicparsley python3-mutagen)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local media_root="${STARTING_HOME}/Projects/media-tools"
  local scripts_dir="${media_root}/scripts"
  local config_dir="${media_root}/config"
  local jd_dir="${STARTING_HOME}/Downloads/JDownloader"
  local media_dir="${STARTING_HOME}/Downloads/Media"
  local temp_dir="${STARTING_HOME}/Downloads/Temp"
  local aria2_dir="${STARTING_HOME}/.aria2"

  info "Installing media and download toolkit packages..."
  install_package_group "Media / Download Power Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  info "Creating media/download folder layout..."
  ensure_user_dirs "${STARTING_HOME}/Downloads" "$jd_dir" "$media_dir" "$temp_dir" "$media_root" "$scripts_dir" "$config_dir" "$aria2_dir"

  write_user_template "$scripts_dir/yt-dlp-best.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url> [extra yt-dlp args...]" >&2
  exit 1
fi
yt-dlp \
  -f "bestvideo+bestaudio/best" \
  --merge-output-format mp4 \
  --embed-metadata \
  --embed-thumbnail \
  --add-metadata \
  --no-playlist \
  "$@"
EOT

  write_user_template "$scripts_dir/yt-dlp-audio.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url> [extra yt-dlp args...]" >&2
  exit 1
fi
yt-dlp -x --audio-format mp3 --audio-quality 0 "$@"
EOT

  write_user_template "$scripts_dir/convert-to-mp4.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 ]]; then
  echo "Usage: $(basename "$0") <input-file> <output-file.mp4>" >&2
  exit 1
fi
ffmpeg -i "$1" -c:v libx264 -preset fast -crf 23 -c:a aac "$2"
EOT

  write_user_template "$scripts_dir/media-info.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") <media-file>" >&2
  exit 1
fi
mediainfo "$1"
EOT

  write_user_template "$scripts_dir/flaresolverr-test.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") <url>" >&2
  exit 1
fi
curl -sS -X POST http://localhost:8192/v1 \
  -H "Content-Type: application/json" \
  -d "{\"cmd\":\"request.get\",\"url\":\"$1\"}" | jq .
EOT

  write_user_template "$scripts_dir/aria2-download.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url-or-metalink> [extra aria2c args...]" >&2
  exit 1
fi
aria2c --conf-path="$HOME/.aria2/aria2.conf" "$@"
EOT

  write_user_template "$aria2_dir/aria2.conf" <<'EOT'
continue=true
max-connection-per-server=16
split=16
min-split-size=1M
max-concurrent-downloads=3
file-allocation=none
summary-interval=60
EOT

  write_user_template "$media_root/jdownloader_optimization.txt" <<'EOT'
JDownloader optimization notes for LMDE 7 + v41

Recommended JDownloader settings:
1. Settings > Account Manager
   - Add premium accounts such as Real-Debrid where applicable.
   - Keep premium accounts enabled and preferred.

2. Settings > Downloads
   - Max simultaneous downloads: 2 to 5
   - Max chunks per download: 4 to 8 for most premium/direct links
   - Download folder suggestion: ~/Downloads/JDownloader

3. Settings > LinkGrabber
   - Enable clipboard monitoring if you want auto-capture.
   - Enable deep decrypt analysis for stubborn links.
   - Use auto-confirm only if you trust the sources you are collecting from.

4. Settings > Reconnect
   - Disable reconnect when using Real-Debrid or premium resolvers.

5. Captcha / browser workflow
   - Use Brave with the MyJDownloader browser extension for Cloudflare/login/cookie-heavy sites.
   - FlareSolverr is useful as an assist tool, but JDownloader does not have a native global FlareSolverr setting.
EOT

  write_user_template "$media_root/real-debrid-workflow.txt" <<'EOT'
Real-Debrid + JDownloader workflow

1. Open JDownloader > Settings > Account Manager > Add.
2. Search for real-debrid.com and add the account.
3. If normal login fails, use the Real-Debrid API token from your account page where supported by the plugin.
4. Paste supported host links or magnet links into JDownloader.
5. JDownloader should resolve supported links through Real-Debrid and download direct/premium links.

Best practices:
- Keep reconnect disabled.
- Prefer 2 to 5 simultaneous downloads.
- Use 4 to 8 chunks per download as a starting point.
- If a link does not use Real-Debrid, confirm the account is enabled and the host is supported.
EOT

  write_user_template "$media_root/browser-to-jd-guide.txt" <<'EOT'
Brave Browser + MyJDownloader workflow

Recommended setup:
1. Create a dedicated Brave profile called Bryan Downloads.
2. Install the MyJDownloader browser extension in that profile.
3. Log into the same MyJDownloader account inside JDownloader and the browser extension.
4. For protected sites, open the page in Brave, complete any browser challenge, then send links to JDownloader from the extension.

For stubborn sites:
- Temporarily lower Brave Shields for that specific site.
- Keep cookies/session data in the dedicated download profile.
- Use FlareSolverr test helper only for troubleshooting or extracting challenge-solved responses.
EOT

  write_user_template "$media_root/media_folder_layout.txt" <<EOT
Recommended folder layout created by Section 29:

${STARTING_HOME}/Downloads/JDownloader
${STARTING_HOME}/Downloads/Media
${STARTING_HOME}/Downloads/Temp
${STARTING_HOME}/Projects/media-tools
${STARTING_HOME}/Projects/media-tools/scripts
${STARTING_HOME}/Projects/media-tools/config

Suggested use:
- JDownloader default folder: ${STARTING_HOME}/Downloads/JDownloader
- Temporary downloads: ${STARTING_HOME}/Downloads/Temp
- Finished media/manual organization: ${STARTING_HOME}/Downloads/Media
EOT

  if ! $DRY_RUN; then
    run_as_user chmod +x \
      "$scripts_dir/yt-dlp-best.sh" \
      "$scripts_dir/yt-dlp-audio.sh" \
      "$scripts_dir/convert-to-mp4.sh" \
      "$scripts_dir/media-info.sh" \
      "$scripts_dir/flaresolverr-test.sh" \
      "$scripts_dir/aria2-download.sh" >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  info "Media / Download Power Toolkit paths:"
  echo "  Scripts        : $scripts_dir"
  echo "  JDownloader dir: $jd_dir"
  echo "  Media dir      : $media_dir"
  echo "  Temp dir       : $temp_dir"
  echo "  aria2 config   : $aria2_dir/aria2.conf"

  echo
  info "Quick examples:"
  echo "  $scripts_dir/yt-dlp-best.sh 'https://example.com/video'"
  echo "  $scripts_dir/yt-dlp-audio.sh 'https://example.com/video'"
  echo "  $scripts_dir/convert-to-mp4.sh input.mkv output.mp4"
  echo "  $scripts_dir/flaresolverr-test.sh 'https://example.com'"

  section_result_summary "Section 29 - Media / Download Power Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"

  if ((${#failed_required[@]} > 0)); then
    warn "Media toolkit completed with required package failures: ${failed_required[*]}"
    return 1
  fi

  if ((${#failed_optional[@]} > 0)); then
    warn "Optional media packages failed or were unavailable: ${failed_optional[*]}"
  fi

  success "Media / Download Power Toolkit section completed."
}

#### >>>>>>>> module: sections/30-laptop-brightness.sh
# shellcheck shell=bash
# ============================================================================
# sections/30-laptop-brightness.sh - Section 30 - Laptop Brightness / Backlight Toolkit
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 13   (legacy section ID 30)
# Entry point   : section_30_laptop_brightness_backlight_toolkit()   registered in SECTION_FUNCS[30]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Laptop backlight support: detects /sys/class/backlight devices, installs
# brightnessctl, tests 80% brightness, optionally adds the user to the video
# group, and optionally adds or replaces a GRUB acpi_backlight parameter
# (needs a reboot and can make things worse on some hardware, hence the
# pre-change backup prompt).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 30 ----------
section_30_laptop_brightness_backlight_toolkit() {
  show_section_header "Section 30 - Laptop Brightness / Backlight Toolkit"

  local required_pkgs=(brightnessctl x11-xserver-utils)
  local optional_pkgs=()
  local installed_now=()
  local skipped=()
  local failed_required=()
  local failed_optional=()
  local display_root="${STARTING_HOME}/Projects/display-brightness"
  local scripts_dir="${display_root}/scripts"
  local backlight_dirs=()
  local bl="" name="" current="" max="" actual="" answer=""

  install_package_group "Laptop Brightness / Backlight Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$display_root" "$scripts_dir"

  echo
  info "Detecting kernel backlight interfaces under /sys/class/backlight..."
  if compgen -G "/sys/class/backlight/*" >/dev/null; then
    for bl in /sys/class/backlight/*; do
      [[ -d "$bl" ]] || continue
      backlight_dirs+=("$bl")
      name="$(basename "$bl")"
      current="$(cat "$bl/brightness" 2>/dev/null || echo "n/a")"
      max="$(cat "$bl/max_brightness" 2>/dev/null || echo "n/a")"
      actual="$(cat "$bl/actual_brightness" 2>/dev/null || echo "n/a")"
      echo "  - ${name}: brightness=${current}, actual=${actual}, max=${max}"
    done
  else
    warn "No /sys/class/backlight interfaces were found. This can happen on some GPU/driver combinations."
    record_optional_failure "backlight-interface-not-found"
  fi

  echo
  info "brightnessctl device information:"
  if command_exists brightnessctl; then
    brightnessctl info 2>&1 | tee -a "$LOG_FILE" || warn "brightnessctl could not read a backlight device."
  fi

  echo
  if confirm "Test setting brightness to 80% with brightnessctl now?" "N"; then
    if sudo brightnessctl set 80% 2>&1 | tee -a "$LOG_FILE"; then
      success "brightnessctl set 80% completed."
    else
      warn "brightnessctl set 80% failed. This is often permissions or driver/backlight mapping."
      record_failure "brightnessctl-set-test"
    fi
  fi

  echo
  if ! id -nG "$STARTING_USER" 2>/dev/null | tr ' ' '\n' | grep -Fxq video; then
    warn "User ${STARTING_USER} is not currently in the video group."
    if confirm "Add ${STARTING_USER} to the video group for brightness/backlight access?" "Y"; then
      if sudo usermod -aG video "$STARTING_USER" >>"$LOG_FILE" 2>&1; then
        success "Added ${STARTING_USER} to the video group. Log out/in or reboot for this to fully apply."
      else
        warn "Could not add ${STARTING_USER} to the video group."
        record_failure "video-group-add"
      fi
    fi
  else
    success "User ${STARTING_USER} is already in the video group."
  fi

  write_user_template "$scripts_dir/brightness-info.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail

echo "Backlight interfaces:"
if compgen -G "/sys/class/backlight/*" >/dev/null; then
  for bl in /sys/class/backlight/*; do
    [[ -d "$bl" ]] || continue
    echo "--- $(basename "$bl") ---"
    printf 'brightness: '; cat "$bl/brightness" 2>/dev/null || true
    printf 'actual    : '; cat "$bl/actual_brightness" 2>/dev/null || true
    printf 'max       : '; cat "$bl/max_brightness" 2>/dev/null || true
  done
else
  echo "No /sys/class/backlight entries found."
fi

echo
echo "brightnessctl:"
brightnessctl info 2>/dev/null || true

echo
echo "Current displays:"
xrandr --verbose 2>/dev/null | awk '/ connected/{print $1}' || true
EOT
  run_as_user chmod +x "$scripts_dir/brightness-info.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$scripts_dir/set-brightness.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
level="${1:-80%}"
if command -v brightnessctl >/dev/null 2>&1; then
  brightnessctl set "$level"
else
  echo "brightnessctl is not installed." >&2
  exit 1
fi
EOT
  run_as_user chmod +x "$scripts_dir/set-brightness.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$scripts_dir/xrandr-brightness.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
level="${1:-0.85}"
out="${2:-}"
if [[ -z "$out" ]]; then
  out="$(xrandr --verbose | awk '/ connected/{print $1; exit}')"
fi
if [[ -z "$out" ]]; then
  echo "Could not detect a connected xrandr output." >&2
  exit 1
fi
xrandr --output "$out" --brightness "$level"
echo "Set software brightness for $out to $level"
EOT
  run_as_user chmod +x "$scripts_dir/xrandr-brightness.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$display_root/backlight_troubleshooting_guide.txt" <<'EOT'
Laptop Brightness / Backlight Troubleshooting Guide
===================================================

Recommended order:
1. Inspect interfaces:
   ~/Projects/display-brightness/scripts/brightness-info.sh

2. Try hardware backlight control:
   brightnessctl info
   brightnessctl set 80%
   brightnessctl set +10%
   brightnessctl set 10%-

3. If permission is denied, add your user to the video group and reboot/log out-in:
   sudo usermod -aG video "$USER"

4. If brightness keys move the slider but the panel brightness does not change, test one GRUB backlight parameter at a time:
   acpi_backlight=native
   acpi_backlight=vendor
   acpi_backlight=video
   acpi_backlight=none

5. After changing GRUB:
   sudo update-grub
   sudo reboot

6. Software fallback only darkens the image and does not change real panel backlight power:
   ~/Projects/display-brightness/scripts/xrandr-brightness.sh 0.85

Rollback GRUB change:
- Edit /etc/default/grub and remove the acpi_backlight=... parameter.
- Run sudo update-grub and reboot.
- A timestamped backup is created before this script changes /etc/default/grub.
EOT

  echo
  warn "GRUB acpi_backlight changes require a reboot and can improve or worsen brightness behavior depending on laptop/GPU firmware."
  warn "Try only one parameter at a time. The safest first test is usually acpi_backlight=native; vendor/video/none are fallback tests."
  if confirm "Add or replace a GRUB acpi_backlight parameter now?" "N"; then
    echo "Choose one parameter to apply:"
    echo "  1) acpi_backlight=native  - often best first test on modern laptops"
    echo "  2) acpi_backlight=vendor  - prefer vendor driver such as thinkpad_acpi/asus/wmi"
    echo "  3) acpi_backlight=video   - force ACPI video backlight interface"
    echo "  4) acpi_backlight=none    - disable ACPI backlight interface"
    echo "  5) remove existing acpi_backlight parameter"
    ask "Selection [1-5]: " ""
    answer="$ASK_REPLY"
    local param=""
    case "$answer" in
      1) param="acpi_backlight=native" ;;
      2) param="acpi_backlight=vendor" ;;
      3) param="acpi_backlight=video" ;;
      4) param="acpi_backlight=none" ;;
      5) param="" ;;
      *) warn "Invalid selection. Skipping GRUB change."; param="__skip__" ;;
    esac

    if [[ "$param" != "__skip__" ]]; then
      local grub_file="/etc/default/grub"
      if [[ ! -f "$grub_file" ]]; then
        warn "$grub_file not found; cannot apply GRUB parameter."
        record_failure "grub-file-missing-brightness"
      else
        backup_file "$grub_file" || true
        if $DRY_RUN; then
          info "[DRY-RUN] Would update GRUB_CMDLINE_LINUX_DEFAULT with ${param:-no acpi_backlight parameter}"
        else
          sudo python3 - "$grub_file" "$param" <<'PYGRUB'
import re, sys
path, param = sys.argv[1], sys.argv[2]
text = open(path, encoding='utf-8').read()
pattern = re.compile(r'^(GRUB_CMDLINE_LINUX_DEFAULT=)(["\'])(.*?)(\2)', re.M)
match = pattern.search(text)
if not match:
    text += '\nGRUB_CMDLINE_LINUX_DEFAULT="{}"\n'.format(param)
else:
    prefix, quote, value, suffix = match.groups()
    parts = [part for part in value.split() if not part.startswith('acpi_backlight=')]
    if param:
        parts.append(param)
    new = prefix + quote + ' '.join(parts) + quote
    text = pattern.sub(new, text, count=1)
open(path, 'w', encoding='utf-8').write(text)
PYGRUB
          if sudo update-grub 2>&1 | tee -a "$LOG_FILE"; then
            success "Updated GRUB. Reboot is required to test the brightness behavior."
          else
            warn "update-grub failed. Review $LOG_FILE."
            record_failure "update-grub-brightness"
          fi
        fi
      fi
    fi
  fi

  echo
  info "Useful commands:"
  echo "  brightnessctl info"
  echo "  brightnessctl set 80%"
  echo "  ${scripts_dir}/brightness-info.sh"
  echo "  ${scripts_dir}/xrandr-brightness.sh 0.85"
  echo
  section_result_summary "Section 30 - Laptop Brightness / Backlight Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  success "Laptop Brightness / Backlight Toolkit section completed."
}

#### >>>>>>>> module: sections/31-desktop-environment.sh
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

#### >>>>>>>> module: sections/32-diagnostics-dashboard-autofix.sh
# shellcheck shell=bash
# ============================================================================
# sections/32-diagnostics-dashboard-autofix.sh - Section 32 - Diagnostics Dashboard / Auto-Fix
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 32   (legacy section ID 32)
# Entry point   : section_32_diagnostics_dashboard_autofix()   registered in SECTION_FUNCS[32]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Collects a system health dashboard (including an HTML page) and then
# offers repair actions one at a time - never silently: dpkg --configure -a
# / apt -f, upgrade pending packages, clean apt cache, reset failed systemd
# units, restart Docker, validate fstab with mount -a.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 32 ----------
section_32_diagnostics_dashboard_autofix() {
  show_section_header "Section 32 - Diagnostics Dashboard / Auto-Fix"

  # This section is intentionally conservative. It collects a readable health
  # dashboard first, then offers small repair actions one-by-one. Risky fixes are
  # not applied silently.
  detect_os

  local ts dashboard_dir html_file txt_file scripts_dir
  local required_failed=()
  local optional_failed=()
  local skipped=()
  ts="$(date +%Y%m%d_%H%M%S)"
  dashboard_dir="${STARTING_HOME}/Projects/system-health-dashboard/health_${ts}"
  scripts_dir="${STARTING_HOME}/Projects/system-health-dashboard/scripts"
  html_file="${dashboard_dir}/dashboard.html"
  txt_file="${dashboard_dir}/dashboard.txt"

  ensure_user_dirs \
    "${STARTING_HOME}/Projects/system-health-dashboard" \
    "$dashboard_dir" \
    "$scripts_dir"

  info "Collecting system health data into: $dashboard_dir"

  # Collect core system health data. Commands are allowed to fail because some
  # systems do not have every service/tool installed.
  {
    echo "System Health Dashboard"
    echo "Generated: $(date)"
    echo
    echo "System"
    echo "------"
    echo "User: $STARTING_USER"
    echo "Home: $STARTING_HOME"
    echo "OS: ${OS_PRETTY_NAME:-unknown}"
    echo "Distro: ${DISTRO_NAME:-unknown}"
    echo "Distro family: ${DISTRO_FAMILY:-unknown}"
    echo "Kernel: $(uname -r)"
    echo "Architecture: ${ARCH:-unknown}"
    echo

    echo "Disk Usage"
    echo "----------"
    df -hT 2>/dev/null || true
    echo

    echo "Memory"
    echo "------"
    free -h 2>/dev/null || true
    echo

    echo "Failed systemd Units"
    echo "--------------------"
    systemctl --failed --no-pager 2>/dev/null || true
    echo

    echo "Critical Boot Journal Entries"
    echo "-----------------------------"
    journalctl -p 3 -xb --no-pager 2>/dev/null | tail -n 80 || true
    echo

    echo "APT / DPKG Audit"
    echo "----------------"
    dpkg --audit 2>/dev/null || true
    apt-get check 2>&1 || true
    echo

    echo "Networking"
    echo "----------"
    ip -brief addr 2>/dev/null || true
    echo
    ip route 2>/dev/null || true
    echo

    echo "Listening Ports"
    echo "---------------"
    sudo ss -tulpn 2>/dev/null || ss -tulpn 2>/dev/null || true
    echo

    echo "Docker"
    echo "------"
    if command_exists docker; then
      docker version 2>/dev/null || sudo docker version 2>/dev/null || true
      echo
      docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || true
    else
      echo "Docker command not found."
    fi
    echo

    echo "Mounts / fstab Validation Preview"
    echo "---------------------------------"
    findmnt --verify 2>&1 || true
    echo

    echo "Large Home Directories"
    echo "----------------------"
    du -h --max-depth=1 "$STARTING_HOME" 2>/dev/null | sort -h | tail -n 20 || true
  } > "$txt_file"

  # Write a simple local HTML dashboard. This avoids requiring a web server and
  # gives you a quick browser-readable health view.
  {
    echo '<!doctype html><html><head><meta charset="utf-8">'
    echo '<title>System Health Dashboard</title>'
    echo '<style>body{font-family:system-ui,Arial,sans-serif;margin:2rem;line-height:1.4} pre{background:#111;color:#eee;padding:1rem;border-radius:8px;overflow:auto} h1{margin-bottom:.2rem}.muted{color:#666}</style>'
    echo '</head><body>'
    echo '<h1>System Health Dashboard</h1>'
    echo "<p class=\"muted\">Generated: $(date)</p>"
    echo '<pre>'
    sed 's/\&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' "$txt_file"
    echo '</pre>'
    echo '</body></html>'
  } > "$html_file"

  fix_user_file_ownership "${STARTING_HOME}/Projects/system-health-dashboard" || true

  # Create helper scripts so future diagnostics are repeatable without opening
  # the full setup script.
  write_user_template "${scripts_dir}/health-dashboard-refresh.sh" <<'EOF_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
out="$HOME/Projects/system-health-dashboard/quick_health_$(date +%Y%m%d_%H%M%S).txt"
mkdir -p "$(dirname "$out")"
{
  echo "Quick Health Report - $(date)"
  echo
  echo "== systemctl --failed =="
  systemctl --failed --no-pager || true
  echo
  echo "== journal critical/errors this boot =="
  journalctl -p 3 -xb --no-pager | tail -n 100 || true
  echo
  echo "== disk =="
  df -hT || true
  echo
  echo "== apt/dpkg =="
  dpkg --audit || true
  apt-get check 2>&1 || true
  echo
  echo "== listening ports =="
  ss -tulpn || true
} > "$out"
echo "Wrote: $out"
EOF_SCRIPT
  run_as_user chmod +x "${scripts_dir}/health-dashboard-refresh.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "${scripts_dir}/safe-auto-fix.sh" <<'EOF_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
sudo dpkg --configure -a
sudo apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold
sudo apt-get update
sudo systemctl reset-failed || true
echo "Basic safe repair actions completed."
EOF_SCRIPT
  run_as_user chmod +x "${scripts_dir}/safe-auto-fix.sh" >>"$LOG_FILE" 2>&1 || true

  echo
  info "Dashboard files created:"
  echo "  Text : $txt_file"
  echo "  HTML : $html_file"
  echo "  Tools: $scripts_dir"

  # Guided auto-fix actions. Each action is gated behind a prompt so the section
  # can be used as a diagnostic dashboard without changing the system.
  echo
  info "Optional safe auto-fix actions"
  warn "Each action will ask before it changes anything."

  if confirm "Run dpkg --configure -a and apt-get install -f repair now?" "N"; then
    wait_for_apt_lock || required_failed+=("apt-lock")
    sudo DEBIAN_FRONTEND=noninteractive dpkg --configure -a 2>&1 | tee -a "$LOG_FILE" || required_failed+=("dpkg-configure")
    wait_for_apt_lock || required_failed+=("apt-lock")
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -f -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold 2>&1 | tee -a "$LOG_FILE" || required_failed+=("apt-fix-broken")

    # After the dpkg/apt repair step, apt may still report packages that are
    # "not upgraded". That usually means the repair was clean but there are
    # normal pending upgrades. Offer to upgrade them here before moving on to
    # cleanup/autoremove so the dashboard repair flow can complete the update.
    info "Checking for pending package upgrades after apt repair..."
    if sudo_run_live "Update apt package lists before upgrade check" apt-get update; then
      local pending_upgrade_count=0
      pending_upgrade_count="$(apt list --upgradable 2>/dev/null | awk 'NR>1 {count++} END {print count+0}')"

      if [[ "${pending_upgrade_count:-0}" -gt 0 ]]; then
        warn "Detected ${pending_upgrade_count} package(s) still pending upgrade."
        if confirm "Upgrade the ${pending_upgrade_count} pending package(s) before continuing?" "Y"; then
          if sudo_run_live "Run apt full-upgrade for pending packages" apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade; then
            success "Pending package upgrade completed."
          else
            warn "Pending package upgrade failed or was interrupted."
            required_failed+=("apt-full-upgrade")
          fi
        else
          skipped+=("apt-full-upgrade")
        fi
      else
        success "No pending package upgrades detected after apt repair."
      fi
    else
      warn "Could not refresh apt metadata before checking pending upgrades."
      optional_failed+=("apt-update-before-upgrade-check")
    fi
  else
    skipped+=("apt-dpkg-repair")
  fi

  if confirm "Clean apt package cache and remove unused packages?" "N"; then
    if $DRY_RUN; then
      info "[DRY-RUN] Would run apt-get autoremove and autoclean"
    else
      wait_for_apt_lock || optional_failed+=("apt-lock")
      sudo apt-get autoremove -y 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("apt-autoremove")
      sudo apt-get autoclean -y 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("apt-autoclean")
    fi
  else
    skipped+=("apt-cleanup")
  fi

  if command_exists systemctl && confirm "Reset failed systemd unit state?" "N"; then
    sudo systemctl reset-failed >>"$LOG_FILE" 2>&1 || optional_failed+=("systemctl-reset-failed")
  else
    skipped+=("systemctl-reset-failed")
  fi

  if command_exists docker && confirm "Restart Docker service if it is installed?" "N"; then
    sudo systemctl restart docker >>"$LOG_FILE" 2>&1 || optional_failed+=("docker-restart")
    if systemctl is-active --quiet docker; then
      success "Docker service is active after restart."
    else
      warn "Docker service is not active after restart."
    fi
  else
    skipped+=("docker-restart")
  fi

  if confirm "Validate fstab and run mount -a?" "N"; then
    findmnt --verify 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("findmnt-verify")
    sudo mount -a 2>&1 | tee -a "$LOG_FILE" || optional_failed+=("mount-a")
  else
    skipped+=("fstab-mount-a")
  fi

  if confirm "Open the HTML dashboard now?" "Y"; then
    if command_exists xdg-open; then
      run_as_user xdg-open "$html_file" >>"$LOG_FILE" 2>&1 &
    else
      warn "xdg-open is not available. Open manually: $html_file"
    fi
  fi

  echo
  section_result_summary "Section 32 - Diagnostics Dashboard / Auto-Fix" "${#required_failed[@]}" "${#optional_failed[@]}" "${#skipped[@]}"

  if ((${#required_failed[@]} > 0)); then
    warn "Diagnostics Dashboard completed with required repair warnings: ${required_failed[*]}"
    return 1
  fi

  if ((${#optional_failed[@]} > 0)); then
    warn "Diagnostics Dashboard completed with optional repair warnings: ${optional_failed[*]}"
  else
    success "Diagnostics Dashboard / Auto-Fix section completed."
  fi
}

#### >>>>>>>> module: sections/33-ageless-linux.sh
# shellcheck shell=bash
# ============================================================================
# sections/33-ageless-linux.sh - Section 33 - Ageless Linux Compatibility Toolkit
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 37   (legacy section ID 33)
# Entry point   : section_33_ageless_linux_toolkit()   registered in SECTION_FUNCS[33]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : privacy, full
#
# WHAT IT DOES
#
# Compatibility toolkit for the "Ageless Linux" OS-identity overlay. It
# installs a helper tool (ageless-linux-tool, kept as assets/ageless-linux-tool.sh) and can run it. The
# tool can rewrite /etc/os-release and /etc/lsb-release (originals saved as
# *.pre-ageless), create /etc/ageless metadata, neutralize systemd userdb
# entries, install a persistent timer, and revert everything. Always dry-run
# first.
#
# Why it matters for the rest of the script: detect_os (lib/80) has special
# handling when /etc/os-release says ID=ageless, and this is the riskiest
# section, so the profiles place it last.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the helper tool, which moved to assets/ ----



# ---------- Section 33 ----------
section_33_ageless_linux_toolkit() {
  show_section_header "Section 33 - Ageless Linux Compatibility Toolkit"

  local tool_path="/usr/local/sbin/ageless-linux-tool"
  local project_dir="${STARTING_HOME}/Projects/ageless-linux"
  local local_copy="${project_dir}/ageless-linux-tool"
  local notes_file="${project_dir}/README.txt"
  local choice=""

  warn "This section can rewrite /etc/os-release and create /etc/ageless metadata."
  warn "Use dry-run first. Reboot or fully log out/in after applying userdb changes."
  warn "This is a technical compatibility tool, not legal advice."

  if ! command_exists python3; then
    warn "python3 is recommended for safe JSON userdb merging. Installing it now."
    pkg_install python3 || record_optional_failure "ageless-python3"
  fi

  ensure_user_dirs "$project_dir"

  info "Installing managed Ageless Linux helper: $tool_path"
  if ! $DRY_RUN; then
    # The helper tool is a real file (assets/ageless-linux-tool.sh, embedded by
    # build.sh in the single-file build) installed root:root 0755.
    if ! install_asset ageless-linux-tool.sh "$tool_path" 0755; then
      error "Could not install $tool_path"
      return 1
    fi
    sudo cp "$tool_path" "$local_copy" 2>/dev/null || true
    fix_user_file_ownership "$local_copy"
    success "Installed $tool_path"
  else
    info "[DRY-RUN] Would write $tool_path and $local_copy"
  fi

  if ! $DRY_RUN; then
    cat > "$notes_file" <<'EOF'
Ageless Linux Compatibility Toolkit

Recommended workflow:
  1. Dry-run: sudo ageless-linux-tool --dry-run
  2. Apply: sudo ageless-linux-tool --accept
  3. Optional persistent timer: sudo ageless-linux-tool --accept --persistent
  4. Revert: sudo ageless-linux-tool --revert

This helper preserves base OS metadata so the workstation setup script can still detect LMDE, Ubuntu, or Zorin after /etc/os-release is changed. Reboot or fully log out/in after applying userdb changes. This is a technical compatibility helper, not legal advice.
EOF
    fix_user_file_ownership "$notes_file"
    success "Wrote notes: $notes_file"
  fi

  while true; do
    echo
    echo "Ageless Linux options:"
    echo " 1) Analyze / dry-run Ageless compatibility"
    echo " 2) Apply Ageless compatibility setup"
    echo " 3) Apply Ageless compatibility setup with persistent timer"
    echo " 4) Revert Ageless compatibility setup"
    echo " 5) Show notes"
    echo " 6) Back"
    ask_menu "Select an option [1-6]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1)
        if sudo "$tool_path" --dry-run; then
          success "Ageless dry-run completed. No changes were made."
        else
          warn "Ageless dry-run returned an error. Review output above."
        fi
        press_enter
        ;;
      2)
        if sudo "$tool_path" --accept; then
          success "Ageless compatibility setup applied. Reboot or fully log out/in."
        else
          warn "Ageless compatibility setup returned an error. Review output above."
        fi
        press_enter
        ;;
      3)
        if sudo "$tool_path" --accept --persistent; then
          success "Ageless compatibility setup with persistent timer applied. Reboot or fully log out/in."
        else
          warn "Ageless persistent setup returned an error. Review output above."
        fi
        press_enter
        ;;
      4)
        if sudo "$tool_path" --revert; then
          success "Ageless compatibility setup reverted. Reboot or fully log out/in."
        else
          warn "Ageless revert returned an error. Review output above."
        fi
        press_enter
        ;;
      5)
        [[ -f "$notes_file" ]] && sed -n '1,160p' "$notes_file" || warn "Notes file not found."
        press_enter
        ;;
      6) break ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done

  success "Ageless Linux Compatibility Toolkit section completed."
}

#### >>>>>>>> module: sections/34-state-history.sh
# shellcheck shell=bash
# ============================================================================
# sections/34-state-history.sh - Section 34 - State Tracking / Install History
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 35   (legacy section ID 34)
# Entry point   : section_34_state_tracking_install_history()   registered in SECTION_FUNCS[34]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Read-only viewer for state tracking: shows where state.json/history.jsonl
# live, a summary of section results, and the most recent history events.
# Can export the state bundle (lib/30).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 34 ----------
section_34_state_tracking_install_history() {
  show_section_header "Section 34 - State Tracking / Install History"

  state_write_snapshot

  info "State tracking files:"
  echo "  State snapshot : $STATE_FILE"
  echo "  Event history  : $HISTORY_FILE"
  echo "  Export folder  : $STATE_EXPORT_DIR"
  echo

  if [[ -f "$STATE_FILE" ]]; then
    info "Current state summary:"
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$STATE_FILE" <<'PY_STATE_SUMMARY' || true
import json, sys
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    data=json.load(f)
summary=data.get('summary', {})
print(f"  Complete : {summary.get('complete', 0)}")
print(f"  Failed   : {summary.get('failed', 0)}")
print(f"  Running  : {summary.get('running', 0)}")
print(f"  Pending  : {summary.get('pending', 0)}")
print(f"  Run ID   : {data.get('run_id', '')}")
PY_STATE_SUMMARY
    else
      sed -n '1,40p' "$STATE_FILE"
    fi
  else
    warn "State snapshot does not exist yet."
  fi

  echo
  info "Most recent install-history events:"
  if [[ -s "$HISTORY_FILE" ]]; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$HISTORY_FILE" <<'PY_STATE_HISTORY' || true
import json, sys
from collections import deque
rows=deque(maxlen=20)
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    for line in f:
        line=line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            continue
for row in rows:
    sid=row.get('section_id') or '-'
    label=row.get('label') or row.get('event') or '-'
    result=row.get('result') or '-'
    dur=row.get('duration_seconds', 0)
    ts=row.get('timestamp', '')
    event=row.get('event', '')
    print(f"  {ts} | {event:13} | {sid:>2} | {result:8} | {dur}s | {label}")
PY_STATE_HISTORY
    else
      tail -20 "$HISTORY_FILE"
    fi
  else
    warn "No history events recorded yet."
  fi

  echo
  if confirm "Export state/history bundle now?" "N"; then
    state_export_bundle
  fi

  success "State tracking / install history section completed."
}

#### >>>>>>>> module: sections/35-backup-before-changes.sh
# shellcheck shell=bash
# ============================================================================
# sections/35-backup-before-changes.sh - Section 35 - Backup Before Major Changes
# ============================================================================
#
# Menu category : System Health / Security Check (health)
# Menu number   : 36   (legacy section ID 35)
# Entry point   : section_35_backup_before_major_changes()   registered in SECTION_FUNCS[35]
# Pre-change backup prompt : no
# In build profiles       : basic, power, devops, network, media, privacy, full
#
# WHAT IT DOES
#
# Manual versions of the automatic safety net: create a pre-change config
# backup bundle (lib/50) and/or a Timeshift snapshot, list the sections that
# trigger automatic backup prompts, and show recent backup archives.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 35 ----------
section_35_backup_before_major_changes() {
  show_section_header "Section 35 - Backup Before Major Changes"

  local required_failed=()
  local optional_failed=()
  local skipped=()

  info "This section creates quick rollback support before major changes."
  echo "It creates a compressed config backup bundle under: ${PRECHANGE_BACKUP_DIR}"
  echo "It can also create an optional Timeshift snapshot when Timeshift is installed/configured."
  echo

  if confirm "Create a manual pre-change config backup bundle now?" "Y"; then
    create_prechange_backup_bundle "35" "manual backup before major changes" || required_failed+=("manual-prechange-backup")
  else
    skipped+=("manual-prechange-backup")
    warn "Skipped manual config backup bundle."
  fi

  if command_exists timeshift; then
    if confirm "Create a manual Timeshift snapshot now?" "N"; then
      local comment="Manual pre-change snapshot from workstation setup Section 35"
      if $DRY_RUN; then
        info "[DRY-RUN] Would run: sudo timeshift --create --comments '$comment' --tags O"
      elif sudo timeshift --create --comments "$comment" --tags O 2>&1 | tee -a "$LOG_FILE"; then
        success "Manual Timeshift snapshot completed."
      else
        warn "Manual Timeshift snapshot failed or was interrupted."
        optional_failed+=("timeshift-manual-snapshot")
        record_optional_failure "timeshift-manual-snapshot"
      fi
    else
      skipped+=("timeshift-manual-snapshot")
    fi
  else
    warn "Timeshift is not installed; skipping Timeshift snapshot option."
    skipped+=("timeshift-not-installed")
  fi

  echo
  info "Risk-aware automatic backup prompts are enabled for these sections:"
  echo "  1  - System Update & Upgrade"
  echo "  4  - Docker Repo Setup / Validation"
  echo "  10 - Firewall (UFW)"
  echo "  16 - OpenSSH Server"
  echo "  18 - NFS/SMB Mounts and fstab Validation"
  echo "  22 - Ansible Automation Setup"
  echo "  23 - Terraform Setup"
  echo "  26 - Home Lab Docker Stack Installer"
  echo "  30 - Laptop Brightness / Backlight Toolkit"
  echo "  32 - Diagnostics Dashboard / Auto-Fix"
  echo "  33 - Ageless Linux Compatibility Toolkit"

  echo
  if [[ -d "$PRECHANGE_BACKUP_DIR" ]]; then
    info "Recent pre-change backup archives:"
    find "$PRECHANGE_BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gz' -printf '  %TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | tail -10 || true
  fi

  section_result_summary "Section 35 - Backup Before Major Changes" "${#required_failed[@]}" "${#optional_failed[@]}" "${#skipped[@]}"

  if ((${#required_failed[@]} > 0)); then
    warn "Backup section completed with required warnings: ${required_failed[*]}"
    return 1
  fi

  success "Backup Before Major Changes section completed."
}

#### >>>>>>>> module: sections/36-ansible-export.sh
# shellcheck shell=bash
# ============================================================================
# sections/36-ansible-export.sh - Section 36 - Ansible Export Mode
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 28   (legacy section ID 36)
# Entry point   : section_36_ansible_export_mode()   registered in SECTION_FUNCS[36]
# Pre-change backup prompt : no
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Exports an Ansible project skeleton under ~/Projects so this interactive
# Bash script can gradually be replaced by repeatable playbooks. It does not
# replace the Bash script; the script stays the interactive front end.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 36 ----------
section_36_ansible_export_mode() {
  show_section_header "Section 36 - Ansible Export Mode"

  # This section does not replace the Bash setup script. It exports a clean
  # Ansible project skeleton that can gradually become the repeatable engine
  # behind this workstation framework. The Bash script remains the interactive
  # launcher/bootstrapper.

  local project_root="${STARTING_HOME}/Projects/workstation-ansible"
  local inventory_dir="${project_root}/inventory"
  local group_vars_dir="${project_root}/group_vars"
  local host_vars_dir="${project_root}/host_vars"
  local playbooks_dir="${project_root}/playbooks"
  local docs_dir="${project_root}/docs"
  local scripts_dir="${project_root}/scripts"
  local roles_dir="${project_root}/roles"
  local required_pkgs=(ansible sshpass python3-apt python3-jmespath jq)
  local optional_pkgs=(ansible-lint yamllint)
  local installed_now=()
  local skipped=()
  local failed_required=()
  local failed_optional=()
  local role

  info "Creating Ansible export project at: ${project_root}"

  if confirm "Install/verify local Ansible packages before exporting?" "Y"; then
    install_package_group "Ansible Export Mode" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  else
    warn "Skipped Ansible package installation. Export files will still be created."
  fi

  ensure_user_dirs \
    "$project_root" \
    "$inventory_dir" \
    "$group_vars_dir" \
    "$host_vars_dir" \
    "$playbooks_dir" \
    "$docs_dir" \
    "$scripts_dir" \
    "$roles_dir"

  local roles=(
    base_system
    terminal_ui
    gui_enhancements
    applications_productivity
    storage_mounting
    external_automation
    infrastructure_toolkit
    diagnostics_security
    media_download
    backup_recovery
    privacy_finish
  )

  for role in "${roles[@]}"; do
    ensure_user_dirs "$roles_dir/$role/tasks" "$roles_dir/$role/defaults" "$roles_dir/$role/handlers" "$roles_dir/$role/templates" "$roles_dir/$role/files"
    write_user_template "$roles_dir/$role/tasks/main.yml" <<EOF
---
# Role: $role
# Purpose:
#   Placeholder generated by workstation setup v58.
#   Move tested Bash section logic into this role gradually.
#
# Suggested next step:
#   Replace this debug task with idempotent Ansible tasks.

- name: "$role placeholder"
  ansible.builtin.debug:
    msg: "Role $role is present. Add tasks here when ready."
EOF
    write_user_template "$roles_dir/$role/defaults/main.yml" <<EOF
---
# Defaults for $role.
# Add role-specific variables here.
EOF
  done

  write_user_template "$project_root/ansible.cfg" <<'EOF'
[defaults]
inventory = inventory/inventory.ini
roles_path = roles
stdout_callback = yaml
host_key_checking = False
retry_files_enabled = False
interpreter_python = auto_silent

[privilege_escalation]
become = True
become_method = sudo
become_ask_pass = False
EOF

  write_user_template "$inventory_dir/inventory.ini" <<EOF
[workstations]
localhost ansible_connection=local ansible_python_interpreter=/usr/bin/python3

[linux_desktops:children]
workstations
EOF

  detect_os || true
  detect_desktop_environment || true

  write_user_template "$group_vars_dir/all.yml" <<EOF
---
# Generated by ${SCRIPT_NAME} on $(date)
# These variables are intentionally simple so the export can be reused.

workstation_user: "${STARTING_USER}"
workstation_home: "${STARTING_HOME}"
workstation_download_dir: "${DOWNLOAD_DIR}"
workstation_log_file: "${LOG_FILE}"
workstation_report_file: "${REPORT_FILE}"

# Toggle sets can be wired into roles later.
enable_base_system: true
enable_terminal_ui: true
enable_gui_enhancements: true
enable_applications_productivity: true
enable_storage_mounting: true
enable_external_automation: true
enable_infrastructure_toolkit: true
enable_diagnostics_security: true
enable_media_download: true
enable_backup_recovery: true
enable_privacy_finish: false
EOF

  write_user_template "$host_vars_dir/localhost.yml" <<EOF
---
# Local system facts captured by the Bash framework.

detected_os_pretty_name: "${OS_PRETTY_NAME}"
detected_os_id: "${OS_ID}"
detected_os_name: "${OS_NAME}"
detected_os_version_id: "${OS_VERSION_ID}"
detected_os_codename: "${APT_CODENAME}"
detected_distro_family: "${DISTRO_FAMILY}"
detected_distro_name: "${DISTRO_NAME}"
detected_architecture: "${ARCH}"
detected_desktop_environment: "${DESKTOP_ENVIRONMENT:-unknown}"
detected_file_manager: "${FILE_MANAGER:-unknown}"
detected_display_server: "${DISPLAY_SERVER:-unknown}"
is_lmde: ${IS_LMDE}
is_ubuntu: ${IS_UBUNTU}
is_zorin: ${IS_ZORIN}
is_ageless: ${IS_AGELESS}
EOF

  write_user_template "$playbooks_dir/site.yml" <<'EOF'
---
- name: Bryan workstation bootstrap export
  hosts: linux_desktops
  gather_facts: true

  roles:
    - role: base_system
      when: enable_base_system | bool
    - role: terminal_ui
      when: enable_terminal_ui | bool
    - role: gui_enhancements
      when: enable_gui_enhancements | bool
    - role: applications_productivity
      when: enable_applications_productivity | bool
    - role: storage_mounting
      when: enable_storage_mounting | bool
    - role: external_automation
      when: enable_external_automation | bool
    - role: infrastructure_toolkit
      when: enable_infrastructure_toolkit | bool
    - role: diagnostics_security
      when: enable_diagnostics_security | bool
    - role: media_download
      when: enable_media_download | bool
    - role: backup_recovery
      when: enable_backup_recovery | bool
    - role: privacy_finish
      when: enable_privacy_finish | bool
EOF

  write_user_template "$scripts_dir/run-local.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ansible-playbook playbooks/site.yml
EOF
  if ! $DRY_RUN; then
    chmod +x "$scripts_dir/run-local.sh"
    fix_user_file_ownership "$scripts_dir/run-local.sh"
  fi

  write_user_template "$scripts_dir/check.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ansible-inventory --list >/dev/null
ansible-playbook playbooks/site.yml --check --diff
EOF
  if ! $DRY_RUN; then
    chmod +x "$scripts_dir/check.sh"
    fix_user_file_ownership "$scripts_dir/check.sh"
  fi

  write_user_template "$docs_dir/section-to-role-map.md" <<'EOF'
# Bash Section to Ansible Role Map

This export is a migration scaffold. Keep the Bash script as the interactive
launcher while moving mature, repeatable logic into Ansible roles over time.

| Bash Sections | Ansible Role |
|---|---|
| 0, 1, 2, 3, 4 | base_system |
| 5, 6, 7, 8, 9 | terminal_ui |
| 11, 12, 30, 31 | gui_enhancements |
| 13, 14, 15, 29 | applications_productivity |
| 18, 25 | storage_mounting |
| 19, 22, 23, 36 | external_automation |
| 24, 26, 27 | infrastructure_toolkit |
| 10, 16, 20, 21, 28, 32, 34 | diagnostics_security |
| 17, 35 | backup_recovery |
| 33 | privacy_finish |

## Recommended migration order

1. Start with package-only sections.
2. Move template/file generation sections next.
3. Move risky system mutation sections last.
4. Keep Ageless Linux as an explicit opt-in finish step.
EOF

  write_user_template "$project_root/README.md" <<EOF
# Workstation Ansible Export

Generated by: ${SCRIPT_NAME}
Generated on: $(date)
Source user: ${STARTING_USER}
Base OS: ${OS_PRETTY_NAME}

## Purpose

This project is a starting point for converting the interactive Bash workstation
setup into repeatable Ansible roles.

The Bash script remains useful for guided setup, prompts, backups, and one-off
interactive flows. Ansible should gradually own repeatable configuration.

## Quick start

\`\`\`bash
cd ${project_root}
./scripts/check.sh
./scripts/run-local.sh
\`\`\`

## Files

- \`ansible.cfg\` - local Ansible configuration
- \`inventory/inventory.ini\` - localhost inventory
- \`group_vars/all.yml\` - shared variables
- \`host_vars/localhost.yml\` - detected local system facts
- \`playbooks/site.yml\` - main playbook
- \`roles/\` - generated role skeletons
- \`docs/section-to-role-map.md\` - Bash-to-Ansible migration map

## Important

This export is intentionally conservative. The generated roles contain
placeholder tasks so you can migrate one section at a time without breaking your
working Bash setup.
EOF

  echo
  info "Ansible export summary:"
  echo "  Project root : ${project_root}"
  echo "  Inventory    : ${inventory_dir}/inventory.ini"
  echo "  Playbook     : ${playbooks_dir}/site.yml"
  echo "  Run script   : ${scripts_dir}/run-local.sh"
  echo "  Check script : ${scripts_dir}/check.sh"
  section_result_summary "Section 36 - Ansible Export Mode" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"

  if ((${#failed_required[@]} > 0)); then
    warn "Ansible export completed, but required package install had warnings: ${failed_required[*]}"
  else
    success "Ansible export mode completed."
  fi
}

#### >>>>>>>> module: sections/37-dotfiles-sync.sh
# shellcheck shell=bash
# ============================================================================
# sections/37-dotfiles-sync.sh - Section 37 - Dotfiles / Settings Sync
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 29   (legacy section ID 37)
# Entry point   : section_37_dotfiles_settings_sync()   registered in SECTION_FUNCS[37]
# Pre-change backup prompt : no
# In build profiles       : power, devops, full
#
# WHAT IT DOES
#
# Creates a local dotfiles project: copies current shell, Git, SSH (config
# only - private keys are intentionally not copied) and VS Code settings
# into it, and generates helper scripts that back up existing files before
# applying anything back. Optionally runs git init. Review the project
# before applying it to another machine.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 37 ----------
section_37_dotfiles_settings_sync() {
  show_section_header "Section 37 - Dotfiles / Settings Sync"

  local dot_root="${STARTING_HOME}/Projects/dotfiles"
  local backup_root="${dot_root}/backups"
  local scripts_dir="${dot_root}/scripts"
  local home_dir="${dot_root}/home"
  local config_dir="${dot_root}/config"
  local vscode_dir="${dot_root}/config/vscode"
  local ssh_dir="${dot_root}/ssh"
  local installed_now=()
  local skipped=()
  local failed_required=()
  local failed_optional=()
  local required_pkgs=(git rsync)
  local optional_pkgs=(stow)

  # This section creates a safe local dotfiles project. It copies existing
  # settings into a project folder and creates helper scripts that back up
  # current files before applying anything back to the system. It does not
  # force symlinks by default, which keeps it safer for new users.
  install_package_group "Dotfiles / Settings Sync" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  ensure_user_dirs "$dot_root" "$backup_root" "$scripts_dir" "$home_dir" "$config_dir" "$vscode_dir" "$ssh_dir"

  local export_count=0
  local skipped_count=0

  export_user_file_to_dotfiles() {
    local source_file="$1"
    local target_file="$2"
    local label="$3"

    if [[ ! -f "$source_file" ]]; then
      info "Skipping missing setting: $label ($source_file)"
      skipped_count=$((skipped_count + 1))
      return 0
    fi

    if $DRY_RUN; then
      info "[DRY-RUN] Would export $source_file to $target_file"
      export_count=$((export_count + 1))
      return 0
    fi

    run_as_user mkdir -p "$(dirname "$target_file")" >>"$LOG_FILE" 2>&1 || true
    cp -a "$source_file" "$target_file" >>"$LOG_FILE" 2>&1 || {
      warn "Could not export $label from $source_file"
      record_optional_failure "dotfiles-export-$label"
      return 1
    }
    fix_user_file_ownership "$target_file"
    success "Exported $label to $target_file"
    export_count=$((export_count + 1))
  }

  echo
  info "Creating dotfiles project structure at: $dot_root"

  if confirm "Export current shell, Git, SSH, and VS Code settings into the dotfiles project?" "Y"; then
    export_user_file_to_dotfiles "${STARTING_HOME}/.zshrc" "${home_dir}/.zshrc" ".zshrc"
    export_user_file_to_dotfiles "${STARTING_HOME}/.p10k.zsh" "${home_dir}/.p10k.zsh" ".p10k.zsh"
    export_user_file_to_dotfiles "${STARTING_HOME}/.bashrc" "${home_dir}/.bashrc" ".bashrc"
    export_user_file_to_dotfiles "${STARTING_HOME}/.gitconfig" "${home_dir}/.gitconfig" ".gitconfig"
    export_user_file_to_dotfiles "${STARTING_HOME}/.ssh/config" "${ssh_dir}/config" "ssh-config"
    export_user_file_to_dotfiles "${STARTING_HOME}/.config/Code/User/settings.json" "${vscode_dir}/settings.json" "vscode-settings"
    export_user_file_to_dotfiles "${STARTING_HOME}/.config/Code/User/keybindings.json" "${vscode_dir}/keybindings.json" "vscode-keybindings"
    export_user_file_to_dotfiles "${STARTING_HOME}/.var/app/com.visualstudio.code/config/Code/User/settings.json" "${vscode_dir}/settings.flatpak.json" "vscode-flatpak-settings"
    export_user_file_to_dotfiles "${STARTING_HOME}/snap/code/current/.config/Code/User/settings.json" "${vscode_dir}/settings.snap.json" "vscode-snap-settings"
  else
    warn "Skipped exporting current settings. Scaffold and helper scripts will still be created."
  fi

  write_user_template "${dot_root}/README.md" <<'EOF'
# Workstation Dotfiles / Settings Sync

This project was generated by the workstation setup script.

Purpose:
- Store shell, Git, SSH, VS Code, and desktop helper settings in one place.
- Make it easier to move settings between LMDE, Ubuntu, and Zorin systems.
- Keep restore behavior safe by backing up existing files first.

Important:
- The generated apply script copies files back into place.
- It does not force symlinks by default.
- Review files before applying them on another machine.

Recommended workflow:
1. Export settings from the workstation setup script.
2. Review files in this folder.
3. Optionally initialize Git.
4. Commit changes locally.
5. Use scripts/apply-dotfiles.sh on another machine after review.
EOF

  write_user_template "${dot_root}/.gitignore" <<'EOF'
backups/
*.bak
*.tmp
ssh/id_*
ssh/*.pem
ssh/*.key
.local-state/
EOF

  write_user_template "${scripts_dir}/backup-current-settings.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
backup_dir="${HOME}/Projects/dotfiles/backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$backup_dir"
copy_if_exists() {
  local src="$1" name="$2"
  if [[ -f "$src" ]]; then
    mkdir -p "$(dirname "$backup_dir/$name")"
    cp -a "$src" "$backup_dir/$name"
    echo "Backed up $src -> $backup_dir/$name"
  fi
}
copy_if_exists "$HOME/.zshrc" "home/.zshrc"
copy_if_exists "$HOME/.p10k.zsh" "home/.p10k.zsh"
copy_if_exists "$HOME/.bashrc" "home/.bashrc"
copy_if_exists "$HOME/.gitconfig" "home/.gitconfig"
copy_if_exists "$HOME/.ssh/config" "ssh/config"
copy_if_exists "$HOME/.config/Code/User/settings.json" "config/vscode/settings.json"
copy_if_exists "$HOME/.config/Code/User/keybindings.json" "config/vscode/keybindings.json"
echo "Backup complete: $backup_dir"
EOF

  write_user_template "${scripts_dir}/apply-dotfiles.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
backup_dir="${repo_root}/backups/pre-apply-$(date +%Y%m%d_%H%M%S)"
mkdir -p "$backup_dir"
install_file() {
  local src="$1" dest="$2" mode="${3:-0644}"
  if [[ ! -f "$src" ]]; then
    echo "Skipping missing template: $src"
    return 0
  fi
  if [[ -f "$dest" ]]; then
    mkdir -p "$(dirname "$backup_dir/${dest#$HOME/}")"
    cp -a "$dest" "$backup_dir/${dest#$HOME/}"
    echo "Backed up $dest"
  fi
  mkdir -p "$(dirname "$dest")"
  cp -a "$src" "$dest"
  chmod "$mode" "$dest" || true
  echo "Installed $dest"
}
install_file "$repo_root/home/.zshrc" "$HOME/.zshrc"
install_file "$repo_root/home/.p10k.zsh" "$HOME/.p10k.zsh"
install_file "$repo_root/home/.bashrc" "$HOME/.bashrc"
install_file "$repo_root/home/.gitconfig" "$HOME/.gitconfig"
install_file "$repo_root/ssh/config" "$HOME/.ssh/config" 0600
install_file "$repo_root/config/vscode/settings.json" "$HOME/.config/Code/User/settings.json"
install_file "$repo_root/config/vscode/keybindings.json" "$HOME/.config/Code/User/keybindings.json"
echo "Apply complete. Backups are in: $backup_dir"
EOF

  write_user_template "${scripts_dir}/show-differences.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
compare_file() {
  local src="$1" dest="$2"
  if [[ -f "$src" && -f "$dest" ]]; then
    echo "============================================================"
    echo "$dest vs $src"
    echo "============================================================"
    diff -u "$dest" "$src" || true
  fi
}
compare_file "$repo_root/home/.zshrc" "$HOME/.zshrc"
compare_file "$repo_root/home/.p10k.zsh" "$HOME/.p10k.zsh"
compare_file "$repo_root/home/.bashrc" "$HOME/.bashrc"
compare_file "$repo_root/home/.gitconfig" "$HOME/.gitconfig"
compare_file "$repo_root/ssh/config" "$HOME/.ssh/config"
compare_file "$repo_root/config/vscode/settings.json" "$HOME/.config/Code/User/settings.json"
compare_file "$repo_root/config/vscode/keybindings.json" "$HOME/.config/Code/User/keybindings.json"
EOF

  write_user_template "${scripts_dir}/list-vscode-extensions.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if command -v code >/dev/null 2>&1; then
  code --list-extensions
elif command -v flatpak >/dev/null 2>&1 && flatpak info com.visualstudio.code >/dev/null 2>&1; then
  flatpak run com.visualstudio.code --list-extensions
else
  echo "VS Code CLI not found. Install VS Code or ensure 'code' is in PATH." >&2
  exit 1
fi
EOF

  if ! $DRY_RUN; then
    chmod +x "${scripts_dir}/"*.sh 2>/dev/null || true
    fix_user_file_ownership "$dot_root"
  fi

  if confirm "Initialize a local Git repository for the dotfiles project?" "Y"; then
    if $DRY_RUN; then
      info "[DRY-RUN] Would initialize Git repository in $dot_root"
    else
      if [[ -d "${dot_root}/.git" ]]; then
        success "Git repository already exists: $dot_root"
      else
        run_as_user git -C "$dot_root" init >>"$LOG_FILE" 2>&1 && success "Initialized Git repository: $dot_root" || warn "Could not initialize Git repository"
      fi
      run_as_user git -C "$dot_root" status --short 2>/dev/null | tee -a "$LOG_FILE" || true
    fi
  fi

  echo
  info "Dotfiles / Settings Sync summary:"
  echo "  Dotfiles root      : $dot_root"
  echo "  Exported settings  : $export_count"
  echo "  Missing/skipped    : $skipped_count"
  echo "  Helper scripts     : $scripts_dir"
  echo
  warn "Review the dotfiles project before applying it to another machine. Private SSH keys are intentionally not exported."
  section_result_summary "Section 37 - Dotfiles / Settings Sync" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"

  if ((${#failed_required[@]} > 0)); then
    warn "Dotfiles / Settings Sync completed with required package warnings."
  else
    success "Dotfiles / Settings Sync section completed."
  fi
}

#### >>>>>>>> module: ui/00-menus.sh
# shellcheck shell=bash
# ============================================================================
# ui/00-menus.sh - Main menu, category browser and listings
# ============================================================================
#
# Everything that draws menus: the main 13-option menu (show_menu), category
# browsing and per-category menus, "run by category", and the list of all
# sections with new + legacy numbers. These functions only display and
# route; running is done by lib/60-section-runner.sh.
#
# FUNCTIONS
#
#   show_section_registry_summary - Print how many sections exist and
#       per-status counts.
#   show_submenu - Draw the menu for one category (its sections, colored by
#       status).
#   handle_submenu - Input loop for a category menu: run a section, run all
#       (a) or go back (b).
#   run_category_selector - Pick a category and run all of its sections
#       (with per-section prompts).
#   show_category_browser - Top-level list of categories; opens
#       handle_submenu for the chosen one.
#   show_menu - Draw the main 13-option menu.
#   show_all_sections - List every section with its new number, category and
#       legacy ID.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Print how many sections exist and per-status counts.
show_section_registry_summary() {
  local group="$1"
  local sid
  for sid in "${NAV_SECTION_IDS[@]}"; do
    [[ "${SECTION_GROUPS[$sid]:-}" == "$group" ]] || continue
    print_section_with_category "$sid"
  done
}

# Draw the menu for one category (its sections, colored by status).
show_submenu() {
  local group="$1"
  clear
  echo -e "${BOLD}${CYAN}${GROUP_LABELS[$group]}${NC}"
  echo -e "${CYAN}${GROUP_DESCRIPTIONS[$group]:-Browse and run sections in this category.}${NC}"
  echo
  echo -e "${CYAN}Log file   : ${LOG_FILE}${NC}"
  echo -e "${CYAN}Report file: ${REPORT_FILE}${NC}"
  echo
  echo -e "${GREEN}Green${NC} = completed   ${RED}Red${NC} = failed   ${YELLOW}Yellow${NC} = running"
  echo
  show_section_registry_summary "$group"
  echo " a) Run all sections in this submenu"
  echo " b) Back"
  echo
}

# Input loop for a category menu: run a section, run all (a) or go back (b).
handle_submenu() {
  local group="$1"
  local choice=""
  while true; do
    show_submenu "$group"
    ask_menu "Select a new section number, legacy ID as l<ID>, 'a', or 'b': " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      a|A)
        run_group_sections "$group"
        press_enter
        ;;
      b|B)
        return 0
        ;;
      ''|*[!0-9]*)
        warn "Invalid selection."
        press_enter
        ;;
      *)
        local resolved
        resolved="$(resolve_section_selector "$choice")"
        if [[ -n "$resolved" && "${SECTION_GROUPS[$resolved]:-}" == "$group" ]]; then
          run_registered_section "$resolved"
        else
          warn "$choice is not part of ${GROUP_LABELS[$group]} or is not a valid section selector."
          warn "Tip: use the new number shown in the menu, or l<legacy_id> such as l33."
        fi
        press_enter
        ;;
    esac
  done
}

# Pick a category and run all of its sections (with per-section prompts).
run_category_selector() {
  local groups=(core terminal gui apps health storage automation infrastructure)
  local choice group idx=1
  clear
  echo -e "${BOLD}${CYAN}Run Sections by Category${NC}"
  echo
  for group in "${groups[@]}"; do
    printf "%2d) %b%s${NC}\n" "$idx" "$(group_color "$group")" "${GROUP_LABELS[$group]}"
    idx=$((idx + 1))
  done
  echo " 9) Back"
  echo
  ask_menu "Select a category [1-9]: " || return 0
  choice="$ASK_REPLY"
  if [[ "$choice" == "9" ]]; then
    return 0
  fi
  if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#groups[@]} )); then
    group="${groups[$((choice - 1))]}"
    run_group_sections "$group"
  else
    warn "Invalid category selection."
  fi
}

# Top-level list of categories; opens handle_submenu for the chosen one.
show_category_browser() {
  local idx=1 group choice
  local groups=(core terminal gui apps health storage automation infrastructure)
  while true; do
    clear
    echo -e "${BOLD}${CYAN}Browse Categories${NC}"
    echo -e "${CYAN}Choose a category to see its sections. Each category includes a short description.${NC}"
    echo
    for group in "${groups[@]}"; do
      printf "%2d) %b%s${NC}\n" "$idx" "$(group_color "$group")" "${GROUP_LABELS[$group]}"
      printf "    %s\n" "${GROUP_DESCRIPTIONS[$group]:-}"
      idx=$((idx + 1))
    done
    echo " 9) Back"
    echo
    ask_menu "Select a category [1-9]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1|2|3|4|5|6|7|8)
        group="${groups[$((choice - 1))]}"
        handle_submenu "$group"
        ;;
      9) return 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
    idx=1
  done
}

# Draw the main 13-option menu.
show_menu() {
  clear
  echo -e "${BOLD}${CYAN}LMDE / Ubuntu / Zorin Interactive Setup Script v61${NC}"
  echo -e "${CYAN}Major UX release: category numbering, legacy mapping, cleaner navigation, and first-run wizard.${NC}"
  echo
  echo -e "${CYAN}Log file         : ${LOG_FILE}${NC}"
  echo -e "${CYAN}Report file      : ${REPORT_FILE}${NC}"
  echo -e "${CYAN}Dry-run          : ${DRY_RUN}${NC}"
  echo -e "${CYAN}Non-interactive  : ${NON_INTERACTIVE}${NC}"
  echo
  echo -e "${GREEN}Green${NC} = completed   ${RED}Red${NC} = failed   ${YELLOW}Yellow${NC} = running"
  echo
  echo " 1) First-run wizard / recommended guided path"
  echo " 2) Build profiles / Guided setup"
  echo " 3) Browse categories and sections"
  echo " 4) Show all sections with new + legacy numbers"
  echo " 5) Search sections"
  echo " 6) Favorite sections"
  echo " 7) Run sections by category"
  echo " 8) State tracking / Install history"
  echo " 9) Backup before major changes"
  echo "10) Ansible export mode"
  echo "11) Dotfiles / Settings Sync"
  echo "12) Run ALL sections (prompt before each)"
  echo "13) Exit"
  echo
}

# List every section with its new number, category and legacy ID.
show_all_sections() {
  clear
  echo -e "${BOLD}${CYAN}All Registered Sections${NC}"
  echo -e "${CYAN}Tip: category labels show where each section lives in the main submenu structure.${NC}"
  echo
  local sid
  echo -e "${CYAN}New numbers are category-organized. Legacy IDs are shown for older notes/tests.${NC}"
  echo -e "${CYAN}To run a legacy ID from prompts, type l<ID>, for example l33.${NC}"
  echo
  for sid in "${NAV_SECTION_IDS[@]}"; do
    print_section_with_category "$sid"
  done
  echo
}

#### >>>>>>>> module: ui/10-search.sh
# shellcheck shell=bash
# ============================================================================
# ui/10-search.sh - Section search
# ============================================================================
#
# Menu option 5: type a number, name or category and pick from the matches.
#
# FUNCTIONS
#
#   section_matches_query - True if a section's number, label or category
#       contains the search text.
#   search_sections - Prompt for a search term, list matches and offer to
#       run one.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Smart Navigation Helpers (v48) ----------
# These helpers make the script easier for new users by allowing them to
# search for sections, save frequently used sections as favorites, and run
# an entire category without hunting through submenus.
# True if a section's number, label or category contains the search text.
section_matches_query() {
  local sid="$1"
  local query_lc="$2"
  local group="${SECTION_GROUPS[$sid]:-}"
  local haystack
  haystack="$(section_display_id "$sid") ${sid} ${SECTION_LABELS[$sid]} ${GROUP_LABELS[$group]:-} ${group}"
  haystack="$(printf '%s' "$haystack" | tr '[:upper:]' '[:lower:]')"
  [[ "$haystack" == *"$query_lc"* ]]
}

# Prompt for a search term, list matches and offer to run one.
search_sections() {
  clear
  echo -e "${BOLD}${CYAN}Search Sections${NC}"
  echo
  local query query_lc sid matches=()
  ask_menu "Search by section number, name, or category: " || return 0
  query="$ASK_REPLY"
  query_lc="$(printf '%s' "$query" | tr '[:upper:]' '[:lower:]')"

  if [[ -z "$query_lc" ]]; then
    warn "Search term cannot be empty."
    return 0
  fi

  echo
  for sid in "${SECTION_IDS[@]}"; do
    if section_matches_query "$sid" "$query_lc"; then
      print_section_with_category "$sid"
      matches+=("$sid")
    fi
  done

  if ((${#matches[@]} == 0)); then
    warn "No matching sections found for: $query"
    return 0
  fi

  echo
  local choice
  ask_menu "Enter a new section number, l<legacy_id>, or press Enter to go back: " || return 0
  choice="$ASK_REPLY"
  if [[ -n "$choice" ]]; then
    local resolved
    resolved="$(resolve_section_selector "$choice")"
    if [[ -n "$resolved" ]] && section_exists "$resolved"; then
      run_registered_section "$resolved"
    else
      warn "Unknown section selector: $choice"
    fi
  fi
}

#### >>>>>>>> module: ui/20-favorites.sh
# shellcheck shell=bash
# ============================================================================
# ui/20-favorites.sh - Favorite sections
# ============================================================================
#
# Menu option 6: keep a personal short list of sections in FAVORITES_FILE
# (~/.workstation_setup_favorites) and run them together.
#
# FUNCTIONS
#
#   favorite_exists - True if a section is already in the favorites file.
#   add_favorite_section - Add a section ID (new number or l<ID>) to
#       FAVORITES_FILE.
#   remove_favorite_section - Remove a section ID from FAVORITES_FILE.
#   list_favorite_sections - Print the favorites with labels.
#   run_favorite_sections - Run every favorite (with prompts).
#   manage_favorites - Favorites menu: list, add, remove, run.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# True if a section is already in the favorites file.
favorite_exists() {
  local sid="$1"
  [[ -f "$FAVORITES_FILE" ]] && grep -Fxq "$sid" "$FAVORITES_FILE"
}

# Add a section ID (new number or l<ID>) to FAVORITES_FILE.
add_favorite_section() {
  local sid="$1"
  sid="$(resolve_section_selector "$sid")"
  if [[ -z "$sid" || ! -n "${SECTION_FUNCS[$sid]:-}" ]]; then
    warn "Unknown section selector."
    return 1
  fi
  touch "$FAVORITES_FILE"
  if favorite_exists "$sid"; then
    success "Section $sid is already a favorite."
  else
    echo "$sid" >> "$FAVORITES_FILE"
    success "Added Section $sid to favorites."
  fi
}

# Remove a section ID from FAVORITES_FILE.
remove_favorite_section() {
  local sid="$1"
  if [[ ! -f "$FAVORITES_FILE" ]]; then
    warn "No favorites file exists yet."
    return 0
  fi
  grep -Fxv "$sid" "$FAVORITES_FILE" > "${FAVORITES_FILE}.tmp" || true
  mv "${FAVORITES_FILE}.tmp" "$FAVORITES_FILE"
  success "Removed Section $sid from favorites if it existed."
}

# Print the favorites with labels.
list_favorite_sections() {
  if [[ ! -s "$FAVORITES_FILE" ]]; then
    warn "No favorites saved yet."
    return 1
  fi
  local sid
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if section_exists "$sid"; then
      print_section_with_category "$sid"
    fi
  done < "$FAVORITES_FILE"
}

# Run every favorite (with prompts).
run_favorite_sections() {
  if [[ ! -s "$FAVORITES_FILE" ]]; then
    warn "No favorites saved yet."
    return 0
  fi
  local sid
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if section_exists "$sid" && confirm "Run Section ${sid} - ${SECTION_LABELS[$sid]}?" "Y"; then
      run_registered_section "$sid"
    fi
  done < "$FAVORITES_FILE"
}

# Favorites menu: list, add, remove, run.
manage_favorites() {
  local choice sid
  while true; do
    clear
    echo -e "${BOLD}${CYAN}Favorite Sections${NC}"
    echo
    list_favorite_sections || true
    echo
    echo "1) Add a favorite section"
    echo "2) Remove a favorite section"
    echo "3) Run favorite sections"
    echo "4) Back"
    echo
    ask_menu "Select an option [1-4]: " || return 0
    choice="$ASK_REPLY"
    case "$choice" in
      1) ask "New section number or l<legacy_id> to add: " ""; sid="$ASK_REPLY"; add_favorite_section "$sid"; press_enter ;;
      2) ask "Legacy/internal section ID to remove: " ""; sid="$ASK_REPLY"; remove_favorite_section "$sid"; press_enter ;;
      3) run_favorite_sections; press_enter ;;
      4) return 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done
}

#### >>>>>>>> module: ui/30-profiles.sh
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

#### >>>>>>>> module: ui/40-first-run-wizard.sh
# shellcheck shell=bash
# ============================================================================
# ui/40-first-run-wizard.sh - First-run wizard
# ============================================================================
#
# Menu option 1: pre-flight checks (0), backup (35), choose a profile,
# validation report (21), each behind a Y/n question. Creates
# ~/.workstation_setup/first_run_wizard_seen.
#
# FUNCTIONS
#
#   show_first_run_wizard - Guided path: pre-flight, backup, choose a
#       profile, validation report.
#
# Used by: ui/90-main.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Guided path: pre-flight, backup, choose a profile, validation report.
show_first_run_wizard() {
  clear
  echo -e "${BOLD}${CYAN}First-Run Wizard${NC}"
  echo -e "${CYAN}This guided path helps a new user run the script with less guessing.${NC}"
  echo
  echo "Recommended flow:"
  echo "  1. Run Pre-Flight Checks"
  echo "  2. Create a pre-change backup bundle"
  echo "  3. Choose a build profile"
  echo "  4. Run validation/reporting"
  echo "  5. Run Ageless Linux only as a final optional step"
  echo

  mkdir -p "$STATE_DIR" 2>/dev/null || true
  touch "$STATE_DIR/first_run_wizard_seen" 2>/dev/null || true

  if confirm "Run Pre-Flight Checks now?" "Y"; then
    run_registered_section 0
  fi

  if confirm "Run Backup Before Major Changes now?" "Y"; then
    run_registered_section 35
  fi

  if confirm "Open Build Profiles / Guided Setup now?" "Y"; then
    handle_profiles_menu
  fi

  if confirm "Run Validation Report now?" "Y"; then
    run_registered_section 21
  fi

  success "First-run wizard completed."
}

#### >>>>>>>> module: ui/90-main.sh
# shellcheck shell=bash
# ============================================================================
# ui/90-main.sh - main() - program entry point
# ============================================================================
#
# main() parses arguments, installs the ERR/EXIT traps, validates sudo,
# detects the OS, loads saved status, starts state tracking, builds the
# navigation registry, then loops on the main menu until the user exits. It
# is called by setup.sh (and at the end of the single-file build) AFTER
# every module has been loaded.
#
# FUNCTIONS
#
#   main - Program entry: parse args, set traps, sudo check, detect OS, init
#       status/state/registry, then loop on the main menu.
#
# Used by: lib/92-app-installers.sh, sections/15-vscode-github.sh,
# sections/23-terraform-setup.sh, sections/24-proxmox-toolkit.sh,
# sections/33-ageless-linux.sh, sections/36-ansible-export.sh,
# ui/00-menus.sh
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# Program entry: parse args, set traps, sudo check, detect OS, init
# status/state/registry, then loop on the main menu.
main() {
  parse_args "$@"
  trap 'on_error_trap $? ${LINENO} "${BASH_COMMAND}"' ERR
  trap 'on_exit_trap' EXIT

  require_sudo
  detect_os
  ensure_dir "$DOWNLOAD_DIR"
  init_section_status
  load_section_status
  state_init
  init_navigation_registry

  info "Starting $SCRIPT_NAME as user: $STARTING_USER"
  info "Home detected: $STARTING_HOME"
  info "Log file: $LOG_FILE"
  info "Trace file: $TRACE_FILE"
  info "Dry-run mode: $DRY_RUN"
  info "Non-interactive mode: $NON_INTERACTIVE"

  local choice=""
  while true; do
    show_menu
    ask_menu "Select an option [1-13]: " || exit 0
    choice="$ASK_REPLY"
    case "$choice" in
      1) show_first_run_wizard; press_enter ;;
      2) handle_profiles_menu ;;
      3) show_category_browser ;;
      4) show_all_sections; press_enter ;;
      5) search_sections; press_enter ;;
      6) manage_favorites ;;
      7) run_category_selector; press_enter ;;
      8) run_registered_section 34; press_enter ;;
      9) run_registered_section 35; press_enter ;;
      10) run_registered_section 36; press_enter ;;
      11) run_registered_section 37; press_enter ;;
      12) run_all_sections; press_enter ;;
      13) success "Exiting."; exit 0 ;;
      *) warn "Invalid selection."; press_enter ;;
    esac
  done
}

main "$@"
