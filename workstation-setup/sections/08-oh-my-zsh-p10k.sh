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
