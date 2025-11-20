# # ============================================================================
# # Outputs - v0.9.0 Schema
# # ============================================================================

# # Data sources to query IP addresses after VMs are created
# data "libvirt_domain_interface_addresses" "master" {
#   domain = libvirt_domain.master.id

#   depends_on = [libvirt_domain.master]
# }

# data "libvirt_domain_interface_addresses" "metalogger" {
#   domain = libvirt_domain.metalogger.id

#   depends_on = [libvirt_domain.metalogger]
# }

# data "libvirt_domain_interface_addresses" "chunk" {
#   count  = var.chunkserver_count
#   domain = libvirt_domain.chunk[count.index].id

#   depends_on = [libvirt_domain.chunk]
# }


# # Network info
# output "network_info" {
#   description = "Network configuration (pre-existing)"
#   value = {
#     name = var.network_name  
#     mode = "Pre-existing network (managed with virsh)"
#   }
# }

# # Master server info
# output "master" {
#   description = "Master server information"
#   value = {
#     name = libvirt_domain.master.name
#     ip   = try(data.libvirt_domain_interface_addresses.master.interfaces[0].addrs[0].addr, "pending")
#     ssh  = "ssh ${var.default_user}@${try(data.libvirt_domain_interface_addresses.master.interfaces[0].addrs[0].addr, "pending")}"
#   }
# }

# # Metalogger server info
# output "metalogger" {
#   description = "Metalogger server information"
#   value = {
#     name = libvirt_domain.metalogger.name
#     ip   = try(data.libvirt_domain_interface_addresses.metalogger.interfaces[0].addrs[0].addr, "pending")
#     ssh  = "ssh ${var.default_user}@${try(data.libvirt_domain_interface_addresses.metalogger.interfaces[0].addrs[0].addr, "pending")}"
#   }
# }

# # Chunkservers info
# output "chunkservers" {
#   description = "Chunkserver information"
#   value = [
#     for idx in range(var.chunkserver_count) : {
#       name = libvirt_domain.chunk[idx].name
#       ip   = try(data.libvirt_domain_interface_addresses.chunk[idx].interfaces[0].addrs[0].addr, "pending")
#       ssh  = "ssh ${var.default_user}@${try(data.libvirt_domain_interface_addresses.chunk[idx].interfaces[0].addrs[0].addr, "pending")}"
#     }
#   ]
# }

# # All IPs in simple format
# output "all_ips" {
#   description = "All VM IP addresses"
#   value = {
#     master     = try(data.libvirt_domain_interface_addresses.master.interfaces[0].addrs[0].addr, "pending")
#     metalogger = try(data.libvirt_domain_interface_addresses.metalogger.interfaces[0].addrs[0].addr, "pending")
#     chunkservers = [
#       for idx in range(var.chunkserver_count) :
#       try(data.libvirt_domain_interface_addresses.chunk[idx].interfaces[0].addrs[0].addr, "pending")
#     ]
#   }
# }

# # Deployment summary
# output "deployment_summary" {
#   description = "Deployment summary and next steps"
#   value       = <<-EOT

#     ╔════════════════════════════════════════════════════════════════╗
#     ║           MooseFS Cluster Deployment Complete!                 ║
#     ╚════════════════════════════════════════════════════════════════╝

#     📊 Cluster Configuration:
#        • VMs: ${1 + 1 + var.chunkserver_count} total (1 master + 1 metalogger + ${var.chunkserver_count} chunkservers)
#        • Total RAM: ${var.master_memory + var.metalogger_memory + (var.chunkserver_memory * var.chunkserver_count)} MB
#        • Base Image: Debian 13 (Trixie)

#     🔐 Default Credentials:
#        • Username: ${var.default_user}
#        • Password: debian (CHANGE IMMEDIATELY!)

#     🌐 IP Addresses:
#        • Master:      ${try(data.libvirt_domain_interface_addresses.master.interfaces[0].addrs[0].addr, "pending")}
#        • Metalogger:  ${try(data.libvirt_domain_interface_addresses.metalogger.interfaces[0].addrs[0].addr, "pending")}
#        • Chunkservers: ${join(", ", [for idx in range(var.chunkserver_count) : try(data.libvirt_domain_interface_addresses.chunk[idx].interfaces[0].addrs[0].addr, "pending")])}

#     🖥️  Console Access:
#        • virsh console ${var.cluster_prefix}-master
#        • virsh console ${var.cluster_prefix}-metalogger
#        • virsh console ${var.cluster_prefix}-chunk1
#        • virsh console ${var.cluster_prefix}-chunk2

#     📝 Next Steps:
#        1. Wait 2-3 minutes for cloud-init to complete
#        2. SSH into VMs and change default password
#        3. Install MooseFS packages on all nodes
#        4. Configure MooseFS cluster
#        5. Set replication goal=2 minimum

#     📖 View detailed output: terraform output

#   EOT
# }