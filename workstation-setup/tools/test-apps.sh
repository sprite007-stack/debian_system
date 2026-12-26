#!/usr/bin/env bash
# ============================================================================
# tools/test-apps.sh - tests for the app-install helpers in lib/92
# ============================================================================
# Covers install_fastfetch (apt path, GitHub fallback, unsupported arch, dry-run),
# write_default_tmux_conf (writes once, never overwrites) and ensure_dialout_membership.
# Everything that would touch the system (apt, dpkg, sudo, usermod) is replaced by a
# stub that only records the call. Usage: bash tools/test-apps.sh  (exit 0 = all passed)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/wsapps.XXXXXXXX")"
trap 'case "$T" in */wsapps.??*) rm -rf -- "$T";; esac' EXIT
PASS=0; FAIL=0

# t NAME EXPECT(0|1) <body on stdin>; body runs after all modules are loaded and stubs installed
t() {
  local name="$1" expect="$2" body out rc
  body="$(cat)"
  out="$(HOME="$T/home" USER=tester bash -c '
    cd "$1"; SETUP_DIR="$1"
    while IFS= read -r m; do [[ -z "$m" || "$m" == \#* ]] && continue; source "$m"; done < modules.list
    LOG_FILE="$2/log"; : >"$LOG_FILE"; CALLS="$2/calls"; : >"$CALLS"
    STARTING_USER=tester; STARTING_HOME="$2/home"; mkdir -p "$STARTING_HOME"
    DRY_RUN=false; NON_INTERACTIVE=true; ARCH=amd64
    info() { :; }; warn() { echo "WARN: $*"; }; error() { echo "ERROR: $*"; }; success() { :; }
    record_optional_failure() { echo "OPTFAIL: $*" >>"$CALLS"; }
    fix_user_file_ownership() { :; }; run_as_user() { "$@"; }
    sudo() { echo "SUDO $*" >>"$CALLS"; return 0; }
    pkg_install() { echo "PKG_INSTALL $*" >>"$CALLS"; return "${PKG_RC:-0}"; }
    pkg_fix_broken() { echo FIXBROKEN >>"$CALLS"; }
    pkg_installed() { [[ " ${HAVE_PKGS:-} " == *" $1 "* ]]; }
    ws_stage_for_root() { WS_STAGED_FILE=/staged/fastfetch.deb; }
    ws_fetch_github_release() { echo "GH $*" >>"$CALLS"; WS_FETCHED_FILE=/tmp/x.deb; WS_GH_TAG=2.0; return "${GH_RC:-0}"; }
    command_exists() { [[ " ${HAVE_CMDS:-} " == *" $1 "* ]]; }
    eval "$3"' _ "$HERE" "$T" "$body" 2>&1)"; rc=$?
  if { [[ "$expect" == 0 && $rc -eq 0 ]] || [[ "$expect" == 1 && $rc -ne 0 ]]; }; then
    PASS=$((PASS+1)); echo "  PASS  $name"
  else
    FAIL=$((FAIL+1)); echo "  FAIL  $name (rc=$rc, expected $expect)"; printf '%s\n' "$out" | sed 's/^/        /' | tail -10
  fi
}

echo "== fastfetch =="
t "already installed: nothing done" 0 <<'EOF'
HAVE_CMDS=fastfetch; install_fastfetch && [[ ! -s "$CALLS" ]]
EOF
t "distro has it: installed with apt, no GitHub" 0 <<'EOF'
apt-cache() { printf 'fastfetch:\n  Candidate: 2.40.0-1\n'; }
install_fastfetch && grep -q "PKG_INSTALL fastfetch" "$CALLS" && ! grep -q '^GH' "$CALLS"
EOF
t "distro lacks it: GitHub package, dpkg on the staged root copy" 0 <<'EOF'
apt-cache() { printf 'N: Unable to locate package fastfetch\n'; }
install_fastfetch && grep -q '^GH fastfetch-deb fastfetch-cli/fastfetch' "$CALLS" && grep -q 'SUDO dpkg -i /staged/fastfetch.deb' "$CALLS"
EOF
t "apt candidate (none) also falls back" 0 <<'EOF'
apt-cache() { printf 'fastfetch:\n  Installed: (none)\n  Candidate: (none)\n'; }
install_fastfetch && grep -q '^GH' "$CALLS"
EOF
t "GitHub digest failure: fails and is recorded as optional" 0 <<'EOF'
apt-cache() { return 1; }; GH_RC=1
if install_fastfetch; then exit 1; fi
grep -q 'OPTFAIL: fastfetch' "$CALLS" && ! grep -q 'dpkg' "$CALLS"
EOF
t "non-amd64 without apt package: skipped, not downloaded" 0 <<'EOF'
apt-cache() { return 1; }; ARCH=arm64
if install_fastfetch; then exit 1; fi
! grep -q '^GH' "$CALLS"
EOF
t "dry-run: no dpkg" 0 <<'EOF'
apt-cache() { return 1; }; DRY_RUN=true
install_fastfetch && ! grep -q 'dpkg' "$CALLS"
EOF

echo "== tmux config =="
t "written when none exists" 0 <<'EOF'
HAVE_CMDS=tmux; write_default_tmux_conf && grep -q 'set -g mouse on' "$STARTING_HOME/.tmux.conf"
EOF
t "existing config is never overwritten" 0 <<'EOF'
HAVE_CMDS=tmux; echo "# mine" >"$STARTING_HOME/.tmux.conf"
write_default_tmux_conf && [[ "$(cat "$STARTING_HOME/.tmux.conf")" == "# mine" ]]
EOF
t "generated config is valid for tmux (if tmux is installed)" 0 <<'EOF'
command -v tmux >/dev/null || exit 0
HAVE_CMDS=tmux; write_default_tmux_conf
tmux -L wsapps-test -f "$STARTING_HOME/.tmux.conf" start-server \; kill-server 2>&1 | grep -qi "error\|unknown" && exit 1; exit 0
EOF

echo "== dialout =="
t "added when picocom is installed" 0 <<'EOF'
HAVE_PKGS=picocom; id() { echo "tester adm"; }
ensure_dialout_membership && grep -q 'SUDO usermod -aG dialout tester' "$CALLS"
EOF
t "not added when no serial tool is installed" 0 <<'EOF'
id() { echo "tester adm"; }
ensure_dialout_membership && [[ ! -s "$CALLS" ]]
EOF
t "already a member: no change" 0 <<'EOF'
HAVE_PKGS=minicom; id() { echo "tester dialout adm"; }
ensure_dialout_membership && ! grep -q usermod "$CALLS"
EOF
t "dry-run: no change" 0 <<'EOF'
HAVE_PKGS=picocom; DRY_RUN=true; id() { echo "tester adm"; }
ensure_dialout_membership && ! grep -q usermod "$CALLS"
EOF

echo "== shell history =="
t "bash block added to .bashrc, once" 0 <<'EOF'
printf '# existing\nHISTSIZE=1000\n' >"$STARTING_HOME/.bashrc"
configure_shell_history >/dev/null; configure_shell_history >/dev/null
[[ "$(grep -c 'workstation-setup: shell history >>>' "$STARTING_HOME/.bashrc")" == 1 ]] && head -2 "$STARTING_HOME/.bashrc" | grep -q existing
EOF
t "bash block really raises the limits and does not duplicate PROMPT_COMMAND" 0 <<'EOF'
: >"$STARTING_HOME/.bashrc"; configure_shell_history >/dev/null
out="$(PROMPT_COMMAND='echo hi' bash -c 'source "$1"; source "$1"; echo "$HISTSIZE|$HISTFILESIZE|$PROMPT_COMMAND"' _ "$STARTING_HOME/.bashrc")"
[[ "$out" == "100000|200000|history -a;echo hi" ]]
EOF
t "zsh block skipped when .zshrc does not exist" 0 <<'EOF'
rm -f "$STARTING_HOME/.zshrc"; configure_shell_history >/dev/null; [[ ! -e "$STARTING_HOME/.zshrc" ]]
EOF
t "zsh block added to an existing .zshrc, once" 0 <<'EOF'
echo "# mine" >"$STARTING_HOME/.zshrc"
configure_shell_history >/dev/null; configure_shell_history >/dev/null
[[ "$(grep -c 'workstation-setup: shell history >>>' "$STARTING_HOME/.zshrc")" == 1 ]] && grep -q 'SAVEHIST=1000000' "$STARTING_HOME/.zshrc"
EOF
t "zsh block works in zsh (if installed)" 0 <<'EOF'
command -v zsh >/dev/null || exit 0
echo "# mine" >"$STARTING_HOME/.zshrc"; configure_shell_history >/dev/null
out="$(HOME="$STARTING_HOME" ZDOTDIR="$STARTING_HOME" zsh -f -c 'source "$ZDOTDIR/.zshrc"; echo "$HISTSIZE|$SAVEHIST|${aliases[history]}"')"
[[ "$out" == "1000000|1000000|fc -il 1" ]]
EOF
t "dry-run changes nothing" 0 <<'EOF'
echo "# mine" >"$STARTING_HOME/.zshrc"; : >"$STARTING_HOME/.bashrc"; DRY_RUN=true
configure_shell_history >/dev/null; [[ "$(cat "$STARTING_HOME/.zshrc")" == "# mine" && ! -s "$STARTING_HOME/.bashrc" ]]
EOF

echo; echo "passed: $PASS  failed: $FAIL"
[[ "$FAIL" -eq 0 ]]
