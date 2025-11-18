# ============================================================================
# Cloud-Init Configuration - v0.9.0 Schema
# ============================================================================

# Master Server Cloud-Init
resource "libvirt_cloudinit_disk" "master_init" {
  name = "${var.cluster_prefix}-master-cloudinit"

  user_data = file("${path.module}/cloud-init/master.yaml")

  # meta_data is REQUIRED in v0.9.0
  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-master
    local-hostname: ${var.cluster_prefix}-master
  EOF

  # Setting static ip for master
  network_config = <<-EOF
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - ${var.master_ip}/${var.network_netmask}
      gateway4: ${var.network_gateway}
      nameservers:
        addresses: ${jsonencode(var.dns_servers)}
EOF

  # NO 'pool' argument in v0.9.0
}

# Upload cloud-init ISO to pool as a volume
resource "libvirt_volume" "master_seed" {
  name   = "${var.cluster_prefix}-master-seed.iso"
  pool   = var.storage_pool
  format = "iso"

  create = {
    content = {
      url = libvirt_cloudinit_disk.master_init.path
    }
  }
}

# Metalogger Cloud-Init
resource "libvirt_cloudinit_disk" "metalogger_init" {
  name = "${var.cluster_prefix}-metalogger-cloudinit"

  user_data = file("${path.module}/cloud-init/metalogger.yaml")

  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-metalogger
    local-hostname: ${var.cluster_prefix}-metalogger
  EOF

  # Setting static IP for metalogger
  network_config = <<-EOF
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - ${var.metalogger_ip}/${var.network_netmask}
      gateway4: ${var.network_gateway}
      nameservers:
        addresses: ${jsonencode(var.dns_servers)}
EOF
}

resource "libvirt_volume" "metalogger_seed" {
  name   = "${var.cluster_prefix}-metalogger-seed.iso"
  pool   = var.storage_pool
  format = "iso"

  create = {
    content = {
      url = libvirt_cloudinit_disk.metalogger_init.path
    }
  }
}

# Chunkserver Cloud-Init
resource "libvirt_cloudinit_disk" "chunk_init" {
  count = var.chunkserver_count
  name  = "${var.cluster_prefix}-chunk${count.index + 1}-cloudinit"

  user_data = file("${path.module}/cloud-init/chunkserver.yaml")

  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-chunk${count.index + 1}
    local-hostname: ${var.cluster_prefix}-chunk${count.index + 1}
  EOF

  # Setting static IP for chunkservers
  network_config = <<-EOF
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - ${var.chunkserver_ips[count.index]}/${var.network_netmask}
      gateway4: ${var.network_gateway}
      nameservers:
        addresses: ${jsonencode(var.dns_servers)}
EOF
}

resource "libvirt_volume" "chunk_seed" {
  count  = var.chunkserver_count
  name   = "${var.cluster_prefix}-chunk${count.index + 1}-seed.iso"
  pool   = var.storage_pool
  format = "iso"

  create = {
    content = {
      url = libvirt_cloudinit_disk.chunk_init[count.index].path
    }
  }
}