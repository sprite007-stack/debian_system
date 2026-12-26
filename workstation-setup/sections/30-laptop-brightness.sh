# shellcheck shell=bash
# ============================================================================
# sections/30-laptop-brightness.sh - Section 30 - Laptop Brightness / Backlight Toolkit
# ============================================================================
#
# Menu category : GUI Enhancements (gui)
# Menu number   : 13   (legacy section ID 30)
# Entry point   : section_30_laptop_brightness_backlight_toolkit()   registered in SECTION_FUNCS[30]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : power, full
#
# WHAT IT DOES
#
# Laptop backlight support: detects /sys/class/backlight devices, installs
# brightnessctl, tests 80% brightness, optionally adds the user to the video
# group, and optionally adds or replaces a GRUB acpi_backlight parameter
# (needs a reboot and can make things worse on some hardware, hence the
# pre-change backup prompt).
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
# ============================================================================
# ---- end of module header: code below is the original script (comments added only) ----



# ---------- Section 30 ----------
section_30_laptop_brightness_backlight_toolkit() {
  show_section_header "Section 30 - Laptop Brightness / Backlight Toolkit"

  local required_pkgs=(brightnessctl x11-xserver-utils)
  local optional_pkgs=()
  local installed_now=()
  local skipped=()
  local failed_required=()
  local failed_optional=()
  local display_root="${STARTING_HOME}/Projects/display-brightness"
  local scripts_dir="${display_root}/scripts"
  local backlight_dirs=()
  local bl="" name="" current="" max="" actual="" answer=""

  install_package_group "Laptop Brightness / Backlight Toolkit" required_pkgs optional_pkgs installed_now skipped failed_required failed_optional
  ensure_user_dirs "$display_root" "$scripts_dir"

  echo
  info "Detecting kernel backlight interfaces under /sys/class/backlight..."
  if compgen -G "/sys/class/backlight/*" >/dev/null; then
    for bl in /sys/class/backlight/*; do
      [[ -d "$bl" ]] || continue
      backlight_dirs+=("$bl")
      name="$(basename "$bl")"
      current="$(cat "$bl/brightness" 2>/dev/null || echo "n/a")"
      max="$(cat "$bl/max_brightness" 2>/dev/null || echo "n/a")"
      actual="$(cat "$bl/actual_brightness" 2>/dev/null || echo "n/a")"
      echo "  - ${name}: brightness=${current}, actual=${actual}, max=${max}"
    done
  else
    warn "No /sys/class/backlight interfaces were found. This can happen on some GPU/driver combinations."
    record_optional_failure "backlight-interface-not-found"
  fi

  echo
  info "brightnessctl device information:"
  if command_exists brightnessctl; then
    brightnessctl info 2>&1 | tee -a "$LOG_FILE" || warn "brightnessctl could not read a backlight device."
  fi

  echo
  if confirm "Test setting brightness to 80% with brightnessctl now?" "N"; then
    if sudo brightnessctl set 80% 2>&1 | tee -a "$LOG_FILE"; then
      success "brightnessctl set 80% completed."
    else
      warn "brightnessctl set 80% failed. This is often permissions or driver/backlight mapping."
      record_failure "brightnessctl-set-test"
    fi
  fi

  echo
  if ! id -nG "$STARTING_USER" 2>/dev/null | tr ' ' '\n' | grep -Fxq video; then
    warn "User ${STARTING_USER} is not currently in the video group."
    if confirm "Add ${STARTING_USER} to the video group for brightness/backlight access?" "Y"; then
      if sudo usermod -aG video "$STARTING_USER" >>"$LOG_FILE" 2>&1; then
        success "Added ${STARTING_USER} to the video group. Log out/in or reboot for this to fully apply."
      else
        warn "Could not add ${STARTING_USER} to the video group."
        record_failure "video-group-add"
      fi
    fi
  else
    success "User ${STARTING_USER} is already in the video group."
  fi

  write_user_template "$scripts_dir/brightness-info.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail

echo "Backlight interfaces:"
if compgen -G "/sys/class/backlight/*" >/dev/null; then
  for bl in /sys/class/backlight/*; do
    [[ -d "$bl" ]] || continue
    echo "--- $(basename "$bl") ---"
    printf 'brightness: '; cat "$bl/brightness" 2>/dev/null || true
    printf 'actual    : '; cat "$bl/actual_brightness" 2>/dev/null || true
    printf 'max       : '; cat "$bl/max_brightness" 2>/dev/null || true
  done
else
  echo "No /sys/class/backlight entries found."
fi

echo
echo "brightnessctl:"
brightnessctl info 2>/dev/null || true

echo
echo "Current displays:"
xrandr --verbose 2>/dev/null | awk '/ connected/{print $1}' || true
EOT
  run_as_user chmod +x "$scripts_dir/brightness-info.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$scripts_dir/set-brightness.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
level="${1:-80%}"
if command -v brightnessctl >/dev/null 2>&1; then
  brightnessctl set "$level"
else
  echo "brightnessctl is not installed." >&2
  exit 1
fi
EOT
  run_as_user chmod +x "$scripts_dir/set-brightness.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$scripts_dir/xrandr-brightness.sh" <<'EOT'
#!/usr/bin/env bash
set -euo pipefail
level="${1:-0.85}"
out="${2:-}"
if [[ -z "$out" ]]; then
  out="$(xrandr --verbose | awk '/ connected/{print $1; exit}')"
fi
if [[ -z "$out" ]]; then
  echo "Could not detect a connected xrandr output." >&2
  exit 1
fi
xrandr --output "$out" --brightness "$level"
echo "Set software brightness for $out to $level"
EOT
  run_as_user chmod +x "$scripts_dir/xrandr-brightness.sh" >>"$LOG_FILE" 2>&1 || true

  write_user_template "$display_root/backlight_troubleshooting_guide.txt" <<'EOT'
Laptop Brightness / Backlight Troubleshooting Guide
===================================================

Recommended order:
1. Inspect interfaces:
   ~/Projects/display-brightness/scripts/brightness-info.sh

2. Try hardware backlight control:
   brightnessctl info
   brightnessctl set 80%
   brightnessctl set +10%
   brightnessctl set 10%-

3. If permission is denied, add your user to the video group and reboot/log out-in:
   sudo usermod -aG video "$USER"

4. If brightness keys move the slider but the panel brightness does not change, test one GRUB backlight parameter at a time:
   acpi_backlight=native
   acpi_backlight=vendor
   acpi_backlight=video
   acpi_backlight=none

5. After changing GRUB:
   sudo update-grub
   sudo reboot

6. Software fallback only darkens the image and does not change real panel backlight power:
   ~/Projects/display-brightness/scripts/xrandr-brightness.sh 0.85

Rollback GRUB change:
- Edit /etc/default/grub and remove the acpi_backlight=... parameter.
- Run sudo update-grub and reboot.
- A timestamped backup is created before this script changes /etc/default/grub.
EOT

  echo
  warn "GRUB acpi_backlight changes require a reboot and can improve or worsen brightness behavior depending on laptop/GPU firmware."
  warn "Try only one parameter at a time. The safest first test is usually acpi_backlight=native; vendor/video/none are fallback tests."
  if confirm "Add or replace a GRUB acpi_backlight parameter now?" "N"; then
    echo "Choose one parameter to apply:"
    echo "  1) acpi_backlight=native  - often best first test on modern laptops"
    echo "  2) acpi_backlight=vendor  - prefer vendor driver such as thinkpad_acpi/asus/wmi"
    echo "  3) acpi_backlight=video   - force ACPI video backlight interface"
    echo "  4) acpi_backlight=none    - disable ACPI backlight interface"
    echo "  5) remove existing acpi_backlight parameter"
    ask "Selection [1-5]: " ""
    answer="$ASK_REPLY"
    local param=""
    case "$answer" in
      1) param="acpi_backlight=native" ;;
      2) param="acpi_backlight=vendor" ;;
      3) param="acpi_backlight=video" ;;
      4) param="acpi_backlight=none" ;;
      5) param="" ;;
      *) warn "Invalid selection. Skipping GRUB change."; param="__skip__" ;;
    esac

    if [[ "$param" != "__skip__" ]]; then
      local grub_file="/etc/default/grub"
      if [[ ! -f "$grub_file" ]]; then
        warn "$grub_file not found; cannot apply GRUB parameter."
        record_failure "grub-file-missing-brightness"
      else
        backup_file "$grub_file" || true
        if $DRY_RUN; then
          info "[DRY-RUN] Would update GRUB_CMDLINE_LINUX_DEFAULT with ${param:-no acpi_backlight parameter}"
        else
          sudo python3 - "$grub_file" "$param" <<'PYGRUB'
import re, sys
path, param = sys.argv[1], sys.argv[2]
text = open(path, encoding='utf-8').read()
pattern = re.compile(r'^(GRUB_CMDLINE_LINUX_DEFAULT=)(["\'])(.*?)(\2)', re.M)
match = pattern.search(text)
if not match:
    text += '\nGRUB_CMDLINE_LINUX_DEFAULT="{}"\n'.format(param)
else:
    prefix, quote, value, suffix = match.groups()
    parts = [part for part in value.split() if not part.startswith('acpi_backlight=')]
    if param:
        parts.append(param)
    new = prefix + quote + ' '.join(parts) + quote
    text = pattern.sub(new, text, count=1)
open(path, 'w', encoding='utf-8').write(text)
PYGRUB
          if sudo update-grub 2>&1 | tee -a "$LOG_FILE"; then
            success "Updated GRUB. Reboot is required to test the brightness behavior."
          else
            warn "update-grub failed. Review $LOG_FILE."
            record_failure "update-grub-brightness"
          fi
        fi
      fi
    fi
  fi

  echo
  info "Useful commands:"
  echo "  brightnessctl info"
  echo "  brightnessctl set 80%"
  echo "  ${scripts_dir}/brightness-info.sh"
  echo "  ${scripts_dir}/xrandr-brightness.sh 0.85"
  echo
  section_result_summary "Section 30 - Laptop Brightness / Backlight Toolkit" "${#failed_required[@]}" "${#failed_optional[@]}" "${#skipped[@]}"
  success "Laptop Brightness / Backlight Toolkit section completed."
}
