# ============================================================================
# MooseFS Cluster - Main Configuration File
# ============================================================================
# This is the main entry point that orchestrates the entire deployment
# 
# Deployment Order:
# 1. Network (network.tf)
# 2. Storage volumes (storage.tf)
# 3. Cloud-init disks (cloud-init.tf)
# 4. Virtual machines (vms.tf)
# 5. Outputs (outputs.tf)
#
# All *.tf files in this directory are automatically loaded by Terraform
# ============================================================================

# This file serves as documentation for the deployment flow
# The actual resources are defined in their respective files:
#
# - provider.tf     : Terraform and provider configuration
# - variables.tf    : All configurable parameters
# - network.tf      : Virtual network for cluster communication
# - storage.tf      : Base image and VM disk volumes
# - cloud-init.tf   : Cloud-init configuration disks
# - vms.tf          : Virtual machine definitions
# - outputs.tf      : Information displayed after deployment

# Locals for computed values and common configurations
locals {
  # Timestamp for unique resource naming if needed
  timestamp = formatdate("YYYYMMDD-hhmm", timestamp())

  # Total resource calculations
  total_memory = var.master_memory + var.metalogger_memory + (var.chunkserver_memory * var.chunkserver_count)
  total_vcpus  = var.master_vcpu + var.metalogger_vcpu + (var.chunkserver_vcpu * var.chunkserver_count)
  total_vms    = 2 + var.chunkserver_count

  # Disk size calculations (in GB for readability)
  master_disk_gb      = var.master_disk_size / 1073741824
  metalogger_disk_gb  = var.metalogger_disk_size / 1073741824
  chunkserver_disk_gb = var.chunkserver_disk_size / 1073741824

  # Common tags/labels (if needed for documentation)
  common_labels = {
    project     = "moosefs-cluster"
    managed_by  = "terraform"
    environment = "development"
  }
}

