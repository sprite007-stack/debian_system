# shellcheck shell=bash
# ============================================================================
# lib/75-prompts-and-display.sh - Prompts and section banners
# ============================================================================
#
# User interaction helpers: confirm (Y/n questions that return the default
# in --non-interactive mode), press_enter, the section banner and the
# end-of-section failure summary.
#
# Every question to the user goes through this module (hardened): confirm for
# Y/n, ask / ask_secret for typed values, ask_menu for menu choices. No other
# module calls "read" to prompt, so --non-interactive covers every prompt:
#   - confirm / ask return the DEFAULT without waiting (and log that they did);
#   - ask_secret returns empty (a password is never guessed);
#   - ask_menu refuses to run a menu on a terminal in non-interactive mode, but
#     still reads piped input (printf '12\n13\n' | ./setup.sh --yes), and it
#     returns failure on end-of-input so a menu loop can never spin forever.
# tools/check.sh fails if a module outside this file calls "read -p".
#
# FUNCTIONS
#
#   press_enter - "Press Enter to continue" pause; skipped in
#       non-interactive mode.
#   confirm - Y/n or y/N question with a default; in non-interactive mode it
#       logs and returns the default.
#   ask - Typed answer into ASK_REPLY; non-interactive: logs and uses the
#       default given by the caller.
#   ask_secret - Same for passwords (no echo); non-interactive: empty.
#   ask_menu - Menu choice into ASK_REPLY; fails (return 1) in non-interactive
#       terminal mode and on end-of-input, so callers do "|| return 0".
#   section_result_summary - Print the standard "required / optional
#       failures / skipped" summary at the end of a section.
#   show_section_header - Print the cyan banner at the top of a section.
#
# Used by: nearly every module (47 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# "Press Enter to continue" pause; skipped in non-interactive mode.
press_enter() {
  if $NON_INTERACTIVE; then
    return 0
  fi
  read -r -p "Press Enter to continue..." || true
}

# ask "prompt text" [default]
#   Typed answer in the global ASK_REPLY (not via $(...), so prompts stay on the
#   terminal). Interactive: ASK_REPLY is exactly what was typed (callers keep their
#   own "${x:-default}" line). Non-interactive or end-of-input: ASK_REPLY is the
#   given default and the choice is logged.
ask() {
  local prompt="$1" default="${2:-}"
  ASK_REPLY=""
  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> default '${default}'"
    ASK_REPLY="$default"
    return 0
  fi
  if ! read -r -p "$prompt" ASK_REPLY; then
    ASK_REPLY="$default"
  fi
  return 0
}

# ask_secret "prompt text" - like ask, no echo; never guesses: non-interactive gives "".
ask_secret() {
  local prompt="$1"
  ASK_REPLY=""
  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> left empty"
    return 0
  fi
  read -r -s -p "$prompt" ASK_REPLY || ASK_REPLY=""
  echo
  return 0
}

# ask_menu "prompt text" - menu choice in ASK_REPLY. Returns 1 when no person can
# answer: end-of-input, or non-interactive mode on a real terminal. Callers use
#   ask_menu "..." || return 0      (inside main: || exit 0)
ask_menu() {
  local prompt="$1"
  ASK_REPLY=""
  if $NON_INTERACTIVE && [[ -t 0 ]]; then
    warn "[NON-INTERACTIVE] Menus need a person. Run without --non-interactive, or pipe the choices in."
    return 1
  fi
  if ! read -r -p "$prompt" ASK_REPLY; then
    echo
    return 1
  fi
  return 0
}

# Y/n or y/N question with a default; in non-interactive mode it logs and
# returns the default.
confirm() {
  local prompt="$1"
  local default="${2:-N}"
  local answer

  if $NON_INTERACTIVE; then
    info "[NON-INTERACTIVE] ${prompt} -> default ${default}"
    [[ "$default" == "Y" ]]
    return
  fi

  if [[ "$default" == "Y" ]]; then
    read -r -p "$prompt [Y/n]: " answer || answer=""
    answer="${answer:-Y}"
  else
    read -r -p "$prompt [y/N]: " answer || answer=""
    answer="${answer:-N}"
  fi

  [[ "$answer" =~ ^[Yy]$ ]]
}

# Print the standard "required / optional failures / skipped" summary at the
# end of a section.
section_result_summary() {
  local section_label="$1"
  local required_count="${2:-0}"
  local optional_count="${3:-0}"
  local skipped_count="${4:-0}"

  echo
  info "${section_label} summary:"
  echo "  Required failures : ${required_count}"
  echo "  Optional failures : ${optional_count}"
  echo "  Skipped items     : ${skipped_count}"
}

# Print the cyan banner at the top of a section.
show_section_header() {
  echo
  printf "${BOLD}${CYAN}============================================================${NC}\n"
  printf "${BOLD}${CYAN}%s${NC}\n" "$1"
  printf "${BOLD}${CYAN}============================================================${NC}\n"
}
