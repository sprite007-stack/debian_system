# shellcheck shell=bash
# ============================================================================
# sections/29-media-download-toolkit.sh - Section 29 - Media / Download Power Toolkit
# ============================================================================
#
# Menu category : Applications and Productivity (apps)
# Menu number   : 17   (legacy section ID 29)
# Entry point   : section_29_media_download_power_toolkit()   registered in SECTION_FUNCS[29]
# Pre-change backup prompt : no
# In build profiles       : media, full
#
# WHAT IT DOES
#
# Media/download tooling: yt-dlp, ffmpeg, mediainfo, jq, aria2 (optional
# handbrake-cli, atomicparsley, python3-mutagen). Creates the folder layout
# (~/Projects/media-tools with scripts/config, ~/Downloads/Media,
# ~/Downloads/Temp, a JDownloader folder) and example scripts.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----


# ---------- Section 29 ----------
section_29_media_download_power_toolkit() {
  show_section_header "Section 29 - Media / Download Power Toolkit"

  local required_pkgs=(yt-dlp ffmpeg mediainfo jq aria2)
  local optional_pkgs=(handbrake-cli atomicparsley python3-mutagen)
  local installed_now=() skipped=() failed_required=() failed_optional=()
  local media_root="${STARTING_HOME}/Projects/media-tools"
  local scripts_dir="${media_root}/scripts"
  local config_dir="${media_root}/config"
  local jd_dir="${STARTING_HOME}/Downloads/JDownloader"
  local media_dir="${STARTING_HOME}/Downloads/Media"
  local temp_dir="${STARTING_HOME}/Downloads/Temp"
  local aria2_dir="${STARTING_HOME}/.aria2"

  info "Installing media and download toolkit packages..."
  install_package_group "Media / Download Power Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional

  info "Creating media/download folder layout..."
  ensure_user_dirs "${STARTING_HOME}/Downloads" "$jd_dir" "$media_dir" "$temp_dir" "$media_root" "$scripts_dir" "$config_dir" "$aria2_dir"

  write_user_template "$scripts_dir/yt-dlp-best.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url> [extra yt-dlp args...]" >&2
  exit 1
fi
yt-dlp \
  -f "bestvideo+bestaudio/best" \
  --merge-output-format mp4 \
  --embed-metadata \
  --embed-thumbnail \
  --add-metadata \
  --no-playlist \
  "$@"
EOT

  write_user_template "$scripts_dir/yt-dlp-audio.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url> [extra yt-dlp args...]" >&2
  exit 1
fi
yt-dlp -x --audio-format mp3 --audio-quality 0 "$@"
EOT

  write_user_template "$scripts_dir/convert-to-mp4.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 ]]; then
  echo "Usage: $(basename "$0") <input-file> <output-file.mp4>" >&2
  exit 1
fi
ffmpeg -i "$1" -c:v libx264 -preset fast -crf 23 -c:a aac "$2"
EOT

  write_user_template "$scripts_dir/media-info.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") <media-file>" >&2
  exit 1
fi
mediainfo "$1"
EOT

  write_user_template "$scripts_dir/flaresolverr-test.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") <url>" >&2
  exit 1
fi
curl -sS -X POST http://localhost:8192/v1 \
  -H "Content-Type: application/json" \
  -d "{\"cmd\":\"request.get\",\"url\":\"$1\"}" | jq .
EOT

  write_user_template "$scripts_dir/aria2-download.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <url-or-metalink> [extra aria2c args...]" >&2
  exit 1
fi
aria2c --conf-path="$HOME/.aria2/aria2.conf" "$@"
EOT

  write_user_template "$aria2_dir/aria2.conf" <<'EOT'
continue=true
max-connection-per-server=16
split=16
min-split-size=1M
max-concurrent-downloads=3
file-allocation=none
summary-interval=60
EOT

  write_user_template "$media_root/jdownloader_optimization.txt" <<'EOT'
JDownloader optimization notes for LMDE 7 + v41

Recommended JDownloader settings:
1. Settings > Account Manager
   - Add premium accounts such as Real-Debrid where applicable.
   - Keep premium accounts enabled and preferred.

2. Settings > Downloads
   - Max simultaneous downloads: 2 to 5
   - Max chunks per download: 4 to 8 for most premium/direct links
   - Download folder suggestion: ~/Downloads/JDownloader

3. Settings > LinkGrabber
   - Enable clipboard monitoring if you want auto-capture.
   - Enable deep decrypt analysis for stubborn links.
   - Use auto-confirm only if you trust the sources you are collecting from.

4. Settings > Reconnect
   - Disable reconnect when using Real-Debrid or premium resolvers.

5. Captcha / browser workflow
   - Use Brave with the MyJDownloader browser extension for Cloudflare/login/cookie-heavy sites.
   - FlareSolverr is useful as an assist tool, but JDownloader does not have a native global FlareSolverr setting.
EOT

  write_user_template "$media_root/real-debrid-workflow.txt" <<'EOT'
Real-Debrid + JDownloader workflow

1. Open JDownloader > Settings > Account Manager > Add.
2. Search for real-debrid.com and add the account.
3. If normal login fails, use the Real-Debrid API token from your account page where supported by the plugin.
4. Paste supported host links or magnet links into JDownloader.
5. JDownloader should resolve supported links through Real-Debrid and download direct/premium links.

Best practices:
- Keep reconnect disabled.
- Prefer 2 to 5 simultaneous downloads.
- Use 4 to 8 chunks per download as a starting point.
- If a link does not use Real-Debrid, confirm the account is enabled and the host is supported.
EOT

  write_user_template "$media_root/browser-to-jd-guide.txt" <<'EOT'
Brave Browser + MyJDownloader workflow

Recommended setup:
1. Create a dedicated Brave profile called Bryan Downloads.
2. Install the MyJDownloader browser extension in that profile.
3. Log into the same MyJDownloader account inside JDownloader and the browser extension.
4. For protected sites, open the page in Brave, complete any browser challenge, then send links to JDownloader from the extension.

For stubborn sites:
- Temporarily lower Brave Shields for that specific site.
- Keep cookies/session data in the dedicated download profile.
- Use FlareSolverr test helper only for troubleshooting or extracting challenge-solved responses.
EOT

  write_user_template "$media_root/media_folder_layout.txt" <<EOT
Recommended folder layout created by Section 29:

${STARTING_HOME}/Downloads/JDownloader
${STARTING_HOME}/Downloads/Media
${STARTING_HOME}/Downloads/Temp
${STARTING_HOME}/Projects/media-tools
${STARTING_HOME}/Projects/media-tools/scripts
${STARTING_HOME}/Projects/media-tools/config

Suggested use:
- JDownloader default folder: ${STARTING_HOME}/Downloads/JDownloader
- Temporary downloads: ${STARTING_HOME}/Downloads/Temp
- Finished media/manual organization: ${STARTING_HOME}/Downloads/Media
EOT

  if ! $DRY_RUN; then
    run_as_user chmod +x \
      "$scripts_dir/yt-dlp-best.sh" \
      "$scripts_dir/yt-dlp-audio.sh" \
      "$scripts_dir/convert-to-mp4.sh" \
      "$scripts_dir/media-info.sh" \
      "$scripts_dir/flaresolverr-test.sh" \
      "$scripts_dir/aria2-download.sh" >>"$LOG_FILE" 2>&1 || true
  fi

  echo
  info "Media / Download Power Toolkit paths:"
  echo "  Scripts        : $scripts_dir"
  echo "  JDownloader dir: $jd_dir"
  echo "  Media dir      : $media_dir"
  echo "  Temp dir       : $temp_dir"
  echo "  aria2 config   : $aria2_dir/aria2.conf"

  echo
  info "Quick examples:"
  echo "  $scripts_dir/yt-dlp-best.sh 'https://example.com/video'"
  echo "  $scripts_dir/yt-dlp-audio.sh 'https://example.com/video'"
  echo "  $scripts_dir/convert-to-mp4.sh input.mkv output.mp4"
  echo "  $scripts_dir/flaresolverr-test.sh 'https://example.com'"

  section_result_summary "Section 29 - Media / Download Power Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"

  if ((${#failed_required[@]} > 0)); then
    warn "Media toolkit completed with required package failures: ${failed_required[*]}"
    return 1
  fi

  if ((${#failed_optional[@]} > 0)); then
    warn "Optional media packages failed or were unavailable: ${failed_optional[*]}"
  fi

  success "Media / Download Power Toolkit section completed."
}
