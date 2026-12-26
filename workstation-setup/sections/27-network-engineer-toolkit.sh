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
