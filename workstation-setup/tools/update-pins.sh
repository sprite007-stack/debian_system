#!/usr/bin/env bash
# shellcheck disable=SC2034  # shims/vars below are consumed by lib/87
# ============================================================================
# tools/update-pins.sh - show what the download servers serve right now, and
#                        optionally propose new pins for downloads.conf
# ============================================================================
# WHEN TO USE IT
#   * You want to pin an entry that currently has '-' (e.g. nemo-mediainfo-tab).
#   * A pinned download started failing with "mismatch" and you want to see the new
#     value before deciding whether to accept it.
#   Run it on YOUR machine (the sandbox this tool was written in cannot reach the
#   vendor hosts), preferably on a trusted network.
#
# WHAT IT DOES
#   For every entry in downloads.conf (or only the ids you list):
#     key  entries -> downloads the key, prints every primary key's fingerprint,
#                     expiry and user id, and whether they match the current pin
#     file entries -> downloads the file, prints its SHA-256 and whether it matches
#     git  entries -> git ls-remote: prints the commit the pinned tag points to
#   Nothing is installed. Nothing is changed unless you pass --write.
#
# WHAT IT DOES NOT DO
#   It shows what the server serves TODAY. That is not proof the file is authentic:
#   a pin created from a compromised download pins the compromise. Before adopting a
#   key fingerprint, compare it with the one on the vendor's own documentation page
#   (the comments in downloads.conf say where each vendor publishes it). For files,
#   compare the SHA-256 with a checksum published by the project if there is one.
#
# USAGE
#   bash tools/update-pins.sh                  report for every entry
#   bash tools/update-pins.sh nemo-mediainfo-tab hashicorp-key
#   bash tools/update-pins.sh --write [ids]    also write downloads.conf.proposed
#
# --write creates downloads.conf.proposed next to downloads.conf: every listed entry
# that is not marked 'floating' gets the observed value as its pin. Floating entries
# (URLs whose content changes, like ".../latest/download/...") are never pinned.
# Review it (diff downloads.conf downloads.conf.proposed) and copy it over
# downloads.conf yourself; this script never overwrites downloads.conf.
# ============================================================================
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WRITE=false
IDS=()
for a in "$@"; do
  case "$a" in
    --write) WRITE=true ;;
    -h|--help) sed -n '2,/^# =====*$/p' "${BASH_SOURCE[0]}" | sed -n '1,45p'; exit 0 ;;
    -*) echo "Unknown option: $a" >&2; exit 2 ;;
    *) IDS+=("$a") ;;
  esac
done

# ---- minimal shims so lib/87 can run outside the main script ---------------
export HOME="${HOME:-/tmp}" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}"
LOG_FILE="$(mktemp "${TMPDIR:-/tmp}/wssetup-pins-log.XXXXXXXX")"
info()    { printf '  %s\n' "$*"; }
warn()    { printf '  WARN: %s\n' "$*" >&2; }
error()   { printf '  ERROR: %s\n' "$*" >&2; }
success() { printf '  %s\n' "$*"; }
command_exists() { command -v "$1" >/dev/null 2>&1; }
fix_user_file_ownership() { :; }
confirm() { return 1; }
DRY_RUN=false; NON_INTERACTIVE=true; STARTING_USER=""
SETUP_DIR="$ROOT"
# shellcheck source=/dev/null
source "$ROOT/lib/00-config.sh" >/dev/null 2>&1
LOG_FILE="${LOG_FILE}"; SETUP_DIR="$ROOT"; WS_DOWNLOADS_CONF="$ROOT/downloads.conf"
# shellcheck source=/dev/null
source "$ROOT/lib/87-secure-downloads.sh"
trap 'ws_cleanup_tmp; rm -f -- "$LOG_FILE"' EXIT

ws_registry_load || exit 1
ws_tmpdir_init || exit 1

if [[ ${#IDS[@]} -eq 0 ]]; then
  # keep the order of downloads.conf
  while IFS= read -r line; do
    line="${line%%#*}"; read -r id _ <<<"$line"
    [[ -n "${id:-}" && -n "${WS_REG_KIND[$id]:-}" ]] && IDS+=("$id")
  done <"$ROOT/downloads.conf"
fi

declare -A OBSERVED=()
changed=0

for id in "${IDS[@]}"; do
  kind="${WS_REG_KIND[$id]:-}"
  if [[ -z "$kind" ]]; then echo "== $id: not in downloads.conf"; continue; fi
  url="${WS_REG_URL[$id]}"; pin="${WS_REG_PIN[$id]}"; flag="${WS_REG_FLAG[$id]}"
  echo "== $id  ($kind$([[ "$flag" == floating ]] && echo ', floating'))"
  echo "  url : $url"
  if [[ "$kind" == "git" ]]; then
    ref="${pin%%@*}"; cur="${pin#*@}"; [[ "$pin" == *@* ]] || cur=""
    if [[ "$pin" == "-" ]]; then echo "  pinned     : none (follows the default branch)"; continue; fi
    out="$(git ls-remote "$url" "refs/tags/${ref}" "refs/tags/${ref}^{}" 2>/dev/null)"
    sha="$(printf '%s\n' "$out" | awk '/\^\{\}$/{p=$1} !/\^\{\}$/&&NF{l=$1} END{print (p!=""?p:l)}')"
    if [[ -z "$sha" ]]; then echo "  -> tag ${ref} not found (or git/network unavailable)"; continue; fi
    echo "  tag        : $ref"
    echo "  commit now : $sha"
    echo "  pinned     : ${cur:-tag only}"
    if [[ -z "$cur" ]]; then echo "  status     : tag only - commit not pinned yet"
    elif [[ "$cur" == "$sha" ]]; then echo "  status     : MATCHES the pin"
    else echo "  status     : DIFFERENT - the tag now points to another commit; compare with the project before accepting"; changed=$((changed+1)); fi
    OBSERVED["$id"]="${ref}@${sha}"
    continue
  fi
  dest="$WS_TMP_DIR/$id.pin"
  if ! ws_download "$url" "$dest" "$WS_MAX_FILE_BYTES"; then echo "  -> could not download"; continue; fi

  if [[ "$kind" == "file" ]]; then
    sha="$(ws_sha256 "$dest")"
    echo "  sha256 now : $sha"
    echo "  pinned     : ${pin}"
    if [[ "$pin" == "-" ]]; then echo "  status     : no pin yet"
    elif [[ "$pin" == "$sha" ]]; then echo "  status     : MATCHES the pin"
    else echo "  status     : DIFFERENT from the pin"; fi
    [[ "$pin" != "$sha" ]] && changed=$((changed+1))
    OBSERVED["$id"]="$sha"
  else
    fprs=()
    while IFS='|' read -r fpr val expiry uid; do
      [[ -n "$fpr" ]] || continue
      fprs+=("$fpr")
      exp_txt="no expiry"; [[ "$expiry" =~ ^[0-9]+$ ]] && exp_txt="expires $(date -d "@$expiry" +%F 2>/dev/null)"
      [[ "$val" == "r" ]] && exp_txt="REVOKED"
      echo "  key        : $(ws_fmt_fpr "$fpr")"
      echo "               ${uid:-no user id}; $exp_txt"
    done < <(ws_key_info "$dest")
    if [[ ${#fprs[@]} -eq 0 ]]; then echo "  -> no PGP key found in the download"; continue; fi
    now_csv="$(printf '%s\n' "${fprs[@]}" | sort | paste -sd, -)"
    pin_csv="$(printf '%s\n' ${pin//,/ } | sort | paste -sd, -)"
    echo "  pinned     : ${pin}"
    if [[ "$pin" == "-" ]]; then echo "  status     : no pin yet (vendor publishes no fingerprint?)"
    elif [[ "$now_csv" == "$pin_csv" ]]; then echo "  status     : MATCHES the pin"
    else echo "  status     : DIFFERENT from the pin - compare with the vendor's page before accepting"; changed=$((changed+1)); fi
    OBSERVED["$id"]="$now_csv"
  fi
done

if $WRITE; then
  out="$ROOT/downloads.conf.proposed"
  : >"$out"
  while IFS= read -r raw || [[ -n "$raw" ]]; do
    body="${raw%%#*}"
    read -r id kind url pin flag extra <<<"$body"
    if [[ -n "${id:-}" && -n "${OBSERVED[$id]:-}" && "${flag:-}" != "floating" ]]; then
      printf '%-22s %-5s %s   %s\n' "$id" "$kind" "$url" "${OBSERVED[$id]}" >>"$out"
    else
      printf '%s\n' "$raw" >>"$out"
    fi
  done <"$ROOT/downloads.conf"
  echo
  echo "Wrote $out  (floating entries untouched)."
  echo "Review:  diff downloads.conf downloads.conf.proposed"
fi
echo
echo "$changed entr$([[ $changed -eq 1 ]] && echo y || echo ies) differ from the current pins."
echo "Remember: this shows what the server serves now, not whether it is authentic."
