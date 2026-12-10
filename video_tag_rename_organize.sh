#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# video_tag_rename_organize.sh
#
# Video Tag, Rename and Organize Script
# ==============================================================================
#
# WHAT THIS SCRIPT DOES
# ---------------------
# Takes a folder full of video files and gives every video a consistent,
# self-describing file name that includes its resolution (and optionally its
# length and a sequence number). It can also sort the renamed videos into
# folders by resolution (4K, 1080p, 720p, etc.).
#
# The script is interactive: it asks you a short series of questions, then
# does the work. Nothing is changed until all questions are answered, and you
# can preview everything first with a dry run (see "DRY RUN" below).
#
# QUICK START
# -----------
#   chmod +x video_tag_rename_organize.sh
#   DRY_RUN=1 ./video_tag_rename_organize.sh /path/to/videos    # preview only
#   ./video_tag_rename_organize.sh /path/to/videos              # do it for real
#
# If no folder is given, the current folder (.) is used.
#
# REQUIREMENTS
# ------------
#   - bash
#   - ffprobe (part of ffmpeg). The script reads each video's duration and
#     resolution with it and will exit with an error if it is not installed.
#
# SUPPORTED VIDEO TYPES (case-insensitive)
# ----------------------------------------
#   mp4, mkv, mov, avi, wmv, flv, m4v, mpg, mpeg, webm, ts, mts, m2ts
#   Files that ffprobe cannot read (corrupt or not really video) are skipped
#   and reported; they are never renamed or moved.
#
# THE QUESTIONS YOU WILL BE ASKED (in this order)
# -----------------------------------------------
#
# 1) SUBFOLDER HANDLING  (only asked if the main folder contains subfolders)
#      flatten    Move all videos found directly inside each first-level
#                 subfolder up into the main folder, then delete any
#                 subfolders that are left empty. Then process the main
#                 folder as one big set. If a file with the same name already
#                 exists in the main folder, the moved file gets
#                 "_from_subfolder_1" (then _2, _3, ...) added to its name.
#      subfolder  Leave the files where they are and process each
#                 first-level subfolder separately, as its own set.
#                 (You get an extra naming question for this, see 5 below.)
#      skip       Ignore subfolders completely and only process videos that
#                 are directly inside the main folder.
#    Only first-level subfolders are looked at, not subfolders of subfolders.
#
# 2) BASE NAME MODE  (what goes at the "name" part of the new file name)
#      manual     You type one name (e.g. "summer_2025") and every video
#                 uses it. Spaces and special characters are converted to
#                 underscores.
#      folder     Each video uses the name of the folder it is in
#                 (cleaned up the same way). A video in a folder called
#                 "Beach Trip" gets "Beach_Trip" as its base name.
#      original   Keep each file's current name (without the extension) as
#                 the base name. Nothing is cleaned up or changed in it.
#
# 3) ACTION
#      rename     Rename the files in place only.
#      both       Rename the files, then move each one into a subfolder named
#                 for its resolution. The resolution folders are created
#                 inside the folder being processed. The folder is chosen by
#                 the video's largest dimension (width or height), so
#                 portrait videos are grouped correctly too:
#                   7680 or more -> 8K      3840 or more -> 4K
#                   2560 or more -> 1440p   1920 or more -> 1080p
#                   1280 or more -> 720p     854 or more -> 480p
#                   anything smaller -> other
#
# 4) VIDEO LENGTH IN THE NAME
#      none       Do not add the length.
#      prepend    Put the length at the very start of the name.
#      append     Put the length at the very end of the name (before the
#                 file extension).
#    The length is written as hhmmss (hours, minutes, seconds, each two
#    digits, rounded to the nearest second). Example: 1 hour, 2 minutes,
#    5 seconds becomes 010205.
#
# 5) SEQUENCE NUMBER
#      yes        Add a 3-digit counter (001, 002, 003, ...). Videos are
#                 counted from LONGEST to SHORTEST, so 001 is the longest.
#      no         Leave the counter out. (If two videos would end up with the
#                 exact same name, "_1", "_2", ... is added so nothing is
#                 overwritten.)
#
#    In "subfolder" mode you are asked the base name question (manual /
#    folder / original) a second time, specifically for the subfolders. This
#    lets the main folder choice and the subfolder choice differ if needed.
#
# HOW THE NEW FILE NAME IS BUILT
# ------------------------------
#   [length_]  name  [_number]  _[WIDTHxHEIGHT]  [_length]  .extension
#
#   The resolution in square brackets is always included. The parts in
#   brackets above are optional, depending on your answers.
#
#   Examples (base name "red", 1h 2m 5s video, 1920x1080, mp4):
#     length none,    number yes :  red_001_[1920x1080].mp4
#     length prepend, number yes :  010205_red_001_[1920x1080].mp4
#     length append,  number yes :  red_001_[1920x1080]_010205.mp4
#     length prepend, number no  :  010205_red_[1920x1080].mp4
#     length append,  number no  :  red_[1920x1080]_010205.mp4
#
#   Example of keeping the original name versus using the folder name
#   (folder is "blue", file is "red.mp4", number no, length append):
#     original mode :  red_[1920x1080]_010205.mp4
#     folder mode   :  blue_[1920x1080]_010205.mp4
#
# WHAT HAPPENS, STEP BY STEP
# --------------------------
#   1. (flatten only) Videos in subfolders are moved into the main folder and
#      empty subfolders are removed.
#   2. Every video in the folder being processed is analyzed with ffprobe.
#   3. Videos are sorted longest to shortest (this order decides the numbers).
#   4. PHASE 1: each video is renamed in place using the format above.
#   5. PHASE 2 (only if you chose "both"): each renamed video is moved into
#      its resolution folder.
#
# SAFETY NOTES
# ------------
#   - DRY RUN: put DRY_RUN=1 in front of the command to only PRINT what would
#     be renamed, moved, created or deleted. No files are touched. Do this
#     first, especially with "flatten".
#         DRY_RUN=1 ./video_tag_rename_organize.sh /path/to/videos
#   - Existing files are never overwritten. If the new name is already taken,
#     a number such as "_1" is added to the end of the name.
#   - There is NO undo. Renames and moves are permanent, so test on a copy of
#     your files or use a dry run first.
#   - Running the script again on files it already processed will add the
#     resolution (and length, if chosen) again, because it does not detect
#     that they were already tagged in "original" mode.
#   - Only videos are touched. Other files (images, subtitles, text files)
#     are left alone. "flatten" only removes subfolders that are empty
#     after the videos have been moved out.
# ==============================================================================

ROOT_DIR="${1:-.}"
DRY_RUN="${DRY_RUN:-0}"

VIDEO_EXTENSIONS=(
  "*.mp4" "*.mkv" "*.mov" "*.avi" "*.wmv" "*.flv"
  "*.m4v" "*.mpg" "*.mpeg" "*.webm" "*.ts" "*.mts" "*.m2ts"
)

if ! command -v ffprobe >/dev/null 2>&1; then
  echo "Error: ffprobe is required but not installed."
  echo "Install ffmpeg first."
  exit 1
fi

if [[ ! -d "$ROOT_DIR" ]]; then
  echo "Error: Directory does not exist: $ROOT_DIR"
  exit 1
fi

ROOT_DIR="$(cd "$ROOT_DIR" && pwd)"

cleanup_name() {
  local input="$1"
  input="${input// /_}"
  input="$(echo "$input" | sed 's/[^A-Za-z0-9._-]/_/g')"
  input="$(echo "$input" | sed 's/__*/_/g; s/^_//; s/_$//')"
  echo "$input"
}

DURATION_MODE="none"
INCLUDE_NUMBER=1

format_duration() {
  # Converts seconds (may be fractional) to hhmmss, rounded to nearest second
  local total
  total="$(awk -v d="$1" 'BEGIN { printf "%d", d + 0.5 }')"
  printf '%02d%02d%02d' $((total / 3600)) $(((total % 3600) / 60)) $((total % 60))
}

safe_mv() {
  local src="$1"
  local dst="$2"

  if [[ "$DRY_RUN" == "1" ]]; then
    echo "[DRY RUN] mv -- \"$src\" \"$dst\""
  else
    mv -- "$src" "$dst"
  fi
}

safe_mkdir() {
  local dir="$1"
  if [[ "$DRY_RUN" == "1" ]]; then
    echo "[DRY RUN] mkdir -p -- \"$dir\""
  else
    mkdir -p -- "$dir"
  fi
}

safe_rmdir() {
  local dir="$1"
  if [[ "$DRY_RUN" == "1" ]]; then
    echo "[DRY RUN] rmdir -- \"$dir\""
  else
    rmdir -- "$dir"
  fi
}

get_video_metadata() {
  local file="$1"
  local width height duration

  width="$(ffprobe -v error -select_streams v:0 \
    -show_entries stream=width \
    -of csv=p=0 "$file" 2>/dev/null | head -n1)"

  height="$(ffprobe -v error -select_streams v:0 \
    -show_entries stream=height \
    -of csv=p=0 "$file" 2>/dev/null | head -n1)"

  duration="$(ffprobe -v error \
    -show_entries format=duration \
    -of csv=p=0 "$file" 2>/dev/null | head -n1)"

  [[ -n "$width" && -n "$height" && -n "$duration" ]] || return 1
  echo "${duration}|${width}|${height}"
}

get_resolution_folder() {
  local width="$1"
  local height="$2"
  local max_dim="$width"

  if (( height > width )); then
    max_dim="$height"
  fi

  if (( max_dim >= 7680 )); then
    echo "8K"
  elif (( max_dim >= 3840 )); then
    echo "4K"
  elif (( max_dim >= 2560 )); then
    echo "1440p"
  elif (( max_dim >= 1920 )); then
    echo "1080p"
  elif (( max_dim >= 1280 )); then
    echo "720p"
  elif (( max_dim >= 854 )); then
    echo "480p"
  else
    echo "other"
  fi
}

find_video_files() {
  local search_dir="$1"
  local maxdepth_arg="${2:-}"

  if [[ -n "$maxdepth_arg" ]]; then
    find "$search_dir" -maxdepth "$maxdepth_arg" -type f \( \
      -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.mov" -o -iname "*.avi" -o \
      -iname "*.wmv" -o -iname "*.flv" -o -iname "*.m4v" -o -iname "*.mpg" -o \
      -iname "*.mpeg" -o -iname "*.webm" -o -iname "*.ts" -o -iname "*.mts" -o \
      -iname "*.m2ts" \
    \) -print0
  else
    find "$search_dir" -type f \( \
      -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.mov" -o -iname "*.avi" -o \
      -iname "*.wmv" -o -iname "*.flv" -o -iname "*.m4v" -o -iname "*.mpg" -o \
      -iname "*.mpeg" -o -iname "*.webm" -o -iname "*.ts" -o -iname "*.mts" -o \
      -iname "*.m2ts" \
    \) -print0
  fi
}

collect_videos_with_metadata() {
  local search_dir="$1"
  local output_file="$2"
  local maxdepth_arg="${3:-}"

  : > "$output_file"

  while IFS= read -r -d '' file; do
    metadata="$(get_video_metadata "$file" || true)"

    if [[ -z "$metadata" ]]; then
      echo "Skipping unreadable file: $file"
      continue
    fi

    duration="$(echo "$metadata" | cut -d'|' -f1)"
    width="$(echo "$metadata" | cut -d'|' -f2)"
    height="$(echo "$metadata" | cut -d'|' -f3)"

    if [[ -z "$duration" || -z "$width" || -z "$height" ]]; then
      echo "Skipping missing metadata: $file"
      continue
    fi

    printf '%s\t%s\t%s\t%s\n' "$duration" "$width" "$height" "$file" >> "$output_file"
  done < <(find_video_files "$search_dir" "$maxdepth_arg")
}

move_subfolder_videos_to_root() {
  echo
  echo "=============================="
  echo "SUBFOLDER FLATTENING"
  echo "=============================="

  while IFS= read -r -d '' subdir; do
    while IFS= read -r -d '' file; do
      local filename target_path extension base suffix

      filename="$(basename "$file")"
      target_path="${ROOT_DIR}/${filename}"

      if [[ -e "$target_path" ]]; then
        extension="${filename##*.}"
        base="${filename%.*}"
        suffix=1
        while [[ -e "${ROOT_DIR}/${base}_from_subfolder_${suffix}.${extension}" ]]; do
          ((suffix++))
        done
        target_path="${ROOT_DIR}/${base}_from_subfolder_${suffix}.${extension}"
      fi

      echo "Move to root:"
      echo "  Old: $file"
      echo "  New: $target_path"
      safe_mv "$file" "$target_path"
      echo
    done < <(find_video_files "$subdir" 1)
  done < <(find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d -print0)

  echo
  echo "=============================="
  echo "EMPTY FOLDER CLEANUP"
  echo "=============================="

  while IFS= read -r -d '' empty_dir; do
    echo "Delete empty folder:"
    echo "  $empty_dir"
    safe_rmdir "$empty_dir"
    echo
  done < <(find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d -empty -print0)
}

rename_and_optionally_move_in_dir() {
  local target_dir="$1"
  local effective_name_mode="$2"
  local effective_base_name="${3:-}"
  local effective_do_move="$4"

  local tmp_file sorted_file renamed_map
  tmp_file="$(mktemp)"
  sorted_file="$(mktemp)"
  renamed_map="$(mktemp)"
  trap 'rm -f "$tmp_file" "$sorted_file" "$renamed_map"' RETURN

  collect_videos_with_metadata "$target_dir" "$tmp_file" 1

  if [[ ! -s "$tmp_file" ]]; then
    echo "No video files found to process in: $target_dir"
    return 0
  fi

  sort -t $'\t' -k1,1nr "$tmp_file" > "$sorted_file"

  echo
  echo "Processing directory:"
  echo "  $target_dir"
  echo
  echo "=============================="
  echo "PHASE 1: RENAME FILES IN PLACE"
  echo "=============================="

  local counter=1

  while IFS=$'\t' read -r duration width height filepath; do
    local dirpath filename extension resolution number
    local dynamic_base_name new_filename renamed_path final_renamed_path
    local suffix

    dirpath="$(dirname "$filepath")"
    filename="$(basename "$filepath")"
    extension="${filename##*.}"
    resolution="${width}x${height}"
    number="$(printf "%03d" "$counter")"

    case "$effective_name_mode" in
      folder)
        dynamic_base_name="$(basename "$dirpath")"
        dynamic_base_name="$(cleanup_name "$dynamic_base_name")"
        if [[ -z "$dynamic_base_name" ]]; then
          dynamic_base_name="unnamed_folder"
        fi
        ;;
      original)
        dynamic_base_name="${filename%.*}"
        ;;
      *)
        dynamic_base_name="$effective_base_name"
        ;;
    esac

    local stem duration_str
    if [[ "$INCLUDE_NUMBER" -eq 1 ]]; then
      stem="${dynamic_base_name}_${number}_[${resolution}]"
    else
      stem="${dynamic_base_name}_[${resolution}]"
    fi
    duration_str="$(format_duration "$duration")"

    case "$DURATION_MODE" in
      prepend) stem="${duration_str}_${stem}" ;;
      append)  stem="${stem}_${duration_str}" ;;
    esac

    new_filename="${stem}.${extension}"
    renamed_path="${dirpath}/${new_filename}"

    if [[ "$filepath" == "$renamed_path" ]]; then
      final_renamed_path="$renamed_path"
      echo "Already named correctly: $filepath"
      echo
    else
      if [[ -e "$renamed_path" ]]; then
        suffix=1
        while [[ -e "${dirpath}/${stem}_${suffix}.${extension}" ]]; do
          ((suffix++))
        done
        renamed_path="${dirpath}/${stem}_${suffix}.${extension}"
      fi

      echo "Rename:"
      echo "  Old: $filepath"
      echo "  New: $renamed_path"
      echo "  Duration: $duration seconds"
      safe_mv "$filepath" "$renamed_path"
      echo
      final_renamed_path="$renamed_path"
    fi

    printf '%s\t%s\t%s\t%s\n' "$final_renamed_path" "$width" "$height" "$duration" >> "$renamed_map"
    ((counter++))
  done < "$sorted_file"

  if [[ "$effective_do_move" -eq 0 ]]; then
    echo "Done. Files were renamed only in: $target_dir"
    return 0
  fi

  echo
  echo "=============================="
  echo "PHASE 2: MOVE FILES TO FOLDERS"
  echo "=============================="

  while IFS=$'\t' read -r renamed_path width height duration; do
    local current_dir filename resolution_folder target_dir2 target_path
    local extension base_no_ext suffix

    current_dir="$(dirname "$renamed_path")"
    filename="$(basename "$renamed_path")"
    resolution_folder="$(get_resolution_folder "$width" "$height")"
    target_dir2="${current_dir}/${resolution_folder}"
    target_path="${target_dir2}/${filename}"

    if [[ "$current_dir" == "$target_dir2" ]]; then
      echo "Already in correct folder: $renamed_path"
      continue
    fi

    if [[ -e "$target_path" ]]; then
      extension="${filename##*.}"
      base_no_ext="${filename%.*}"
      suffix=1
      while [[ -e "${target_dir2}/${base_no_ext}_${suffix}.${extension}" ]]; do
        ((suffix++))
      done
      target_path="${target_dir2}/${base_no_ext}_${suffix}.${extension}"
    fi

    echo "Move:"
    echo "  Old: $renamed_path"
    echo "  New: $target_path"
    safe_mkdir "$target_dir2"
    safe_mv "$renamed_path" "$target_path"
    echo
  done < "$renamed_map"

  echo "Done. Files were renamed and moved in: $target_dir"
}

# ------------------------------------------------------------
# Detect subfolders
# ------------------------------------------------------------
HAS_SUBFOLDERS=0
if find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d | read -r _; then
  HAS_SUBFOLDERS=1
fi

if [[ "$HAS_SUBFOLDERS" -eq 1 ]]; then
  echo "Subfolders were found in:"
  echo "  $ROOT_DIR"
  echo
  echo "Choose how to handle subfolders:"
  echo "  1) flatten    - Move video files from subfolders into the main folder first"
  echo "                  then delete any empty subfolders"
  echo "  2) subfolder  - Run the script separately inside each subfolder"
  echo "  3) skip       - Skip subfolders and only process files already in the main folder"
  echo
  read -r -p "Enter choice [1/2/3, flatten/f, subfolder/sub, skip/s]: " SUBFOLDER_CHOICE

  SUBFOLDER_CHOICE="$(echo "$SUBFOLDER_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

  case "$SUBFOLDER_CHOICE" in
    1|flatten|f|move)
      SUBFOLDER_MODE="flatten"
      ;;
    2|subfolder|sub)
      SUBFOLDER_MODE="subfolder"
      ;;
    3|skip|s|no)
      SUBFOLDER_MODE="skip"
      ;;
    *)
      echo "Error: Invalid choice."
      echo "Valid options: 1, 2, 3, flatten, f, subfolder, sub, skip, s"
      exit 1
      ;;
  esac
else
  SUBFOLDER_MODE="none"
fi

# ------------------------------------------------------------
# Base name mode prompt for normal processing
# ------------------------------------------------------------
echo
echo "Choose base name mode:"
echo "  1) manual  - Enter one base name"
echo "  2) folder  - Use the folder name"
echo "  3) original - Keep each file's current name"
echo
read -r -p "Enter choice [1/2/3, manual/man, folder/f, original/orig/o]: " NAME_MODE_CHOICE

NAME_MODE_CHOICE="$(echo "$NAME_MODE_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

case "$NAME_MODE_CHOICE" in
  1|manual|man)
    NAME_MODE="manual"
    read -r -p "Enter the base name (example: summer_2025): " BASE_NAME
    BASE_NAME="$(cleanup_name "$BASE_NAME")"
    if [[ -z "$BASE_NAME" ]]; then
      echo "Error: Base name cannot be empty."
      exit 1
    fi
    ;;
  2|folder|f)
    NAME_MODE="folder"
    BASE_NAME=""
    echo "Using folder names as base names."
    ;;
  3|original|orig|o)
    NAME_MODE="original"
    BASE_NAME=""
    echo "Keeping each file's original name as the base name."
    ;;
  *)
    echo "Error: Invalid choice."
    echo "Valid options: 1, 2, 3, manual, man, folder, f, original, orig, o"
    exit 1
    ;;
esac

# ------------------------------------------------------------
# Action prompt
# ------------------------------------------------------------
echo
echo "Choose an action:"
echo "  1) rename       - Rename files only"
echo "  2) both         - Rename files and move them into resolution folders"
echo
read -r -p "Enter choice [1/2, rename/r, both/move/m]: " ACTION_CHOICE

ACTION_CHOICE="$(echo "$ACTION_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

case "$ACTION_CHOICE" in
  1|rename|r)
    DO_MOVE=0
    ;;
  2|both|move|m|rename+move)
    DO_MOVE=1
    ;;
  *)
    echo "Error: Invalid choice."
    echo "Valid options: 1, 2, rename, r, both, move, m, rename+move"
    exit 1
    ;;
esac

# ------------------------------------------------------------
# Duration prompt
# ------------------------------------------------------------
echo
echo "Add video length (hhmmss) to the file name?"
echo "  1) none     - Do not add the length"
echo "  2) prepend  - hhmmss_name_001_[1920x1080].ext"
echo "  3) append   - name_001_[1920x1080]_hhmmss.ext"
echo
read -r -p "Enter choice [1/2/3, none/n, prepend/pre/p, append/app/a]: " DURATION_CHOICE

DURATION_CHOICE="$(echo "$DURATION_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

case "$DURATION_CHOICE" in
  1|none|n|no)
    DURATION_MODE="none"
    ;;
  2|prepend|pre|p)
    DURATION_MODE="prepend"
    ;;
  3|append|app|a)
    DURATION_MODE="append"
    ;;
  *)
    echo "Error: Invalid choice."
    echo "Valid options: 1, 2, 3, none, n, prepend, pre, p, append, app, a"
    exit 1
    ;;
esac

echo
echo "Include the sequence number (001, 002, ...) in the file name?"
echo "  1) yes"
echo "  2) no"
echo
read -r -p "Enter choice [1/2, yes/y, no/n]: " NUMBER_CHOICE

NUMBER_CHOICE="$(echo "$NUMBER_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

case "$NUMBER_CHOICE" in
  1|yes|y)
    INCLUDE_NUMBER=1
    ;;
  2|no|n)
    INCLUDE_NUMBER=0
    ;;
  *)
    echo "Error: Invalid choice."
    echo "Valid options: 1, 2, yes, y, no, n"
    exit 1
    ;;
esac

# ------------------------------------------------------------
# Extra prompt only for subfolder mode
# ------------------------------------------------------------
SUBFOLDER_RUN_NAME_MODE="$NAME_MODE"
SUBFOLDER_RUN_BASE_NAME="$BASE_NAME"

if [[ "$SUBFOLDER_MODE" == "subfolder" ]]; then
  echo
  echo "For subfolder processing, choose naming mode:"
  echo "  1) manual  - Enter a base name to use inside each subfolder"
  echo "  2) folder  - Use each subfolder's name"
  echo "  3) original - Keep each file's current name"
  echo
  read -r -p "Enter choice [1/2/3, manual/man, folder/f, original/orig/o]: " SUB_NAME_MODE_CHOICE

  SUB_NAME_MODE_CHOICE="$(echo "$SUB_NAME_MODE_CHOICE" | tr '[:upper:]' '[:lower:]' | xargs)"

  case "$SUB_NAME_MODE_CHOICE" in
    1|manual|man)
      SUBFOLDER_RUN_NAME_MODE="manual"
      read -r -p "Enter the base name for subfolder processing: " SUBFOLDER_RUN_BASE_NAME
      SUBFOLDER_RUN_BASE_NAME="$(cleanup_name "$SUBFOLDER_RUN_BASE_NAME")"
      if [[ -z "$SUBFOLDER_RUN_BASE_NAME" ]]; then
        echo "Error: Base name cannot be empty."
        exit 1
      fi
      ;;
    2|folder|f)
      SUBFOLDER_RUN_NAME_MODE="folder"
      SUBFOLDER_RUN_BASE_NAME=""
      echo "Using each subfolder name as the base name."
      ;;
    3|original|orig|o)
      SUBFOLDER_RUN_NAME_MODE="original"
      SUBFOLDER_RUN_BASE_NAME=""
      echo "Keeping each file's original name as the base name."
      ;;
    *)
      echo "Error: Invalid choice."
      echo "Valid options: 1, 2, 3, manual, man, folder, f, original, orig, o"
      exit 1
      ;;
  esac
fi

# ------------------------------------------------------------
# Execute selected workflow
# ------------------------------------------------------------
case "$SUBFOLDER_MODE" in
  flatten)
    move_subfolder_videos_to_root
    rename_and_optionally_move_in_dir "$ROOT_DIR" "$NAME_MODE" "$BASE_NAME" "$DO_MOVE"
    ;;
  subfolder)
    while IFS= read -r -d '' subdir; do
      rename_and_optionally_move_in_dir \
        "$subdir" \
        "$SUBFOLDER_RUN_NAME_MODE" \
        "$SUBFOLDER_RUN_BASE_NAME" \
        "$DO_MOVE"
    done < <(find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d -print0)
    ;;
  skip)
    rename_and_optionally_move_in_dir "$ROOT_DIR" "$NAME_MODE" "$BASE_NAME" "$DO_MOVE"
    ;;
  none)
    rename_and_optionally_move_in_dir "$ROOT_DIR" "$NAME_MODE" "$BASE_NAME" "$DO_MOVE"
    ;;
esac

if [[ "$DRY_RUN" == "1" ]]; then
  echo
  echo "Dry run only. No files were changed."
fi
