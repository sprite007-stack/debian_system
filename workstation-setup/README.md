# Workstation Setup Script (modular layout)

Interactive setup script for **LMDE 6/7, Ubuntu and Zorin OS 18+**. It used to be one
7,700-line file (`debian_system_desktop_setup_updated_v61.sh`); it is now split into
small, documented modules. **Behavior is unchanged** - this was a pure re-organisation
(see "How the split was verified").

## Quick start

```bash
./setup.sh                    # interactive menu
./setup.sh --dry-run          # preview config-changing steps
./setup.sh --non-interactive  # defaults for every prompt (alias --yes)
./setup.sh --allow-unverified-downloads   # accept downloads that have no pin and were never approved (see "Download security")
./build.sh                    # builds dist/workstation-setup.sh (one file, for copying to a new machine)
./tools/check.sh              # syntax + registry + download ids + download/prompt tests + shellcheck summary - run after every edit
./tools/update-pins.sh        # show what the download servers serve now (run on YOUR machine); --write proposes new pins
```

Start it as your normal user (it calls `sudo` itself).

## Layout

```
setup.sh          entry point: shell options, loads modules in order, calls main
modules.list      load order (single source of truth for setup.sh and build.sh)
lib/              the framework (config, registry, logging, state, runner, prompts, detection, apt...)
assets/           files installed as-is (e.g. the Ageless helper); embedded by build.sh
sections/         one file per menu section; the number is the legacy section ID (0-37)
ui/               menus, search, favorites, profiles, first-run wizard, main()
downloads.conf    registry of every download: id, kind (key|file), https URL, pin - see "Download security"
build.sh          concatenates everything into dist/workstation-setup.sh (embeds downloads.conf)
tools/check.sh    self-check
tools/test-downloads.sh   offline tests of lib/87 (stub curl/sudo, throw-away PGP keys)
tools/test-apps.sh        tests of fastfetch / tmux config / dialout helpers (lib/92)
tools/test-assets.sh      tests of bundled-file installs (modular + single file)
tools/test-prompts.sh     tests of the prompt helpers + "no direct read" guard
tools/update-pins.sh      compare/propose pins for downloads.conf
dist/             generated single-file build (do not edit)
```

Every module starts with a header that says what it does, which functions it defines (one
line each), who uses it, and - for sections - its menu category, menu number, whether it
triggers the pre-change backup prompt, and which build profiles include it.

### Where do I look for...?

| I want to change... | Go to |
|---|---|
| a log/report/backup path, a global flag, colors | `lib/00-config.sh` |
| which sections exist, their names/categories/order, profiles | `lib/10-section-registry.sh` |
| how every command is run (dry-run, sudo, live output) | `lib/70-command-runner.sh` |
| a Y/n prompt behaviour, `--non-interactive` | `lib/75-prompts-and-display.sh` |
| apt installs / apt locks | `lib/85-apt-packages.sh` |
| how anything is downloaded and verified; the approve-once gate | `lib/87-secure-downloads.sh` |
| a download URL, signing-key fingerprint or checksum | `downloads.conf` |
| which sections get a "backup first?" question | `lib/50-prechange-backup.sh` |
| the list of packages / Flatpaks a section installs | that section's file in `sections/` |
| the main menu text | `ui/00-menus.sh` |

## Execution flow

1. `setup.sh` sets `set -u -o pipefail -E`, then sources every module from `modules.list`.
2. `main()` (`ui/90-main.sh`): `parse_args` -> traps -> `require_sudo` -> `detect_os` ->
   load saved section status -> `state_init` -> build navigation registry -> menu loop.
3. Picking a section calls `run_registered_section` -> `run_section`, which: offers the
   pre-change backup (risky sections only), marks the section *running*, records history
   events, calls the section function, then records *complete* or *failed* + duration.
4. Inside sections, commands go through `run_step`/`sudo_run*` (dry-run aware), packages
   through `pkg_install`/`install_package_group`, settings through `set_gsetting_if_supported`.

State files: `~/.workstation_setup/state.json`, `history.jsonl`, `~/.workstation_setup_status`,
`~/.workstation_setup_favorites`; logs and failure lists in `~/workstation_setup*.{log,txt}`;
pre-change backups in `~/workstation_backups/prechange/`.

## Adding a new section

1. Pick the next free legacy ID (currently 0-37, so 38) and create
   `sections/38-my-thing.sh` containing `section_38_my_thing() { show_section_header "Section 38 - My Thing"; ... }`.
   Copy the header comment style from any existing section file.
2. Register it in `lib/10-section-registry.sh`: add the ID to `SECTION_IDS`, and entries to
   `SECTION_LABELS`, `SECTION_FUNCS`, `SECTION_GROUPS`; add the ID to `NAV_SECTION_IDS`
   at the position where it should appear in menus; add it to any `PROFILE_SECTIONS`.
3. Add the path to `modules.list` (before `ui/00-menus.sh`).
4. If it makes major system changes, add its ID to `section_requires_prechange_backup` and a
   reason to `prechange_reason_for_section` in `lib/50-prechange-backup.sh`.
5. Run `./tools/check.sh` - it fails if the registry and the code disagree.

## Rules to keep it working

* **Never `source` a module from inside a function** - `declare -A` would become function-local.
  `setup.sh` sources at the top level on purpose.
* Only `lib/00-config.sh`, `lib/10-section-registry.sh` and `lib/20-logging.sh` run statements at
  load time; everything else only defines functions.
* Use `run_step`/`sudo_run*`/`pkg_install` instead of calling `apt`/`sudo` directly so dry-run
  and logging keep working.
* Ask the user only through `lib/75-prompts-and-display.sh`: `confirm` (Y/n), `ask` (typed value, result
  in `ASK_REPLY`), `ask_secret` (password), `ask_menu` (menu choice; `|| return 0`). Never call
  `read -p` elsewhere - `tools/check.sh` fails if you do.
* **Never download with bare `curl`/`wget`, and never pipe anything into a shell.** Add the URL to
  `downloads.conf` and use `ws_install_apt_key` (signing keys) or `ws_fetch_verified` /
  `ws_fetch_github_release` (files) from `lib/87-secure-downloads.sh`. `tools/check.sh` fails if a
  module uses an id that is not in `downloads.conf`.
* Call the `ws_*` functions directly, not inside `$(...)` - they return results in global variables.
* Always `record_failure` / `record_optional_failure` when something does not install.

## How the split was verified

(This describes the pure refactor, before the download hardening below changed the download code
in `lib/92` and sections 4, 5, 8, 12, 13, 14, 15 and 23. Those functions are now intentionally
different from v61; everything else still compares identical.)

Done against the original v61 file, in a sandbox:

* All **174 functions** compile to byte-identical bodies (`declare -f` comparison).
* All global variables and arrays are identical after loading.
* **0 original lines missing**; the only added lines are comments (module headers and one-line
  function descriptions) - 0 added lines of code.
* Original, modular and single-file builds produce identical output for `--help`, the main menu,
  "show all sections", and a section run through the real runner in `--dry-run` mode.
* ShellCheck on the built file reports the same 86 warnings / 30 notes as the original.

## Prompts and `--non-interactive`

Every prompt goes through `lib/75`. With `--non-interactive`: `confirm` and `ask` use their defaults
(and log them), `ask_secret` returns empty (passwords are never guessed - the SMB mount section then
stops with its normal "requires share, mount point and username" error), and menus refuse to run on a
terminal but still accept piped choices (`printf '12\n13\n' | ./setup.sh --yes`). End-of-input
(closed stdin) now ends a menu instead of looping forever. The GRUB brightness menu (section 30)
defaults to "skip" when unattended.

Also fixed on the way: the VS Code and JDownloader install-method menus were captured by `$(...)`, so the
menu text never reached the screen and JDownloader's choice never matched; menus now print to stderr.

## Extra apps (Section 2)

Section 2's optional list also installs: fzf, zoxide, eza, git-delta, bash-completion, pv, duf;
picocom, minicom, putty, putty-tools, ipcalc, sipcalc, fping, ngrep; ipmitool, virt-viewer, smbclient, sshfs, rclone,
nvme-cli, inxi, iotop, nethogs; and GParted, Meld, Flameshot (apt rather than Flatpak, because GParted
needs real root access). Packages an older distro lacks are listed as optional failures at the end.
`install_fastfetch` uses apt when the distro has it, otherwise the project's GitHub `.deb` verified
against GitHub's published SHA-256. A small `~/.tmux.conf` is written only if you have none, and with
picocom/minicom installed your user is added to `dialout` (log out and in once).

Shell history: `configure_shell_history` appends one marked block to `~/.bashrc` (and `~/.zshrc` once it
exists; Section 8 calls it too): 100000/200000 lines in bash, 1000000 in zsh, every command saved
immediately and shared between terminals, timestamps in `history`, and plain zsh's `history` lists
everything instead of 16 lines. It is added once and then yours to edit; delete the block to remove it.

## Bundled files (`assets/`)

Files that are installed as-is (currently the root-run Ageless helper, `assets/ageless-linux-tool.sh`)
live in `assets/` and are installed with `install_asset` (lib/88). `build.sh` embeds them in the
single-file build, so both layouts install the same bytes. Test: `tools/test-assets.sh`.

## Download security

Everything the script downloads goes through `lib/87-secure-downloads.sh`, driven by the registry
`downloads.conf` (one line per download: `id kind url pin [floating]`; the comments in that file say
where each vendor publishes its fingerprint).

What every download gets: HTTPS only (redirects too, TLS 1.2+), size and time limits, a private
`0700` temp directory that is removed on exit, and - for anything root installs - a copy in a
root-only directory that is re-hashed before use, so the file cannot be swapped after it was checked.

How a download is judged:

| Tier | Which entries | What happens |
|---|---|---|
| **Pinned** | Docker, Microsoft, HashiCorp and 1Password signing keys | The key's fingerprint(s) must be on the allow-list in `downloads.conf`; a second key hidden in the file, or a revoked/expired key, is rejected. Mismatch = hard failure, nothing installed. |
| **GitHub digest** | WinBoat `.deb` | Must match the SHA-256 GitHub publishes for that release asset. Mismatch = hard failure. (Integrity only: it proves the file is what the release holds, not that the project is safe.) |
| **Review and approve** | pin is `-`: Brave key, Meslo font zip, nemo-mediainfo-tab, Oh-My-Zsh installer, JDownloader installer and `.flatpakref` | The script shows the SHA-256 / fingerprints (and the full text of small files), you approve once, the answer is stored in `~/.workstation_setup/approved-downloads.tsv`. If the content later differs from what you approved, it says so and asks again. |

`--non-interactive` **refuses** a review-tier download that was never approved. Approve it once
interactively, pin it (`tools/update-pins.sh`), or pass `--allow-unverified-downloads` if you accept
the risk for that run. Under `--dry-run` nothing is downloaded.

Changes compared with v61 you may notice:
* Brave is installed from Brave's apt repository (a `.sources` file this script writes) instead of
  `curl ... | sudo bash`.
* Downloaded files no longer sit in `/tmp` or `~/Downloads` (the WinBoat `.deb` is still copied to your
  Downloads folder after it was verified).
* Downloads and key installs are now properly dry-run aware.

Updating pins: when a vendor rotates a key or a pinned release changes you get a mismatch error that
shows both values. Compare the new value with the vendor's own page, then run `tools/update-pins.sh`
(on your own machine) and copy the accepted values into `downloads.conf`.

Git repositories (Powerlevel10k and the zsh plugins) are kind `git` in `downloads.conf`, pinned to a
release tag, or `TAG@COMMIT` for exact content; a fresh clone is verified before it is moved into place,
and an older clone that followed the default branch is moved onto the pinned tag.

Limits you should know about: a pin proves "this is the file I reviewed", not that it is safe;
approving is only as good as your judgment; a tag alone can be moved by its owner (pin the commit);
the Oh-My-Zsh installer itself still `git clone`s Oh-My-Zsh from GitHub when it runs.

## Known items

* Sections 22 and 24-32, 36 and 37 still write small template/helper files from heredocs
  (`write_user_template`). They are content for files you will edit, so they stay readable in place;
  only the root-run helper of section 33 became a real file (`assets/`).
* The zsh plugin pins are tags until you run `tools/update-pins.sh --write` once and accept the
  `TAG@COMMIT` values (the sandbox this was written in could not reach GitHub to read commit hashes).
* Dry-run now covers `pkg_*`, but post-install checks in a few sections (for example "command not
  found after installation") report failures in a dry run because nothing was installed.

## Module map

### lib/ - framework
| File | What it is |
|---|---|
| `lib/00-config.sh` | Global configuration, paths and variables |
| `lib/10-section-registry.sh` | Section registry, menu categories and build profiles |
| `lib/20-logging.sh` | Logging and failure bookkeeping |
| `lib/30-state-tracking.sh` | State tracking and install history |
| `lib/40-section-status.sh` | Per-section status persistence and menu coloring |
| `lib/50-prechange-backup.sh` | Backup before major changes |
| `lib/60-section-runner.sh` | Running sections |
| `lib/65-cli-and-traps.sh` | Command-line arguments, error traps and sudo check |
| `lib/70-command-runner.sh` | Command execution helpers (dry-run aware) |
| `lib/75-prompts-and-display.sh` | All prompts (confirm, ask, ask_secret, ask_menu) and section banners |
| `lib/80-environment-detection.sh` | OS, desktop and capability detection |
| `lib/85-apt-packages.sh` | APT / package management helpers |
| `lib/86-grub-recovery.sh` | GRUB (grub-pc) preseed and recovery |
| `lib/87-secure-downloads.sh` | Verified downloads: HTTPS, private temp dir, key fingerprints, checksums, approve-once |
| `lib/88-file-helpers.sh` | File, config and template helpers |
| `lib/90-gsettings.sh` | Desktop settings (gsettings) helpers |
| `lib/92-app-installers.sh` | Snap, Flatpak and vendor application installers |
| `lib/94-docker-helpers.sh` | Docker helper functions |

### sections/ - one per menu section
| File | What it is |
|---|---|
| `sections/00-preflight.sh` | Section 0 - Pre-Flight Checks |
| `sections/01-system-update.sh` | Section 1 - System Update & Upgrade |
| `sections/02-core-and-vendor-apps.sh` | Section 2 - Core Packages and Vendor Apps |
| `sections/03-flatpak-apps.sh` | Section 3 - Flatpak Applications |
| `sections/04-docker-repo.sh` | Section 4 - Docker Repo Setup / Validation |
| `sections/05-fonts.sh` | Section 5 - Fonts Installation |
| `sections/06-monospace-font.sh` | Section 6 - Set Monospace Font |
| `sections/07-zsh-default-shell.sh` | Section 7 - ZSH Default Shell Setup |
| `sections/08-oh-my-zsh-p10k.sh` | Section 8 - Oh-My-Zsh + Powerlevel10k + Plugins |
| `sections/09-date-time-privacy.sh` | Section 9 - Date/Time and Privacy Preferences |
| `sections/10-firewall-ufw.sh` | Section 10 - Firewall (UFW) |
| `sections/11-nemo-preferences.sh` | Section 11 - Nemo File Manager Preferences |
| `sections/12-nemo-enhancements.sh` | Section 12 - Nemo Enhancements |
| `sections/13-winboat.sh` | Section 13 - WinBoat |
| `sections/14-jdownloader.sh` | Section 14 - JDownloader |
| `sections/15-vscode-github.sh` | Section 15 - VS Code + GitHub Setup |
| `sections/16-openssh-server.sh` | Section 16 - OpenSSH Server |
| `sections/17-timeshift.sh` | Section 17 - Timeshift Snapshot / Rollback |
| `sections/18-mounts-and-fstab.sh` | Section 18 - NFS/SMB Mounts and fstab Validation |
| `sections/19-dev-cli-tools.sh` | Section 19 - Developer CLI Tools |
| `sections/20-diagnostics-bundle.sh` | Section 20 - System Diagnostics Bundle |
| `sections/21-validation-report.sh` | Section 21 - Validation Report |
| `sections/22-ansible-setup.sh` | Section 22 - Ansible Automation Setup |
| `sections/23-terraform-setup.sh` | Section 23 - Terraform Setup |
| `sections/24-proxmox-toolkit.sh` | Section 24 - Proxmox Toolkit |
| `sections/25-synology-toolkit.sh` | Section 25 - Synology Toolkit |
| `sections/26-docker-stack-installer.sh` | Section 26 - Home Lab Docker Stack Installer |
| `sections/27-network-engineer-toolkit.sh` | Section 27 - Network Engineer Toolkit |
| `sections/28-logging-diagnostics-toolkit.sh` | Section 28 - Logging / Diagnostics Toolkit |
| `sections/29-media-download-toolkit.sh` | Section 29 - Media / Download Power Toolkit |
| `sections/30-laptop-brightness.sh` | Section 30 - Laptop Brightness / Backlight Toolkit |
| `sections/31-desktop-environment.sh` | Section 31 - Desktop Environment Awareness / Tweaks |
| `sections/32-diagnostics-dashboard-autofix.sh` | Section 32 - Diagnostics Dashboard / Auto-Fix |
| `sections/33-ageless-linux.sh` | Section 33 - Ageless Linux Compatibility Toolkit |
| `sections/34-state-history.sh` | Section 34 - State Tracking / Install History |
| `sections/35-backup-before-changes.sh` | Section 35 - Backup Before Major Changes |
| `sections/36-ansible-export.sh` | Section 36 - Ansible Export Mode |
| `sections/37-dotfiles-sync.sh` | Section 37 - Dotfiles / Settings Sync |

### ui/ - menus and entry point
| File | What it is |
|---|---|
| `ui/00-menus.sh` | Main menu, category browser and listings |
| `ui/10-search.sh` | Section search |
| `ui/20-favorites.sh` | Favorite sections |
| `ui/30-profiles.sh` | Build profiles / guided setup |
| `ui/40-first-run-wizard.sh` | First-run wizard |
| `ui/90-main.sh` | main() - program entry point |
