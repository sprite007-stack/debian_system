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
