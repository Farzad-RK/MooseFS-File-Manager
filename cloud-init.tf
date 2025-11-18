# ============================================================================
# Cloud-Init Configuration
# ============================================================================
# Generates cloud-init seed ISOs for automated VM provisioning
# Each node type (master, metalogger, chunkserver) has its own configuration
# 
# Cloud-init handles:
# - User creation and authentication
# - Network configuration (static IPs)
# - Package installation
# - Initial system setup
# 
# Seed ISOs are attached as CD-ROM devices to VMs during first boot

# ----------------------------------------------------------------------------
# Master Server Cloud-Init
# ----------------------------------------------------------------------------
# The master server manages filesystem metadata and coordinates operations

resource "libvirt_cloudinit_disk" "master_init" {
  name = "${var.cluster_prefix}-master-cloudinit"

  # Use templatefile() to substitute variables in YAML
  user_data = templatefile("${path.module}/cloud-init/master.yaml", {
    hostname         = "${var.cluster_prefix}-master"
    fqdn             = "${var.cluster_prefix}-master.${var.domain_suffix}"
    default_user     = var.default_user
    default_password = "test" # Change this in production!
    ssh_pwauth       = var.ssh_pwauth
    static_ip        = var.master_ip
  })

  # Instance metadata for cloud-init
  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-master-001
    local-hostname: ${var.cluster_prefix}-master
  EOF

  # Network configuration with static IP
  # Uses wildcard matching to work with any interface name (ens3, enp1s0, etc.)
  network_config = <<-EOF
    version: 2
    ethernets:
      id0:
        match:
          name: "en*"
        dhcp4: false
        addresses:
          - ${var.master_ip}/${var.network_netmask}
        routes:
          - to: default
            via: ${var.network_gateway}
        nameservers:
          addresses:
            - ${var.network_gateway}
            - 8.8.8.8
  EOF
}

# Upload cloud-init disk to libvirt storage pool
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

# ----------------------------------------------------------------------------
# Metalogger Server Cloud-Init
# ----------------------------------------------------------------------------
# The metalogger provides metadata backup for high availability

resource "libvirt_cloudinit_disk" "metalogger_init" {
  name = "${var.cluster_prefix}-metalogger-cloudinit"

  user_data = templatefile("${path.module}/cloud-init/metalogger.yaml", {
    hostname         = "${var.cluster_prefix}-metalogger"
    fqdn             = "${var.cluster_prefix}-metalogger.${var.domain_suffix}"
    default_user     = var.default_user
    default_password = "test"
    ssh_pwauth       = var.ssh_pwauth
    static_ip        = var.metalogger_ip
  })

  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-metalogger-001
    local-hostname: ${var.cluster_prefix}-metalogger
  EOF

  network_config = <<-EOF
    version: 2
    ethernets:
      id0:
        match:
          name: "en*"
        dhcp4: false
        addresses:
          - ${var.metalogger_ip}/${var.network_netmask}
        routes:
          - to: default
            via: ${var.network_gateway}
        nameservers:
          addresses:
            - ${var.network_gateway}
            - 8.8.8.8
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

# ----------------------------------------------------------------------------
# Chunkserver Cloud-Init
# ----------------------------------------------------------------------------
# Chunkservers store actual file data chunks across the cluster
# Multiple instances created based on var.chunkserver_count

resource "libvirt_cloudinit_disk" "chunk_init" {
  count = var.chunkserver_count
  name  = "${var.cluster_prefix}-chunk${count.index + 1}-cloudinit"

  user_data = templatefile("${path.module}/cloud-init/chunkserver.yaml", {
    hostname         = "${var.cluster_prefix}-chunk${count.index + 1}"
    fqdn             = "${var.cluster_prefix}-chunk${count.index + 1}.${var.domain_suffix}"
    default_user     = var.default_user
    default_password = "test"
    ssh_pwauth       = var.ssh_pwauth
    static_ip        = var.chunkserver_ips[count.index]
  })

  meta_data = <<-EOF
    instance-id: ${var.cluster_prefix}-chunk${count.index + 1}-001
    local-hostname: ${var.cluster_prefix}-chunk${count.index + 1}
  EOF

  network_config = <<-EOF
    version: 2
    ethernets:
      id0:
        match:
          name: "en*"
        dhcp4: false
        addresses:
          - ${var.chunkserver_ips[count.index]}/${var.network_netmask}
        routes:
          - to: default
            via: ${var.network_gateway}
        nameservers:
          addresses:
            - ${var.network_gateway}
            - 8.8.8.8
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

# ============================================================================
# Notes
# ============================================================================
# 
# Interface Naming:
# - Modern Linux uses predictable interface names (ens3, enp1s0, etc.)
# - We use wildcard matching (name: "en*") to work with any interface
# - This avoids hardcoding specific interface names like eth0
# 
# Static IP Assignment:
# - IPs are assigned outside DHCP range to avoid conflicts
# - Default range: 10.0.1.100-103 (outside DHCP 10.0.1.2-99)
# 
# Security Notes:
# - Default password is "test" - CHANGE IN PRODUCTION!
# - SSH password authentication enabled - use SSH keys in production
# - Sudo without password - restrict in production
# 
# Customization:
# - Edit YAML files in cloud-init/ directory for node-specific changes
# - Modify variables.tf for network and cluster-wide settings
# - Uncomment MooseFS installation commands when ready to deploy