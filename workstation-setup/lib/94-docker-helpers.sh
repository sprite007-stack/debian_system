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
