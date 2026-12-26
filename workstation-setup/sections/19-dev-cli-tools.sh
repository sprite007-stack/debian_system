# shellcheck shell=bash
# ============================================================================
# sections/19-dev-cli-tools.sh - Section 19 - Developer CLI Tools
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 25   (legacy section ID 19)
# Entry point   : section_19_dev_tools_profile()   registered in SECTION_FUNCS[19]
# Pre-change backup prompt : no
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Developer command-line tools: build-essential, python3 (+pip, venv, pipx),
# jq, yq, git-lfs, gh, ripgrep, fd-find, tmux, shellcheck, pre-commit and
# friends. Asks whether to install Node.js alone, Node.js + npm, or skip
# (Debian's Node pulls many dependencies), and optionally kubectl if the
# configured repos provide it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 19 ----------
section_19_dev_tools_profile() {
  show_section_header "Section 19 - Developer CLI Tools"

  local base_pkgs=(
    build-essential
    python3
    python3-pip
    python3-venv
    pipx
    jq
    yq
    git-lfs
    gh
    curl
    wget
    unzip
    zip
    ripgrep
    fd-find
    tmux
    shellcheck
    pre-commit
  )
  local installed_now=()
  local already_installed=()
  local failed_required=()
  local failed_optional=()
  local node_mode="skip"
  local reply=""
  local want_kubectl=false
  local node_requested=false

  dev_tool_cmd_exists() {
    command -v "$1" >/dev/null 2>&1
  }

  dev_tool_install_pkg() {
    local pkg="$1"
    local label="$2"
    local required_flag="${3:-required}"

    if pkg_installed "$pkg"; then
      success "Already installed: $label"
      already_installed+=("$label")
      return 0
    fi

    info "Installing package: $label"
    if pkg_install "$pkg" && pkg_installed "$pkg"; then
      success "Installed: $label"
      installed_now+=("$label")
      return 0
    fi

    warn "Failed to install: $label"
    if [[ "$required_flag" == "optional" ]]; then
      failed_optional+=("$label")
      record_optional_failure "$label"
    else
      failed_required+=("$label")
      record_failure "$label"
    fi
    return 1
  }

  verify_dev_tool() {
    local label="$1"
    local cmd="$2"
    if dev_tool_cmd_exists "$cmd"; then
      success "$label is installed"
    else
      warn "$label is not installed"
    fi
  }

  info "Installing developer CLI packages..."
  local pkg
  for pkg in "${base_pkgs[@]}"; do
    dev_tool_install_pkg "$pkg" "$pkg" "required" || true
  done

  if dev_tool_cmd_exists pipx; then
    run_as_user pipx ensurepath >>"$LOG_FILE" 2>&1 || true
    success "pipx path setup attempted"
  fi

  echo
  warn "Node.js from Debian/LMDE repositories can pull in a large dependency set."
  while true; do
    ask "Node.js install mode [1=Node.js only, 2=Node.js + npm, 3=Skip] (default 2): " "2"
    reply="$ASK_REPLY"
    reply="${reply:-2}"
    case "$reply" in
      1) node_mode="node_only"; node_requested=true; break ;;
      2) node_mode="node_and_npm"; node_requested=true; break ;;
      3) node_mode="skip"; break ;;
      *) warn "Invalid selection. Enter 1, 2, or 3." ;;
    esac
  done

  case "$node_mode" in
    node_only)
      if confirm "Proceed with Node.js only installation?" "Y"; then
        dev_tool_install_pkg nodejs "nodejs" "optional" || true
      fi
      ;;
    node_and_npm)
      if confirm "Proceed with Node.js + npm installation?" "Y"; then
        dev_tool_install_pkg nodejs "nodejs" "optional" || true
        dev_tool_install_pkg npm "npm" "optional" || true
      fi
      ;;
    *)
      info "Skipping Node.js installation by user choice."
      ;;
  esac

  if confirm "Install kubectl from distro repositories if available?" "N"; then
    want_kubectl=true
    if pkg_installed kubectl; then
      success "Already installed: kubectl"
      already_installed+=("kubectl")
    else
      info "Checking whether kubectl is available from configured repositories..."
      if apt-cache policy kubectl 2>/dev/null | awk '/Candidate:/ {print $2}' | grep -vq '(none)'; then
        dev_tool_install_pkg kubectl "kubectl" "optional" || true
      else
        warn "kubectl is not available from the currently configured repositories."
        failed_optional+=("kubectl (repo unavailable)")
        record_optional_failure "kubectl-repo-unavailable"
      fi
    fi
  fi

  echo
  info "Development tool verification:"
  verify_dev_tool "Python 3" python3
  verify_dev_tool "pipx" pipx
  verify_dev_tool "GitHub CLI" gh
  if $want_kubectl; then
    verify_dev_tool "kubectl" kubectl
  fi
  if $node_requested; then
    verify_dev_tool "Node.js" node
    [[ "$node_mode" == "node_and_npm" ]] && verify_dev_tool "npm" npm
  fi

  echo
  info "Development tool versions:"
  dev_tool_cmd_exists python3 && python3 --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists pip3 && pip3 --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists pipx && pipx --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists node && node --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists npm && npm --version | tee -a "$LOG_FILE"
  dev_tool_cmd_exists kubectl && kubectl version --client=true --output=yaml | head -n3 | tee -a "$LOG_FILE"
  dev_tool_cmd_exists gh && gh --version | head -n1 | tee -a "$LOG_FILE"

  echo
  section_result_summary "Section 19 - Developer CLI Tools" "${#failed_required[@]}" "${#failed_optional[@]}" "${#already_installed[@]}"

  if (( ${#failed_required[@]} > 0 )); then
    warn "Developer CLI tools completed with required package warnings."
  elif (( ${#failed_optional[@]} > 0 )); then
    warn "Developer CLI tools completed with optional package warnings."
  elif (( ${#installed_now[@]} > 0 )); then
    success "Developer CLI tools section completed."
  else
    warn "No new developer CLI tools were installed."
  fi
}
