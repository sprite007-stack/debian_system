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
