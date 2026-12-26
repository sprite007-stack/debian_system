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
