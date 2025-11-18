# ============================================================================
# Provider Configuration
# ============================================================================
# Configures Terraform version requirements and libvirt provider

terraform {
  required_version = ">= 1.0"

  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "~> 0.9.0" # Do not use legacy version (v0.8.x and earlier)
    }
  }
}

# Libvirt provider connects to local QEMU/KVM
# uri = "qemu:///system" uses system-level libvirt (requires root/sudo)
# Alternative: "qemu:///session" for user-level (limited functionality)
provider "libvirt" {
  uri = var.libvirt_uri
}