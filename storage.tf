# ============================================================================
# Storage Configuration - v0.9.0 Schema
# ============================================================================

# Base Cloud Image - Downloads from URL
resource "libvirt_volume" "base" {
  name   = var.base_image_name
  pool   = var.storage_pool
  format = "qcow2"

  # v0.9.0: use 'create' nested attribute (with =)
  create = {
    content = {
      url = var.base_image_url
    }
  }
}

# Master Server Disk - Copy-on-write from base
resource "libvirt_volume" "master_disk" {
  name     = "${var.cluster_prefix}-master.qcow2"
  pool     = var.storage_pool
  format   = "qcow2"
  capacity = var.master_disk_size # Use 'capacity' not 'size'

  # v0.9.0: use 'backing_store' nested attribute (with =)
  backing_store = {
    path   = libvirt_volume.base.path
    format = "qcow2"
  }
}

# Metalogger Disk
resource "libvirt_volume" "metalogger_disk" {
  name     = "${var.cluster_prefix}-metalogger.qcow2"
  pool     = var.storage_pool
  format   = "qcow2"
  capacity = var.metalogger_disk_size

  backing_store = {
    path   = libvirt_volume.base.path
    format = "qcow2"
  }
}

# Chunkserver Disks
resource "libvirt_volume" "chunk_disk" {
  count    = var.chunkserver_count
  name     = "${var.cluster_prefix}-chunk${count.index + 1}.qcow2"
  pool     = var.storage_pool
  format   = "qcow2"
  capacity = var.chunkserver_disk_size

  backing_store = {
    path   = libvirt_volume.base.path
    format = "qcow2"
  }
}