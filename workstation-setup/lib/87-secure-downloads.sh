# shellcheck shell=bash
# shellcheck disable=SC2024,SC2034  # SC2024: the redirect target is our own log file, intentionally written by the user not root; SC2034: WS_* results are consumed by other modules
# ============================================================================
# lib/87-secure-downloads.sh - Verified downloads (HTTPS only, private temp dir,
#                              pinned fingerprints/checksums, approve-once)
# ============================================================================
#
# WHY THIS MODULE EXISTS
#   Before this module the script fetched software with patterns like
#       curl https://... | sudo bash
#       wget -O /tmp/x.deb ... && sudo dpkg -i /tmp/x.deb
#   Nothing checked WHAT arrived, files lived at predictable names in the
#   world-writable /tmp, and root consumed them directly. This module replaces
#   all of that with one small, tested set of functions.
#
# WHAT IT PROTECTS AGAINST (and what it does not)
#   * A download being replaced, corrupted or truncated        -> pins / digests
#   * A signing key being swapped or having a second key
#     added to the same file                                   -> fingerprint allow-list
#   * Running a remote script nobody looked at                 -> approve-once gate
#   * Another local user planting a file at /tmp/<name>        -> private 0700 temp dir
#   * A file being swapped between "verified" and "used by
#     root"                                                    -> root-owned staging copy
#   * Plain-HTTP downloads or redirects to HTTP                -> https-only
#   It does NOT make an untrustworthy upstream trustworthy: a pin proves "this is
#   the file I reviewed", not "this file is safe".
#
# HOW A DOWNLOAD IS DECIDED  (details and the file format: downloads.conf)
#   pinned entry   -> compared silently; mismatch = hard failure, nothing installed
#   unpinned entry -> ws_review_gate: show SHA-256 / fingerprints, ask once, remember
#                     the answer; --non-interactive refuses unless it was approved
#                     before or --allow-unverified-downloads was given
#
# HOW TO USE IT FROM A SECTION  (examples)
#   Install an apt signing key:
#       ws_install_apt_key hashicorp-key /usr/share/keyrings/hashicorp-archive-keyring.gpg || return 1
#   Get a file, then use it:
#       ws_fetch_verified nemo-mediainfo-tab || return 1       # sets WS_FETCHED_FILE
#       ws_stage_for_root "$WS_FETCHED_FILE"  || return 1      # sets WS_STAGED_FILE
#       sudo dpkg -i "$WS_STAGED_FILE"
#   Run a downloaded script as the normal user:
#       ws_fetch_verified ohmyzsh-installer || return 1
#       run_as_user sh "$WS_FETCHED_FILE"
#   Under --dry-run every function prints what it WOULD do, downloads nothing and
#   returns success with WS_FETCHED_FILE empty, so callers must skip using the file
#   (test with:  $DRY_RUN).
#
# IMPORTANT RULES
#   * Call the ws_* functions DIRECTLY, never inside $(...) - they report results
#     through global variables (WS_FETCHED_FILE, WS_STAGED_FILE, ...) and a
#     subshell would throw those away (and leak the temp dir).
#   * Every URL used by a section must exist in downloads.conf (tools/check.sh
#     verifies this).
#   * Add new downloads to downloads.conf first, then call the helper by id.
#
# FUNCTIONS
#
#   ws_say                  Print and log one line (used for review boxes).
#   ws_sha256               SHA-256 (lowercase hex) of a file.
#   ws_norm_fpr             Normalise a PGP fingerprint (strip spaces, upper-case).
#   ws_fmt_fpr              Fingerprint in readable groups of four.
#   ws_tmpdir_init          Create the private per-run temp dir (0700).
#   ws_cleanup_tmp          Remove the temp dir and the root staging dir (guarded).
#   ws_download             HTTPS-only download with retries, limits, size checks.
#   ws_registry_valid       Validate one line of downloads.conf.
#   ws_registry_load        Read downloads.conf (file next to the script, or the copy
#                           embedded by build.sh) into the WS_REG_* arrays.
#   ws_registry_get         Look up an id; sets WS_ENTRY_URL/PIN/FLAG.
#   ws_approvals_file       Path of the approve-once record.
#   ws_approval_exists      Was this exact id+value approved before?
#   ws_approval_previous    Earlier approval of this id with a different value.
#   ws_approval_record      Remember an approval.
#   ws_review_gate          The approve-once decision (interactive / refuse / override).
#   ws_file_summary         Text block describing a downloaded file for the review.
#   ws_gpg                  gpg with a private GNUPGHOME inside the temp dir.
#   ws_key_info             List the primary keys of a key file (fingerprint, validity,
#                           expiry, user id).
#   ws_verify_key_file      Check that every key in a file is on the allow-list and
#                           none is expired or revoked.
#   ws_review_key           Review-and-approve for a key with no pinned fingerprint.
#   ws_install_apt_key      Download + verify + install a signing key as root.
#   ws_fetch_verified       Download + verify (pin) or approve a file; sets WS_FETCHED_FILE.
#   ws_stage_for_root       Copy a verified file into a root-owned dir and re-check it.
#   ws_github_release_asset Find a release asset and its published SHA-256 via the
#                           GitHub API (parses JSON with python3).
#   ws_fetch_github_release Download that asset and verify it against GitHub's digest.
#   ws_git_checkout         Clone/update a git repository at the tag (and commit) pinned
#                           in downloads.conf (kind "git").
#
# Used by: lib/65-cli-and-traps.sh (cleanup), lib/92-app-installers.sh, and the
# sections that download things (04, 05, 08, 12, 13, 14, 15, 23).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header ----

# Print a line and log it (used for the multi-line review boxes).
ws_say() {
  printf '%s\n' "$*"
  printf '%s [WS] %s\n' "$(date '+%F %T')" "$*" >>"$LOG_FILE" 2>/dev/null || true
}

# SHA-256 of a file as lowercase hex.
ws_sha256() {
  sha256sum -- "$1" | awk '{print tolower($1)}'
}

# Strip spaces/colons and upper-case a PGP fingerprint so spellings compare equal.
ws_norm_fpr() {
  printf '%s' "$1" | tr -d ' :' | tr '[:lower:]' '[:upper:]'
}

# Show a fingerprint in groups of four characters (how vendors print them).
ws_fmt_fpr() {
  printf '%s' "$1" | sed 's/.\{4\}/& /g; s/ $//'
}

# ---------------------------------------------------------------------------
# Private temp dir
# ---------------------------------------------------------------------------

# Create the per-run temp dir: mode 0700, random name. If the script runs as root
# for a normal desktop user, the dir is handed to that user so user-level
# installers (Oh-My-Zsh, JDownloader) can read what was downloaded. Root never
# executes or installs straight from here; see ws_stage_for_root.
ws_tmpdir_init() {
  if [[ -n "$WS_TMP_DIR" && -d "$WS_TMP_DIR" ]]; then
    return 0
  fi
  local d
  d="$(mktemp -d "${TMPDIR:-/tmp}/wssetup.XXXXXXXX")" || {
    error "Could not create a private temporary directory"
    return 1
  }
  chmod 0700 "$d" || return 1
  mkdir -m 0700 "$d/gnupg" || return 1
  if [[ "$(id -u)" -eq 0 && -n "${STARTING_USER:-}" && "$STARTING_USER" != "root" ]]; then
    chown "$STARTING_USER" "$d" 2>/dev/null || true
  fi
  WS_TMP_DIR="$d"
}

# Remove the temp dir and the root staging dir. Both are only removed if their
# path has our own naming pattern, is a real directory (not a symlink), so a
# wrong variable can never turn this into "rm -rf /something-important".
ws_cleanup_tmp() {
  local d="${WS_TMP_DIR:-}"
  if [[ -n "$d" ]]; then
    case "$d" in
      */wssetup.??*)
        if [[ -d "$d" && ! -L "$d" ]]; then
          rm -rf -- "$d"
        fi
        ;;
    esac
    WS_TMP_DIR=""
  fi
  d="${WS_ROOT_STAGE:-}"
  if [[ -n "$d" ]]; then
    case "$d" in
      /var/tmp/wssetup-root.??*)
        if ! sudo -n rm -rf -- "$d" 2>/dev/null; then
          warn "Could not remove the root-only staging directory $d; delete it manually."
        fi
        ;;
    esac
    WS_ROOT_STAGE=""
  fi
  return 0
}

# ---------------------------------------------------------------------------
# Download
# ---------------------------------------------------------------------------

# ws_download URL DEST [MAX_BYTES]
#   HTTPS only (also for redirects), TLS 1.2+, 3 retries, connect/total time limits.
#   The file is written to DEST.part and moved to DEST only if it is non-empty and
#   not larger than MAX_BYTES (checked again after the download because a server
#   that does not announce its size cannot be stopped by curl's own limit).
ws_download() {
  local url="$1" dest="$2" max="${3:-$WS_MAX_FILE_BYTES}"
  local part="${dest}.part" rc=0 size

  if [[ "$url" != https://* ]]; then
    error "Refusing to download over a non-HTTPS URL: $url"
    return 1
  fi

  rm -f -- "$part"
  if command_exists curl; then
    curl --fail --silent --show-error --location \
         --proto '=https' --proto-redir '=https' --tlsv1.2 \
         --retry 3 --retry-connrefused --connect-timeout 20 \
         --max-time "$WS_DOWNLOAD_TIMEOUT" --max-filesize "$max" \
         --output "$part" "$url" >>"$LOG_FILE" 2>&1 || rc=$?
  elif command_exists wget; then
    wget --https-only --secure-protocol=TLSv1_2 --tries=3 --timeout=30 \
         --quiet --output-document="$part" "$url" >>"$LOG_FILE" 2>&1 || rc=$?
  else
    error "Neither curl nor wget is installed; cannot download $url"
    return 1
  fi

  if [[ "$rc" -ne 0 ]]; then
    rm -f -- "$part"
    error "Download failed (exit $rc): $url - see $LOG_FILE"
    return 1
  fi

  size="$(stat -c %s -- "$part" 2>/dev/null || echo 0)"
  if [[ "$size" -le 0 ]]; then
    rm -f -- "$part"
    error "Downloaded file is empty: $url"
    return 1
  fi
  if [[ "$size" -gt "$max" ]]; then
    rm -f -- "$part"
    error "Downloaded file is larger than the allowed $max bytes: $url"
    return 1
  fi

  mv -f -- "$part" "$dest"
}

# ---------------------------------------------------------------------------
# Registry (downloads.conf)
# ---------------------------------------------------------------------------

# ws_registry_valid ID KIND URL PIN [FLAG] [EXTRA] - return 0 if the entry is well formed.
ws_registry_valid() {
  local id="$1" kind="$2" url="$3" pin="$4" flag="${5:-}" extra="${6:-}"
  local url_rx='^https://[A-Za-z0-9._~:/?&=%+@,-]+$'
  local key_rx='^([0-9A-Fa-f]{40}|[0-9A-Fa-f]{64})(,([0-9A-Fa-f]{40}|[0-9A-Fa-f]{64}))*$'
  local sha_rx='^[0-9A-Fa-f]{64}$'

  [[ "$id" =~ ^[a-z0-9][a-z0-9-]*$ ]] || return 1
  [[ -z "$extra" ]] || return 1
  [[ "$url" =~ $url_rx ]] || return 1
  case "$kind" in
    key)  [[ "$pin" == "-" || "$pin" =~ $key_rx ]] || return 1 ;;
    file) [[ "$pin" == "-" || "$pin" =~ $sha_rx ]] || return 1 ;;
    git)  [[ "$pin" == "-" || "$pin" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*(@[0-9a-f]{40})?$ ]] || return 1 ;;
    *)    return 1 ;;
  esac
  [[ -z "$flag" || "$flag" == "floating" ]] || return 1
  return 0
}

# Read downloads.conf once. Search order: $WS_DOWNLOADS_CONF, $SETUP_DIR/downloads.conf,
# then the copy that build.sh embeds in the single-file build (WS_REGISTRY_EMBEDDED).
# Malformed lines are skipped with a warning (using an id that was skipped fails closed).
ws_registry_load() {
  [[ "$WS_REG_LOADED" == true ]] && return 0

  local text="" src="" f line id kind url pin flag extra
  local -a candidates=()
  [[ -n "${WS_DOWNLOADS_CONF:-}" ]] && candidates+=("$WS_DOWNLOADS_CONF")
  [[ -n "${SETUP_DIR:-}" ]] && candidates+=("${SETUP_DIR}/downloads.conf")

  for f in ${candidates[@]+"${candidates[@]}"}; do
    if [[ -r "$f" ]]; then
      text="$(cat "$f")"
      src="$f"
      break
    fi
  done
  if [[ -z "$src" && -n "${WS_REGISTRY_EMBEDDED:-}" ]]; then
    text="$WS_REGISTRY_EMBEDDED"
    src="(embedded copy)"
  fi
  if [[ -z "$src" ]]; then
    error "downloads.conf was not found (looked next to setup.sh and in the built-in copy)."
    return 1
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    id="" kind="" url="" pin="" flag="" extra=""
    read -r id kind url pin flag extra <<<"$line"
    [[ -z "$id" ]] && continue
    if ! ws_registry_valid "$id" "$kind" "$url" "$pin" "$flag" "$extra"; then
      warn "downloads.conf ($src): ignoring malformed entry '$id'"
      continue
    fi
    WS_REG_KIND["$id"]="$kind"
    WS_REG_URL["$id"]="$url"
    if [[ "$pin" == "-" ]]; then
      WS_REG_PIN["$id"]="-"
    elif [[ "$kind" == "key" ]]; then
      WS_REG_PIN["$id"]="$(ws_norm_fpr "$pin")"
    elif [[ "$kind" == "git" ]]; then
      WS_REG_PIN["$id"]="$pin"
    else
      WS_REG_PIN["$id"]="${pin,,}"
    fi
    WS_REG_FLAG["$id"]="${flag:--}"
  done <<<"$text"

  WS_REG_LOADED=true
  return 0
}

# ws_registry_get ID KIND - set WS_ENTRY_URL / WS_ENTRY_PIN / WS_ENTRY_FLAG or fail.
ws_registry_get() {
  local id="$1" kind="$2"
  ws_registry_load || return 1
  if [[ -z "${WS_REG_KIND[$id]:-}" ]]; then
    error "Download '$id' is not listed (or is malformed) in downloads.conf"
    return 1
  fi
  if [[ "${WS_REG_KIND[$id]}" != "$kind" ]]; then
    error "Download '$id' is a '${WS_REG_KIND[$id]}' entry, expected '$kind'"
    return 1
  fi
  WS_ENTRY_URL="${WS_REG_URL[$id]}"
  WS_ENTRY_PIN="${WS_REG_PIN[$id]}"
  WS_ENTRY_FLAG="${WS_REG_FLAG[$id]}"
  return 0
}

# ---------------------------------------------------------------------------
# Approve-once memory
# ---------------------------------------------------------------------------

ws_approvals_file() {
  printf '%s' "${APPROVALS_FILE:-${STATE_DIR}/approved-downloads.tsv}"
}

# ws_approval_exists ID VALUE - was exactly this value approved for this id before?
ws_approval_exists() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 1
  awk -F'\t' -v id="$1" -v v="$2" '$2==id && $3==v {found=1} END{exit !found}' "$f"
}

# ws_approval_previous ID - print "date<TAB>value" of the latest earlier approval of this id.
ws_approval_previous() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 0
  awk -F'\t' -v id="$1" '$2==id {d=$1; v=$3} END{if (d != "") printf "%s\t%s\n", d, v}' "$f"
}

# ws_approval_date ID VALUE - print the date this exact value was approved.
ws_approval_date() {
  local f
  f="$(ws_approvals_file)"
  [[ -f "$f" ]] || return 0
  awk -F'\t' -v id="$1" -v v="$2" '$2==id && $3==v {d=$1} END{print d}' "$f"
}

# ws_approval_record ID VALUE URL - append an approval.
ws_approval_record() {
  local f dir
  f="$(ws_approvals_file)"
  dir="$(dirname "$f")"
  mkdir -p "$dir" 2>/dev/null || true
  printf '%s\t%s\t%s\t%s\n' "$(date -Iseconds 2>/dev/null || date)" "$1" "$2" "$3" >>"$f" 2>/dev/null \
    || warn "Could not record the approval in $f"
  fix_user_file_ownership "$dir" 2>/dev/null || true
  fix_user_file_ownership "$f" 2>/dev/null || true
}

# ws_review_gate ID WHAT VALUE URL SUMMARY
#   The decision for anything that has no pin.
#     - exact VALUE approved before           -> continue silently
#     - --allow-unverified-downloads           -> continue with a loud warning (not remembered)
#     - --non-interactive                      -> refuse
#     - interactive                            -> show SUMMARY, ask (default No), remember a Yes
#   If the id was approved earlier with a DIFFERENT value, that is called out first:
#   it is the one situation where a changed file is worth a second look.
ws_review_gate() {
  local id="$1" what="$2" value="$3" url="$4" summary="$5"
  local prev prev_date prev_val when

  if ws_approval_exists "$id" "$value"; then
    when="$(ws_approval_date "$id" "$value")"
    info "Unchanged since you approved it (${when:-earlier}): $id"
    return 0
  fi

  prev="$(ws_approval_previous "$id")"
  if [[ -n "$prev" ]]; then
    prev_date="${prev%%$'\t'*}"
    prev_val="${prev#*$'\t'}"
    warn "CHANGED: '$id' is different from the version you approved on ${prev_date}."
    warn "  approved before : ${prev_val}"
    warn "  offered now     : ${value}"
    warn "  Upstream may simply have released a new version - or something is wrong."
  fi

  ws_say ""
  ws_say "------------------------------------------------------------"
  ws_say "REVIEW REQUIRED: ${what} '${id}' has no pinned value in downloads.conf"
  ws_say "  Source: ${url}"
  printf '%s\n' "$summary" | while IFS= read -r line; do ws_say "  ${line}"; done
  ws_say "  The script cannot verify this automatically. If the vendor publishes a"
  ws_say "  value, compare it with the one above before approving."
  ws_say "------------------------------------------------------------"

  if [[ "$ALLOW_UNVERIFIED_DOWNLOADS" == true ]]; then
    warn "Continuing WITHOUT verification because --allow-unverified-downloads was given: $id"
    return 0
  fi

  if $NON_INTERACTIVE; then
    error "Refusing unverified download in non-interactive mode: $id"
    error "  Approve it once interactively, pin it in downloads.conf (tools/update-pins.sh),"
    error "  or run with --allow-unverified-downloads if you accept the risk."
    return 1
  fi

  if confirm "Trust this ${what} and continue?" "N"; then
    ws_approval_record "$id" "$value" "$url"
    success "Approved and remembered: $id"
    return 0
  fi
  warn "Not approved: $id"
  return 1
}

# ws_file_summary FILE SHA - text for the review box: size, SHA-256, and for small
# text files (flatpakref, config snippets) the full content so it can be read.
ws_file_summary() {
  local file="$1" sha="$2" size
  size="$(stat -c %s -- "$file" 2>/dev/null || echo '?')"
  printf 'Size   : %s bytes\n' "$size"
  printf 'SHA-256: %s\n' "$sha"
  if [[ "$size" =~ ^[0-9]+$ && "$size" -le 8192 ]] && grep -Iq . "$file" 2>/dev/null; then
    printf 'Content (file is small enough to show in full):\n'
    sed 's/^/    | /' "$file"
  else
    printf 'The file is kept until this script exits, so you can inspect it in another\n'
    printf 'terminal first:  %s\n' "$file"
  fi
}

# ---------------------------------------------------------------------------
# PGP keys
# ---------------------------------------------------------------------------

# gpg with a private GNUPGHOME inside the temp dir, so checking a key never touches
# the user's own ~/.gnupg.
ws_gpg() {
  GNUPGHOME="$WS_TMP_DIR/gnupg" gpg --batch --no-tty --quiet "$@"
}

# ws_key_info FILE - one line per PRIMARY key in FILE (armored or binary):
#   FINGERPRINT|VALIDITY|EXPIRY_EPOCH|USER_ID
# Sub-keys are ignored on purpose: apt trusts a sub-key through its primary key.
ws_key_info() {
  ws_gpg --with-colons --show-keys "$1" 2>/dev/null | awk -F: '
    function flush() { if (have) printf "%s|%s|%s|%s\n", fpr, val, expiry, uid }
    $1 == "pub" { flush(); have = 1; val = $2; expiry = $7; fpr = ""; uid = ""; want = 1; next }
    $1 == "fpr" && want { fpr = $10; want = 0; next }
    $1 == "uid" && uid == "" { uid = $10; next }
    END { flush() }'
}

# ws_verify_key_file FILE FPR_CSV
#   Passes only if FILE holds at least one key, EVERY primary key in it is on the
#   allow-list FPR_CSV, and none is revoked or expired. Sets WS_LAST_KEY_FPRS.
ws_verify_key_file() {
  local file="$1" pin_csv="$2" fpr val expiry uid now a found=0 rc=0
  local -A allowed=()
  for a in ${pin_csv//,/ }; do
    allowed["$(ws_norm_fpr "$a")"]=1
  done
  now="$(date +%s)"
  WS_LAST_KEY_FPRS=""

  while IFS='|' read -r fpr val expiry uid; do
    [[ -n "$fpr" ]] || continue
    found=$((found + 1))
    WS_LAST_KEY_FPRS+="${WS_LAST_KEY_FPRS:+,}${fpr}"
    if [[ -z "${allowed[$fpr]:-}" ]]; then
      error "Key not on the allow-list: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
    if [[ "$val" == "r" ]]; then
      error "Key is REVOKED: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
    if [[ "$val" == "e" || ( "$expiry" =~ ^[0-9]+$ && "$expiry" -le "$now" ) ]]; then
      error "Key has EXPIRED: $(ws_fmt_fpr "$fpr") (${uid:-no user id})"
      rc=1
    fi
  done < <(ws_key_info "$file")

  if [[ "$found" -eq 0 ]]; then
    error "No PGP public key found in the downloaded file"
    return 1
  fi
  if [[ "$rc" -ne 0 ]]; then
    error "Expected only: $(printf '%s ' "${!allowed[@]}")"
    return 1
  fi
  return 0
}

# ws_review_key ID URL FILE - approve-once for a key that has no pinned fingerprint.
# The remembered value is the sorted list of fingerprints, so it does not depend on
# whether the file is armored or binary.
ws_review_key() {
  local id="$1" url="$2" file="$3"
  local fpr val expiry uid now summary="" list="" n=0 bad=0 exp_txt
  local -a fprs=()
  now="$(date +%s)"
  while IFS='|' read -r fpr val expiry uid; do
    [[ -n "$fpr" ]] || continue
    n=$((n + 1))
    fprs+=("$fpr")
    if [[ "$expiry" =~ ^[0-9]+$ ]]; then
      exp_txt="expires $(date -d "@$expiry" +%F 2>/dev/null || echo "$expiry")"
      [[ "$expiry" -le "$now" ]] && { exp_txt="EXPIRED $(date -d "@$expiry" +%F 2>/dev/null)"; bad=1; }
    else
      exp_txt="does not expire"
    fi
    [[ "$val" == "r" ]] && { exp_txt="REVOKED"; bad=1; }
    summary+="Key ${n}: $(ws_fmt_fpr "$fpr")"$'\n'"       ${uid:-no user id} - ${exp_txt}"$'\n'
  done < <(ws_key_info "$file")

  if [[ "$n" -eq 0 ]]; then
    error "No PGP public key found in the downloaded file: $id"
    return 1
  fi
  if [[ "$bad" -ne 0 ]]; then
    error "The downloaded key file contains an expired or revoked key: $id"
    return 1
  fi
  list="$(printf '%s\n' "${fprs[@]}" | sort | paste -sd, -)"
  WS_LAST_KEY_FPRS="$list"
  ws_review_gate "$id" "PGP signing key" "$list" "$url" "${summary%$'\n'}"
}

# ---------------------------------------------------------------------------
# Public: signing keys
# ---------------------------------------------------------------------------

# ws_install_apt_key ID DEST
#   Download the key registered under ID, verify it (pinned fingerprints, or
#   review-and-approve when the pin is '-'), and install it as DEST:
#     DEST ending in .asc  -> installed as downloaded (must be armored text)
#     any other name       -> installed in binary form (armored keys are converted)
#   The result is root:root 0644, written to DEST.new first and then renamed, so apt
#   never sees a half-written key. The fingerprints are checked on the FINAL bytes
#   that get installed, not only on the download.
ws_install_apt_key() {
  local id="$1" dest="$2" raw final staged armored=false pin

  ws_registry_get "$id" key || return 1
  pin="$WS_ENTRY_PIN"

  if $DRY_RUN; then
    if [[ "$pin" == "-" ]]; then
      info "[DRY-RUN] Would download signing key '$id' from $WS_ENTRY_URL, ask you to approve its fingerprint, and install it as $dest"
    else
      info "[DRY-RUN] Would download signing key '$id' from $WS_ENTRY_URL, require fingerprint ${pin}, and install it as $dest"
    fi
    return 0
  fi

  ws_tmpdir_init || return 1
  raw="$WS_TMP_DIR/$id.key"
  final="$WS_TMP_DIR/$id.keyring"
  # A section can run twice in one session; gpg --dearmor refuses to overwrite.
  rm -f -- "$raw" "$final"

  ws_download "$WS_ENTRY_URL" "$raw" "$WS_MAX_KEY_BYTES" || return 1

  if grep -q -- '-----BEGIN PGP PUBLIC KEY BLOCK-----' "$raw" 2>/dev/null; then
    armored=true
  fi

  case "$dest" in
    *.asc)
      if [[ "$armored" != true ]]; then
        error "Key '$id' was not delivered as armored text but $dest needs that format"
        return 1
      fi
      cp -- "$raw" "$final" || return 1
      ;;
    *)
      if [[ "$armored" == true ]]; then
        ws_gpg --dearmor --output "$final" "$raw" || {
          error "Could not convert key '$id' to binary form"
          return 1
        }
      else
        cp -- "$raw" "$final" || return 1
      fi
      ;;
  esac

  if [[ "$pin" == "-" ]]; then
    ws_review_key "$id" "$WS_ENTRY_URL" "$final" || return 1
  else
    if ! ws_verify_key_file "$final" "$pin"; then
      error "Signing key '$id' does NOT match the fingerprint(s) pinned in downloads.conf."
      error "  Pinned : $(printf '%s ' ${pin//,/ })"
      error "  Found  : ${WS_LAST_KEY_FPRS:-none}"
      error "  If the vendor rotated its key, confirm the new fingerprint on the vendor's"
      error "  own page, then update downloads.conf (tools/update-pins.sh helps)."
      return 1
    fi
    info "Signing key '$id' verified: $(ws_fmt_fpr "${WS_LAST_KEY_FPRS%%,*}")"
  fi

  WS_VERIFIED_SHA["$final"]="$(ws_sha256 "$final")"
  ws_stage_for_root "$final" || return 1
  staged="$WS_STAGED_FILE"

  sudo install -d -m 0755 "$(dirname "$dest")" >>"$LOG_FILE" 2>&1 || {
    error "Could not create $(dirname "$dest")"
    return 1
  }
  sudo install -m 0644 -o root -g root "$staged" "${dest}.new" >>"$LOG_FILE" 2>&1 \
    && sudo mv -f "${dest}.new" "$dest" >>"$LOG_FILE" 2>&1 || {
      sudo rm -f "${dest}.new" >>"$LOG_FILE" 2>&1 || true
      error "Could not install the signing key to $dest"
      return 1
    }
  success "Installed signing key '$id' as $dest"
  return 0
}

# ---------------------------------------------------------------------------
# Public: files
# ---------------------------------------------------------------------------

# ws_fetch_verified ID [MAX_BYTES]
#   Download the file registered under ID into the private temp dir and verify it:
#     pinned    -> SHA-256 must match, otherwise hard failure (file deleted)
#     unpinned  -> ws_review_gate (approve once / refuse in non-interactive mode)
#   On success WS_FETCHED_FILE is the path and WS_FETCHED_SHA256 its hash. Under
#   --dry-run nothing is downloaded and WS_FETCHED_FILE stays empty.
ws_fetch_verified() {
  local id="$1" max="${2:-$WS_MAX_FILE_BYTES}" file sha pin
  WS_FETCHED_FILE=""
  WS_FETCHED_SHA256=""

  ws_registry_get "$id" file || return 1
  pin="$WS_ENTRY_PIN"

  if $DRY_RUN; then
    if [[ "$pin" == "-" ]]; then
      info "[DRY-RUN] Would download '$id' from $WS_ENTRY_URL and ask you to approve its SHA-256"
    else
      info "[DRY-RUN] Would download '$id' from $WS_ENTRY_URL and require SHA-256 ${pin}"
    fi
    return 0
  fi

  ws_tmpdir_init || return 1
  file="$WS_TMP_DIR/$id.download"
  ws_download "$WS_ENTRY_URL" "$file" "$max" || return 1
  sha="$(ws_sha256 "$file")"

  if [[ "$pin" != "-" ]]; then
    if [[ "$sha" != "$pin" ]]; then
      rm -f -- "$file"
      error "SHA-256 mismatch for '$id' - NOT using the download."
      error "  Pinned in downloads.conf: $pin"
      error "  Downloaded just now     : $sha"
      if [[ "$WS_ENTRY_FLAG" == "floating" ]]; then
        error "  This URL serves changing content; remove the pin or refresh it."
      else
        error "  If upstream published a new version, review it and run tools/update-pins.sh."
      fi
      return 1
    fi
    info "Verified '$id': SHA-256 matches the pin in downloads.conf"
  else
    ws_review_gate "$id" "download" "$sha" "$WS_ENTRY_URL" "$(ws_file_summary "$file" "$sha")" || {
      rm -f -- "$file"
      return 1
    }
  fi

  # When running as root for a desktop user, let that user read the file (the
  # private dir is theirs too). Root never trusts it again without re-hashing.
  if [[ "$(id -u)" -eq 0 && -n "${STARTING_USER:-}" && "$STARTING_USER" != "root" ]]; then
    chown "$STARTING_USER" "$file" 2>/dev/null || true
  fi

  WS_VERIFIED_SHA["$file"]="$sha"
  WS_FETCHED_FILE="$file"
  WS_FETCHED_SHA256="$sha"
  return 0
}

# ws_stage_for_root FILE
#   Anything root is going to install or unpack (dpkg -i, unzip, flatpak install,
#   apt key) is first copied into a root-only directory and hashed again THERE, so a
#   process running as the normal user cannot swap the file between "verified" and
#   "used". Only files that passed verification (listed in WS_VERIFIED_SHA) are
#   accepted. Sets WS_STAGED_FILE.
ws_stage_for_root() {
  local src="$1" expected actual name
  WS_STAGED_FILE=""

  expected="${WS_VERIFIED_SHA[$src]:-}"
  if [[ -z "$expected" ]]; then
    error "Refusing to hand an unverified file to root: $src"
    return 1
  fi
  if [[ -z "$WS_ROOT_STAGE" ]]; then
    WS_ROOT_STAGE="$(sudo mktemp -d /var/tmp/wssetup-root.XXXXXXXX)" || {
      WS_ROOT_STAGE=""
      error "Could not create the root-only staging directory"
      return 1
    }
  fi
  name="$(basename -- "$src")"
  sudo install -m 0600 -o root -g root "$src" "$WS_ROOT_STAGE/$name" >>"$LOG_FILE" 2>&1 || {
    error "Could not stage $name for root"
    return 1
  }
  actual="$(sudo sha256sum -- "$WS_ROOT_STAGE/$name" | awk '{print tolower($1)}')"
  if [[ "$actual" != "$expected" ]]; then
    sudo rm -f -- "$WS_ROOT_STAGE/$name" >>"$LOG_FILE" 2>&1 || true
    error "File changed after it was verified (expected $expected, got $actual): $name"
    return 1
  fi
  WS_STAGED_FILE="$WS_ROOT_STAGE/$name"
  return 0
}

# ---------------------------------------------------------------------------
# Public: GitHub release assets (used for WinBoat, whose URL changes every release)
# ---------------------------------------------------------------------------

# ws_github_release_asset OWNER/REPO NAME_REGEX
#   Ask the GitHub API for the latest release and pick the first asset whose NAME
#   matches NAME_REGEX. Sets WS_GH_TAG, WS_GH_NAME, WS_GH_URL and WS_GH_SHA256 (the
#   digest GitHub publishes for the asset; empty if GitHub did not publish one).
#   The asset URL must be a github.com release download of the SAME repository.
ws_github_release_asset() {
  local repo="$1" rx="$2" json out
  local -a lines=()
  local repo_rx='^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$'
  local name_rx='^[A-Za-z0-9._+-]+$'
  WS_GH_TAG="" WS_GH_NAME="" WS_GH_URL="" WS_GH_SHA256=""

  [[ "$repo" =~ $repo_rx ]] || { error "Invalid GitHub repository name: $repo"; return 1; }
  ws_tmpdir_init || return 1
  json="$WS_TMP_DIR/release-${repo//\//_}.json"
  ws_download "https://api.github.com/repos/${repo}/releases/latest" "$json" "$WS_MAX_JSON_BYTES" || return 1

  if command_exists python3; then
    out="$(python3 -I - "$json" "$rx" "$repo" <<'PY'
import json, re, sys
path, rx, repo = sys.argv[1:4]
with open(path, encoding="utf-8") as fh:
    data = json.load(fh)
tag = data.get("tag_name") or ""
prefix = "https://github.com/%s/releases/download/" % repo
for asset in data.get("assets") or []:
    name = asset.get("name") or ""
    url = asset.get("browser_download_url") or ""
    if re.search(rx, name) and url.startswith(prefix):
        digest = asset.get("digest") or ""
        digest = digest[7:].lower() if digest.startswith("sha256:") else ""
        print(tag)
        print(name)
        print(url)
        print(digest)
        sys.exit(0)
sys.exit(3)
PY
    )" || { error "No asset matching '$rx' in the latest release of $repo"; return 1; }
    mapfile -t lines <<<"$out"
    WS_GH_TAG="${lines[0]:-}"
    WS_GH_NAME="${lines[1]:-}"
    WS_GH_URL="${lines[2]:-}"
    WS_GH_SHA256="${lines[3]:-}"
  else
    warn "python3 is not available: cannot read GitHub's published digest, falling back to URL matching only."
    WS_GH_URL="$(grep -oE "https://github\.com/${repo}/releases/download/[^\"]+" "$json" | grep -E "$rx" | head -n1)"
    WS_GH_NAME="$(basename -- "$WS_GH_URL")"
  fi

  if [[ -z "$WS_GH_URL" || ! "$WS_GH_NAME" =~ $name_rx ]]; then
    error "No usable release asset matching '$rx' in the latest release of $repo"
    return 1
  fi
  return 0
}

# ws_fetch_github_release ID OWNER/REPO NAME_REGEX
#   Download the matching asset and verify it against the SHA-256 GitHub publishes
#   for it (a mismatch is a hard failure). If GitHub published no digest, fall back
#   to approve-once under ID. Sets WS_FETCHED_FILE / WS_FETCHED_SHA256 and keeps
#   WS_GH_TAG / WS_GH_NAME for messages.
ws_fetch_github_release() {
  local id="$1" repo="$2" rx="$3" file sha
  WS_FETCHED_FILE=""
  WS_FETCHED_SHA256=""

  if $DRY_RUN; then
    info "[DRY-RUN] Would look up the latest ${repo} release, download the asset matching '${rx}' and check it against GitHub's published SHA-256"
    return 0
  fi

  ws_github_release_asset "$repo" "$rx" || return 1
  file="$WS_TMP_DIR/$WS_GH_NAME"
  ws_download "$WS_GH_URL" "$file" "$WS_MAX_FILE_BYTES" || return 1
  sha="$(ws_sha256 "$file")"
  info "Release ${WS_GH_TAG:-?}: ${WS_GH_NAME}  sha256=${sha}"

  if [[ -n "$WS_GH_SHA256" ]]; then
    if [[ "$sha" != "$WS_GH_SHA256" ]]; then
      rm -f -- "$file"
      error "SHA-256 of the download does not match the digest GitHub publishes for it."
      error "  GitHub says : $WS_GH_SHA256"
      error "  Downloaded  : $sha"
      return 1
    fi
    success "Matches the SHA-256 digest GitHub publishes for this release asset"
  else
    warn "GitHub published no digest for ${WS_GH_NAME}; falling back to manual approval."
    ws_review_gate "$id" "release asset" "$sha" "$WS_GH_URL" "$(ws_file_summary "$file" "$sha")" || {
      rm -f -- "$file"
      return 1
    }
  fi

  WS_VERIFIED_SHA["$file"]="$sha"
  WS_FETCHED_FILE="$file"
  WS_FETCHED_SHA256="$sha"
  return 0
}

# ---------------------------------------------------------------------------
# Public: git repositories (zsh plugins, Powerlevel10k)
# ---------------------------------------------------------------------------

# ws_git_checkout ID DEST
#   Registry kind "git": pin is  TAG  or  TAG@COMMIT40  (or '-' = unpinned).
#     fresh DEST    -> shallow clone of TAG into the private temp dir, check that HEAD is
#                      COMMIT (if given), only then move it to DEST. A wrong commit leaves
#                      nothing behind.
#     existing DEST -> fetch TAG and switch to it (old clones that followed the default
#                      branch are moved onto the pinned tag); COMMIT is checked again.
#     unpinned      -> behaves like before (clone_or_update_repo) with a warning.
#   Runs git as the desktop user. A TAG alone protects against accidental drift, but a
#   tag can be moved by its owner; add @COMMIT (tools/update-pins.sh prints it) to pin
#   the exact content. Failure returns 1 and leaves any existing DEST untouched.
ws_git_checkout() {
  local id="$1" dest="$2" ref commit="" url tmp head
  ws_registry_get "$id" git || return 1
  url="$WS_ENTRY_URL"

  if [[ "$WS_ENTRY_PIN" == "-" ]]; then
    warn "'$id' is not pinned in downloads.conf: following the repository's default branch."
    if $DRY_RUN; then
      info "[DRY-RUN] Would clone/update $url into $dest"
      return 0
    fi
    clone_or_update_repo "$url" "$dest"
    return 0
  fi

  ref="${WS_ENTRY_PIN%%@*}"
  [[ "$WS_ENTRY_PIN" == *@* ]] && commit="${WS_ENTRY_PIN#*@}"

  if $DRY_RUN; then
    info "[DRY-RUN] Would check out $url at ${ref}${commit:+ (commit ${commit:0:12})} into $dest"
    return 0
  fi

  if [[ -d "$dest/.git" ]]; then
    if run_as_user git -C "$dest" -c advice.detachedHead=false fetch --depth 1 origin "refs/tags/${ref}:refs/tags/${ref}" >>"$LOG_FILE" 2>&1 \
       && run_as_user git -C "$dest" -c advice.detachedHead=false checkout --force "refs/tags/${ref}" >>"$LOG_FILE" 2>&1; then
      head="$(run_as_user git -C "$dest" rev-parse HEAD 2>/dev/null)"
    else
      warn "Could not move $(basename "$dest") to ${ref}; leaving it as it was"
      return 1
    fi
  else
    ws_tmpdir_init || return 1
    tmp="$WS_TMP_DIR/git-$id"
    if ! run_as_user git -c advice.detachedHead=false clone --depth 1 --branch "$ref" "$url" "$tmp" >>"$LOG_FILE" 2>&1; then
      warn "Could not clone $url at ${ref}"
      return 1
    fi
    head="$(run_as_user git -C "$tmp" rev-parse HEAD 2>/dev/null)"
    if [[ -n "$commit" && "$head" != "$commit" ]]; then
      error "'$id' at ${ref} is commit ${head}, not the pinned ${commit} - NOT installing it."
      return 1
    fi
    if ! run_as_user mv -- "$tmp" "$dest" >>"$LOG_FILE" 2>&1; then
      error "Could not move the verified clone to $dest"
      return 1
    fi
  fi

  if [[ -n "$commit" && "$head" != "$commit" ]]; then
    error "$(basename "$dest") at ${ref} is commit ${head}, not the pinned ${commit}."
    return 1
  fi
  success "$(basename "$dest") at ${ref} (${head:0:12})"
  return 0
}
