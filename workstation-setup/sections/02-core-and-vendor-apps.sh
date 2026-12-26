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
