# shellcheck shell=bash
# ============================================================================
# sections/23-terraform-setup.sh - Section 23 - Terraform Setup
# ============================================================================
#
# Menu category : System External Automation (automation)
# Menu number   : 27   (legacy section ID 23)
# Entry point   : section_23_terraform_setup()   registered in SECTION_FUNCS[23]
# Pre-change backup prompt : YES (lib/50-prechange-backup.sh)
# In build profiles       : devops, full
#
# WHAT IT DOES
#
# Adds the official HashiCorp apt repo (apt.releases.hashicorp.com) for the
# detected codename, installs Terraform, and optionally creates
# ~/Projects/terraform-starter and runs terraform fmt + init in it.
#
# Loaded by setup.sh in the order given in modules.list (build.sh concatenates in
# the same order). Functions only: nothing here runs until main() calls it.
#
# DOWNLOADS (hardened): everything this section downloads goes through
# lib/87-secure-downloads.sh using ids from downloads.conf: hashicorp-key (pinned fingerprint).
# ============================================================================
# ---- end of module header: code below is the original script (comments added only), except the download code, which was hardened ----


# ---------- Section 23 ----------
section_23_terraform_setup() {
  show_section_header "Section 23 - Terraform Setup"

  local keyring="/usr/share/keyrings/hashicorp-archive-keyring.gpg"
  local repo_file="/etc/apt/sources.list.d/hashicorp.list"
  local hashicorp_codename=""
  local project_root="${STARTING_HOME}/Projects/terraform-starter"
  local main_tf="${project_root}/main.tf"
  local gitignore_file="${project_root}/.gitignore"

  detect_os

  hashicorp_codename="$(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release 2>/dev/null || true)"
  if [[ -z "$hashicorp_codename" && "$DISTRO_FAMILY" == "ubuntu" ]]; then
    hashicorp_codename="$APT_CODENAME"
  fi

  if [[ -z "$hashicorp_codename" ]]; then
    case "$APT_CODENAME" in
      trixie) hashicorp_codename="noble" ;;
      bookworm) hashicorp_codename="jammy" ;;
      bullseye) hashicorp_codename="focal" ;;
      *) hashicorp_codename="$APT_CODENAME" ;;
    esac
  fi

  info "Configuring the official HashiCorp apt repository using codename: $hashicorp_codename"

  if ! sudo_run_live "Install Terraform repo prerequisites" apt-get install -y wget gpg ca-certificates; then
    record_failure "terraform-repo-prereqs"
    return 1
  fi

  backup_file "$keyring" || true
  backup_file "$repo_file" || true

  # Key id hashicorp-key in downloads.conf (pinned fingerprint).
  if ! ws_install_apt_key hashicorp-key "$keyring"; then
    error "Failed to download, verify or install the HashiCorp signing key"
    record_failure "terraform-signing-key"
    return 1
  fi

  if $DRY_RUN; then
    info "[DRY-RUN] Would write ${repo_file}"
  else
    echo "deb [arch=$(dpkg --print-architecture) signed-by=${keyring}] https://apt.releases.hashicorp.com ${hashicorp_codename} main" | sudo tee "$repo_file" >/dev/null
  fi

  if ! sudo_run_live "Update apt after adding the HashiCorp repository" apt-get update; then
    record_failure "terraform-repo-update"
    return 1
  fi

  if ! pkg_install terraform; then
    error "Failed to install Terraform"
    record_failure "terraform-install"
    return 1
  fi

  if command_exists terraform; then
    terraform version | head -n1 | tee -a "$LOG_FILE"
    success "Terraform command verified"
  else
    error "Terraform command was not found after installation"
    record_failure "terraform-verify"
    return 1
  fi

  if confirm "Create a starter Terraform project in ${project_root}?" "Y"; then
    run_as_user mkdir -p "$project_root" >>"$LOG_FILE" 2>&1 || true

    run_as_user bash -c 'cat > "$1" <<"EOF"
terraform {
  required_version = ">= 1.0.0"
}

locals {
  hostname = "terraform-control-node"
}

output "hostname" {
  value = local.hostname
}
EOF' _ "$main_tf" >>"$LOG_FILE" 2>&1 || true

    run_as_user bash -c 'cat > "$1" <<"EOF"
.terraform/
.terraform.lock.hcl
terraform.tfstate
terraform.tfstate.*
*.tfvars
*.tfplan
crash.log
EOF' _ "$gitignore_file" >>"$LOG_FILE" 2>&1 || true

    success "Created starter Terraform project: $project_root"
  fi

  if confirm "Run terraform fmt and terraform init in the starter project now?" "Y"; then
    if [[ -d "$project_root" ]]; then
      run_as_user terraform -chdir="$project_root" fmt >>"$LOG_FILE" 2>&1 || true
      if run_as_user terraform -chdir="$project_root" init 2>&1 | tee -a "$LOG_FILE"; then
        success "Terraform starter project initialized"
      else
        warn "Terraform init failed in the starter project"
        record_failure "terraform-init"
      fi
    else
      warn "Starter project does not exist yet. Skipping terraform init."
    fi
  fi
}
