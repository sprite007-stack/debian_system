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
