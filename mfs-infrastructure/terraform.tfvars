# ============================================================================
# Terraform Variables Override
# ============================================================================
# Customize these values for your specific deployment
# This file is optional - defaults are defined in variables.tf

# Example: Use different network range
# network_cidr = "192.168.100.0/24"

# Example: Increase master server resources
# master_memory = 4096
# master_vcpu = 2

# Example: Create 3 chunkservers instead of 2
# chunkserver_count = 3

# Example: Add more packages
# additional_packages = ["curl", "wget", "gnupg2", "vim", "htop", "net-tools"]


# Example: Custom cluster naming
# cluster_prefix = "moosefs"
# domain_suffix = "cluster.local"

# Use local base image file instead of downloading
base_image_url = "../../debian-13-generic-amd64-20251006-2257.qcow2"

# Using default network created by virsh
network_name = "default"

# Using bridge mode 
network_mode = "bridge"