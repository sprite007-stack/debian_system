# shellcheck shell=bash
# ============================================================================
# lib/88-file-helpers.sh - File, config and template helpers
# ============================================================================
#
# Safe, repeatable file edits: backup_file (copy to ~/workstation_backups
# before editing), append_if_missing / replace_or_append /
# append_block_if_missing (idempotent edits), write_user_template (writes
# generated files only when content changed), fix_user_file_ownership (chown
# back after sudo writes), clone_or_update_repo, plus small output helpers.
# Running a section twice should not duplicate lines - these helpers are
# why.
#
# FUNCTIONS
#
#   ensure_dir - mkdir -p wrapper.
#   backup_file - Copy a file into ~/workstation_backups (path flattened
#       into the name) before it is edited.
#   fix_user_file_ownership - chown a file back to STARTING_USER after a
#       sudo/root write.
#   append_if_missing - Append a line to a file only if that exact line is
#       not already there (backs up /etc files).
#   replace_or_append - Replace the first line matching a regex, or append
#       the new line if none matches.
#   install_asset - Install a bundled file from assets/ (or the copy embedded in the
#       single-file build) to a root-owned path.
#   clone_or_update_repo - git clone --depth 1 as the user, or git pull
#       --ff-only if already cloned.
#   show_user_file_preview - Print the first N lines of a file between
#       separator lines.
#   ensure_user_dirs - Create directories as the real user (honors dry-run).
#   write_user_template - Write stdin to a file only if the content changed
#       (compares with cmp); used for generated scripts/configs.
#   append_block_if_missing - Append a multi-line block from stdin unless
#       the marker line is already in the file.
#   write_url_note - Write a small text file of access URLs/notes (honors
#       dry-run).
#
# Used by: nearly every module (27 modules reference functions defined
# here).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# mkdir -p wrapper.
ensure_dir() {
  mkdir -p "$1"
}


# Copy a file into ~/workstation_backups (path flattened into the name)
# before it is edited.
backup_file() {
  local file="$1"

  if [[ ! -e "$file" ]]; then
    info "No existing file to back up: $file"
    return 0
  fi

  local backup_root="${HOME}/workstation_backups"
  local sanitized_rel
  sanitized_rel="$(printf '%s' "$file" | sed 's#^/##; s#/#__#g')"
  local backup_path="${backup_root}/${sanitized_rel}.bak.$(date +%Y%m%d%H%M%S)"
  if $DRY_RUN; then
    info "[DRY-RUN] Would back up $file to $backup_path"
    return 0
  fi

  mkdir -p "$backup_root" >>"$LOG_FILE" 2>&1 || true

  if sudo cp -a "$file" "$backup_path" >>"$LOG_FILE" 2>&1; then
    success "Backed up $file to $backup_path"
    return 0
  else
    warn "Failed to back up $file"
    record_failure "backup:$(basename "$file")"
    return 1
  fi
}

# chown a file back to STARTING_USER after a sudo/root write.
fix_user_file_ownership() {
  local file="$1"
  if [[ -e "$file" ]]; then
    sudo chown "$STARTING_USER:$STARTING_USER" "$file" >>"$LOG_FILE" 2>&1 || true
  fi
}

# Append a line to a file only if that exact line is not already there
# (backs up /etc files).
append_if_missing() {
  local file="$1"
  local line="$2"
  touch "$file"

  if grep -Fqx "$line" "$file"; then
    fix_user_file_ownership "$file"
    return 0
  fi

  if [[ "$file" == /etc/* ]]; then
    backup_file "$file" || true
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would append line to $file: $line"
    return 0
  fi

  echo "$line" >> "$file"
  fix_user_file_ownership "$file"
}

# Replace the first line matching a regex, or append the new line if none
# matches.
replace_or_append() {
  local file="$1"
  local regex="$2"
  local newline="$3"

  touch "$file"

  if [[ "$file" == /etc/* ]]; then
    backup_file "$file" || true
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would update $file using regex: $regex"
    return 0
  fi

  if grep -Eq "$regex" "$file"; then
    sed -i -E "s|$regex|$newline|" "$file"
  else
    echo "$newline" >> "$file"
  fi
  fix_user_file_ownership "$file"
}

# git clone --depth 1 as the user, or git pull --ff-only if already cloned.
clone_or_update_repo() {
  local repo_url="$1"
  local target_dir="$2"

  if [[ -d "$target_dir/.git" ]]; then
    run_as_user git -C "$target_dir" pull --ff-only >>"$LOG_FILE" 2>&1 \
      && success "Updated $(basename "$target_dir")" \
      || warn "Could not update $(basename "$target_dir")"
  else
    run_as_user git clone --depth 1 "$repo_url" "$target_dir" >>"$LOG_FILE" 2>&1 \
      && success "Cloned $(basename "$target_dir")" \
      || warn "Could not clone $(basename "$target_dir")"
  fi
}

# install_asset NAME DEST MODE
#   Install a bundled helper file (assets/NAME next to setup.sh) to DEST as root:root
#   with MODE (e.g. 0755). The single-file build has no assets/ directory: build.sh
#   embeds each asset in a variable WS_ASSET_<name with non-alphanumerics as _>, and this
#   function writes that out instead. Dry-run only reports what it would do.
install_asset() {
  local name="$1" dest="$2" mode="${3:-0644}" src var tmp
  src="${SETUP_DIR:-}/assets/${name}"
  var="WS_ASSET_${name//[^A-Za-z0-9]/_}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would install bundled file ${name} to ${dest} (mode ${mode})"
    return 0
  fi

  if [[ -n "${SETUP_DIR:-}" && -f "$src" ]]; then
    sudo install -D -m "$mode" -o root -g root "$src" "$dest" >>"$LOG_FILE" 2>&1
    return
  fi
  if [[ -n "${!var:-}" ]]; then
    ws_tmpdir_init || return 1
    tmp="$WS_TMP_DIR/asset-${name}"
    printf '%s\n' "${!var}" >"$tmp" || return 1
    sudo install -D -m "$mode" -o root -g root "$tmp" "$dest" >>"$LOG_FILE" 2>&1
    return
  fi
  error "Bundled file not found: assets/${name}"
  return 1
}

# Print the first N lines of a file between separator lines.
show_user_file_preview() {
  local file="$1"
  local lines="${2:-10}"

  if [[ -f "$file" ]]; then
    echo "------------------------------------------------------------"
    sed -n "1,${lines}p" "$file"
    echo "------------------------------------------------------------"
  fi
}

# Create directories as the real user (honors dry-run).
ensure_user_dirs() {
  local dir
  for dir in "$@"; do
    if $DRY_RUN; then
      info "[DRY-RUN] Would create directory: $dir"
    else
      run_as_user mkdir -p "$dir" >>"$LOG_FILE" 2>&1 || true
      fix_user_file_ownership "$dir"
    fi
  done
}

# Write stdin to a file only if the content changed (compares with cmp);
# used for generated scripts/configs.
write_user_template() {
  local target="$1"
  local tmp
  tmp="$(mktemp)"
  cat > "$tmp"

  if [[ -f "$target" ]] && cmp -s "$tmp" "$target"; then
    rm -f "$tmp"
    info "Template already up to date: $target"
    return 0
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write template: $target"
    rm -f "$tmp"
    return 0
  fi

  run_as_user mkdir -p "$(dirname "$target")" >>"$LOG_FILE" 2>&1 || true
  cp "$tmp" "$target"
  rm -f "$tmp"
  fix_user_file_ownership "$target"
  success "Wrote template: $target"
}

# Append a multi-line block from stdin unless the marker line is already in
# the file.
append_block_if_missing() {
  local file="$1"
  local marker="$2"
  local tmp
  tmp="$(mktemp)"
  cat > "$tmp"

  touch "$file"
  if grep -Fq "$marker" "$file" 2>/dev/null; then
    rm -f "$tmp"
    info "Block already present in $file: $marker"
    fix_user_file_ownership "$file"
    return 0
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would append block to $file: $marker"
    rm -f "$tmp"
    return 0
  fi

  cat "$tmp" >> "$file"
  rm -f "$tmp"
  fix_user_file_ownership "$file"
  success "Appended block to $file: $marker"
}

# Write a small text file of access URLs/notes (honors dry-run).
write_url_note() {
  local file="$1"
  shift
  if $DRY_RUN; then
    info "[DRY-RUN] Would write URL notes to $file"
    return 0
  fi
  run_as_user bash -c 'cat > "$1"' _ "$file" <<< "$*" >>"$LOG_FILE" 2>&1 || true
  fix_user_file_ownership "$file"
}
