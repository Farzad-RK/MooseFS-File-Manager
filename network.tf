# ============================================================================
# Network Configuration
# ============================================================================

# resource "libvirt_network" "cluster_net" {
#   name      = var.network_name
#   mode      = var.network_mode
#   autostart = true

#   # Libvirt automatically handles IP assignment and DHCP
# }

# data "libvirt_network" "cluster_net" {
#   name = var.network_name  # Your existing network name
# }