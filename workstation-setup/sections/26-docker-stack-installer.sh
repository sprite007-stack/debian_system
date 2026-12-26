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
