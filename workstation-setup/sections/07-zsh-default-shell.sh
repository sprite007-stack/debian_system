# shellcheck shell=bash
# ============================================================================
# sections/07-zsh-default-shell.sh - Section 7 - ZSH Default Shell Setup
# ============================================================================
#
# Menu category : Terminal UI Enhancements (terminal)
# Menu number   : 7   (legacy section ID 7)
# Entry point   : section_7_zsh_default_shell()   registered in SECTION_FUNCS[7]
# Pre-change backup prompt : no
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Verifies zsh is installed and makes it the login shell for the real user
# (usermod -s). The current session keeps the old shell until you log out/in
# or run "exec zsh -l".
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 7 ----------
section_7_zsh_default_shell() {
  show_section_header "Section 7 - ZSH Setup"

  if ! command_exists zsh; then
    if pkg_install zsh; then
      success "Installed zsh"
    else
      error "Failed to install zsh"
      record_failure "zsh"
      return 1
    fi
  fi

  info "Detected zsh version:"
  zsh --version | tee -a "$LOG_FILE"

  local zsh_path current_shell
  zsh_path="$(command -v zsh)"
  current_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"

  if [[ "$current_shell" == "$zsh_path" ]]; then
    success "Default shell is already zsh for $STARTING_USER."
  else
    info "Changing default shell for $STARTING_USER to $zsh_path using usermod -s"
    if sudo usermod -s "$zsh_path" "$STARTING_USER" >>"$LOG_FILE" 2>&1; then
      local updated_shell
      updated_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"
      if [[ "$updated_shell" == "$zsh_path" ]]; then
        success "Default login shell updated successfully to $zsh_path for $STARTING_USER."
      else
        error "usermod completed, but verification failed. Expected $zsh_path and found ${updated_shell:-<unknown>}."
        record_failure "usermod-zsh-verify"
        return 1
      fi
    else
      error "Failed to change default shell with usermod -s. Try manually: sudo usermod -s $zsh_path $STARTING_USER"
      record_failure "usermod-zsh"
      return 1
    fi
  fi

  local session_shell login_shell
  session_shell="$(run_as_user printenv SHELL 2>/dev/null || true)"
  login_shell="$(getent passwd "$STARTING_USER" | cut -d: -f7)"

  info "Current shell (this session): ${session_shell:-<unknown>}"
  info "Login shell (system): ${login_shell:-<unknown>}"

  if [[ -n "$session_shell" && "$session_shell" != "$login_shell" ]]; then
    warn "Current session is still using the old shell. Log out and back in or run: exec zsh -l"
  fi

  warn "If your terminal profile runs a custom command, set it to: /usr/bin/zsh -l"
}
