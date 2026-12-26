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
