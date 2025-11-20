# ============================================================================
# Virtual Machine Definitions - v0.9.0 Schema
# ============================================================================

# Master Server VM
resource "libvirt_domain" "master" {
  name   = "${var.cluster_prefix}-master"
  memory = var.master_memory * 1024 # Convert MB to KB
  vcpu   = var.master_vcpu

  running = true # Start VM after creation

  os = {
    type    = "hvm"
    arch    = "x86_64"
    machine = "q35"
  }
  # v0.9.0: Everything under 'devices' as nested attributes
  devices = {
    # Disks as array of maps
    disks = [
      {
        source = {
          pool   = libvirt_volume.master_disk.pool
          volume = libvirt_volume.master_disk.name
        }
        target = {
          dev = "vda"
          bus = "virtio"
        }
      },
      {
        device = "cdrom"
        source = {
          pool   = libvirt_volume.master_seed.pool
          volume = libvirt_volume.master_seed.name
        }
        target = {
          dev = "sda"
          bus = "sata"
        }
      }
    ]


    # Network interfaces as array of maps
    interfaces = [
      {
        type = "network"
        source = {
          network = var.network_name
        }
        model = "virtio"
      }
    ]

    # Re-add console for debugging
    consoles = [
      {
        type        = "pty"
        target_type = "serial"
        target_port = 0
      }
    ]

      graphics = {
    vnc = {
      listen = "0.0.0.0"
    }
  }

  video = {
    type = "vga"
  }

  }

}

# Metalogger Server VM
resource "libvirt_domain" "metalogger" {
  name   = "${var.cluster_prefix}-metalogger"
  memory = var.metalogger_memory * 1024
  vcpu   = var.metalogger_vcpu

  running = true # Start VM after creation

  os = {
    type    = "hvm"
    arch    = "x86_64"
    machine = "q35"
  }

  devices = {
    disks = [
      {
        source = {
          pool   = libvirt_volume.metalogger_disk.pool
          volume = libvirt_volume.metalogger_disk.name
        }
        target = {
          dev = "vda"
          bus = "virtio"
        }
      },
      {
        device = "cdrom"
        source = {
          pool   = libvirt_volume.metalogger_seed.pool
          volume = libvirt_volume.metalogger_seed.name
        }
        target = {
          dev = "sda"
          bus = "sata"
        }
      }
    ]


    # Network interfaces as array of maps
    interfaces = [
      {
        type = "network"
        source = {
          network = var.network_name
        }
        model = "virtio"
      }
    ]

    # Re-add console for debugging
    consoles = [
      {
        type        = "pty"
        target_type = "serial"
        target_port = 0
      }
    ]

      graphics = {
    vnc = {
      listen = "0.0.0.0"
    }
  }

  video = {
    type = "vga"
  }

  }

}

# Chunkserver VMs
resource "libvirt_domain" "chunk" {
  count  = var.chunkserver_count
  name   = "${var.cluster_prefix}-chunk${count.index + 1}"
  memory = var.chunkserver_memory * 1024
  vcpu   = var.chunkserver_vcpu

  running = true # Start VM after creation

  os = {
    type    = "hvm"
    arch    = "x86_64"
    machine = "q35"
  }

  devices = {
    disks = [
      {
        source = {
          pool   = libvirt_volume.chunk_disk[count.index].pool
          volume = libvirt_volume.chunk_disk[count.index].name
        }
        target = {
          dev = "vda"
          bus = "virtio"
        }
      },
      {
        device = "cdrom"
        source = {
          pool   = libvirt_volume.chunk_seed[count.index].pool
          volume = libvirt_volume.chunk_seed[count.index].name
        }
        target = {
          dev = "sda"
          bus = "sata"
        }
      }
    ]

      
    # Network interfaces as array of maps
    interfaces = [
      {
        type = "network"
        source = {
          network = var.network_name
        }
        model = "virtio"
      }
    ]

    # Re-add console for debugging
    consoles = [
      {
        type        = "pty"
        target_type = "serial"
        target_port = 0
      }
    ]

   graphics = {
    vnc = {
      listen = "0.0.0.0"
    }
  }

  video = {
    type = "vga"
  }

  }

}

