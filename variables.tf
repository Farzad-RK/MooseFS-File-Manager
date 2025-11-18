# ============================================================================
# Variable Definitions
# ============================================================================
# All configurable parameters for the MooseFS cluster deployment

# ----------------------------------------------------------------------------
# Provider Configuration
# ----------------------------------------------------------------------------

variable "libvirt_uri" {
  description = "Libvirt connection URI"
  type        = string
  default     = "qemu:///system"
}

# ----------------------------------------------------------------------------
# Network Configuration
# ----------------------------------------------------------------------------

variable "network_name" {
  description = "Name of the libvirt network"
  type        = string
  default     = "mfs-cluster-net"
}

variable "network_mode" {
  description = "Network mode (nat, route, bridge, none)"
  type        = string
  default     = "nat"
}

variable "network_cidr" {
  description = "Network CIDR block for the libvirt network"
  type        = string
  default     = "10.10.10.0/24"
}

# Static IP Configuration 

variable "master_ip" {
  description = "Static IP address for master server"
  type        = string
  default     = "10.0.1.100" # Outside DHCP range
}

variable "metalogger_ip" {
  description = "Static IP address for metalogger server"
  type        = string
  default     = "10.0.1.101"
}

variable "chunkserver_ips" {
  description = "Static IP addresses for chunkservers"
  type        = list(string)
  default     = ["10.0.1.102", "10.0.1.103"]
}

variable "network_gateway" {
  description = "Network gateway IP"
  type        = string
  default     = "10.0.1.1"
}

variable "network_netmask" {
  description = "Network netmask in CIDR notation"
  type        = number
  default     = 24 # 255.255.255.0
}

variable "dns_servers" {
  description = "DNS servers"
  type        = list(string)
  default     = ["10.0.1.1", "8.8.8.8"] # Use gateway as DNS
}


# ----------------------------------------------------------------------------
# Storage Configuration
# ----------------------------------------------------------------------------

variable "storage_pool" {
  description = "Libvirt storage pool name"
  type        = string
  default     = "default"
}

variable "base_image_name" {
  description = "Name for the base cloud image"
  type        = string
  default     = "debian-13-base.qcow2"
}

variable "base_image_url" {
  description = "URL to download Debian cloud image"
  type        = string
  # Using Debian 13 (Trixie) - Released August 2025
  default = "https://cloud.debian.org/images/cloud/trixie/20251006-2257/debian-13-generic-amd64-20251006-2257.qcow2"
}

# ----------------------------------------------------------------------------
# VM Resource Allocation
# ----------------------------------------------------------------------------

variable "master_memory" {
  description = "Master server RAM in MB"
  type        = number
  default     = 2048 # 2 GB
}

variable "master_vcpu" {
  description = "Master server vCPU count"
  type        = number
  default     = 1
}

variable "master_disk_size" {
  description = "Master server disk size in bytes"
  type        = number
  default     = 8589934592 # 8 GB
}

variable "metalogger_memory" {
  description = "Metalogger RAM in MB"
  type        = number
  default     = 1024 # 1 GB
}

variable "metalogger_vcpu" {
  description = "Metalogger vCPU count"
  type        = number
  default     = 1
}

variable "metalogger_disk_size" {
  description = "Metalogger disk size in bytes"
  type        = number
  default     = 6442450944 # 6 GB
}

variable "chunkserver_memory" {
  description = "Chunkserver RAM in MB"
  type        = number
  default     = 1024 # 1 GB
}

variable "chunkserver_vcpu" {
  description = "Chunkserver vCPU count"
  type        = number
  default     = 1
}

variable "chunkserver_disk_size" {
  description = "Chunkserver disk size in bytes"
  type        = number
  default     = 8589934592 # 8 GB
}

variable "chunkserver_count" {
  description = "Number of chunkservers to create"
  type        = number
  default     = 2

  validation {
    condition     = var.chunkserver_count >= 2
    error_message = "Minimum 2 chunkservers required for data redundancy (goal=2)."
  }
}

# ----------------------------------------------------------------------------
# VM Naming Configuration
# ----------------------------------------------------------------------------

variable "cluster_prefix" {
  description = "Prefix for all VM and resource names"
  type        = string
  default     = "mfs"
}

variable "domain_suffix" {
  description = "Domain suffix for FQDNs"
  type        = string
  default     = "local"
}

# ----------------------------------------------------------------------------
# Cloud-Init Configuration
# ----------------------------------------------------------------------------

variable "default_user" {
  description = "Default username for cloud-init"
  type        = string
  default     = "debian"
}

variable "default_password_hash" {
  description = "Hashed password for default user (passwd: debian)"
  type        = string
  # Generated with: mkpasswd -m sha-512 debian
  default = "$6$Jcl078ScQMGK3eyn$V0pDLN5uSO0JoZ5cjCUitGD6bnS/T3ge7JcpKosSAeQOin2pPZgkhJOkI6J3gfhRxGLJModbLm6xK.9mpi02g1"
}

variable "ssh_pwauth" {
  description = "Enable SSH password authentication"
  type        = bool
  default     = true
}

# ----------------------------------------------------------------------------
# Additional Packages
# ----------------------------------------------------------------------------

variable "additional_packages" {
  description = "Additional packages to install via cloud-init"
  type        = list(string)
  default     = ["curl", "wget", "gnupg2", "vim", "htop"]
}

