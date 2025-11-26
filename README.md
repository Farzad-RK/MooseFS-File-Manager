# IaC Provisioning of MooseFS with a Microservice-Based Web File Manager

## 1. Introdcution

The primary objective is to automate the deployment of a fully functional MooseFS environment—covering VM creation, network configuration, software installation, and service initialization—using Terraform with minimal manual intervention. By leveraging Terraform’s declarative approach and the Libvirt provider, the entire cluster can be reproduced reliably and consistently on any host machine that supports KVM virtualization.

The MooseFS portion of the project implements a four-node distributed storage cluster, consisting of a master server, a metalogger, and two chunkservers. All nodes are provisioned automatically using cloud-init, which handles tasks such as hostname assignment, static IP configuration, package installation, and service startup. This design ensures a deterministic deployment pipeline where infrastructure and configuration are version-controlled, repeatable, and portable.

A web-based file manager complements the storage layer and represents the client-side interaction with the distributed file system. It is implemented as a microservice architecture composed of two Docker containers:

- **FastAPI backend**, responsible for exposing REST endpoints that interact with the MooseFS-mounted directory on the host.
- **ReactJS frontend,** providing a user interface for uploading, retrieving, and managing files stored in the distributed system.

The deployment strategy intentionally avoids public cloud providers such as AWS or Azure. Instead, the use of the [Terraform Libvirt provider](https://github.com/dmacvicar/terraform-provider-libvirt) enables the system to run on a single physical machine or dedicated server without dependence on external cloud infrastructure.

## 2. MooseFS Architecture

### 2.1 Overview

MooseFS (Moose File System) is a distributed, fault-tolerant file system designed for high availability and scalability. The architecture follows a master-slave model with specialized components that work together to provide a unified, POSIX-compliant storage solution across multiple physical or virtual machines.

### 2.2 Master Server

**Role:** Central coordinator and metadata manager of the MooseFS cluster.

**Functionality:**

- **Metadata Management:** Stores all filesystem metadata including file names, directory structures, permissions, timestamps, and file-to-chunk mappings
- **Coordination:** Orchestrates filesystem operations and coordinates communication between clients and chunkservers
- **Chunk Placement:** Determines chunk storage locations based on replication goals and server availability
- **Monitoring & Replication:** Tracks chunkserver health and maintains configured chunk copies across different servers

### 2.3 Metalogger Server

**Role:** Metadata backup system providing high availability for the master server. 

**Note:** The community version of MooseFS lacks automatic failover mechanism, and we have to manually handle metadata files and DNS changes. 

**Functionality:**

- **Metadata Replication:** Continuously receives and stores metadata changes from the master
- **Disaster Recovery:** Enables quick master recovery by maintaining up-to-date metadata backups
- **Hot Standby:** Can be promoted to master role upon primary master failure
- **Change Logging:** Records all metadata modifications chronologically

### 2.4 Chunkserver

**Role:** Storage nodes that hold actual file data in fixed-size chunks.

**Functionality:**

- **Data Storage:** Stores file chunks (typically 64MB segments) on local disk storage
- **Redundancy:** Maintains replicated copies of chunks across multiple servers
- **Data Serving:** Responds to client read/write requests for stored chunks
- **Health Reporting:** Regularly reports storage capacity and operational status to the master
- **Data Integrity:** Performs periodic chunk verification to detect corruption

### 2.5 Fault Tolerance and Replication Model

MooseFS provides fault tolerance through a configurable *replication goal*, which specifies the number of copies maintained for each file or directory. When the goal is greater than one and multiple chunkservers are available, the system can withstand failures or temporary unavailability of individual storage nodes. Files with only one replica remain vulnerable, regardless of the number of deployed chunkservers.

If a chunkserver fails or becomes disconnected, any file with at least two valid replicas remains fully accessible through other servers. Data that falls below its configured goal is automatically re-replicated to healthy chunkservers to restore the required level of redundancy. When new chunkservers are added, they immediately contribute storage capacity and may be used to host additional replicas.

MooseFS ensures data consistency by maintaining versioned chunk fragments. A chunkserver returning after downtime does not introduce stale data; outdated fragments are discarded and replaced with current versions during synchronization. The system also provides administrative tools to inspect under-replicated files and to adjust replication goals as needed.

Client failures do not affect filesystem coherence. At worst, only data that had not yet been transmitted to chunkservers may be lost, but no global inconsistency is introduced.

## **3. Web-Based File Manager Architecture**

### **3.1 Overview**

The web-based file manager is a microservice-oriented system designed to provide user-level interaction with the MooseFS distributed file system. It consists of a stateless backend service that exposes a REST API for filesystem operations and a decoupled frontend that delivers an interactive user interface. The system operates on top of a POSIX-compliant MooseFS mount point, enabling transparent file manipulation while abstracting away underlying replication, chunk distribution, and fault-tolerance mechanisms of the distributed storage layer.

### 3.2 Backend Service (FastAPI)

**Role:** Acts as the logical control plane of the web application, mediating all file operations between the client interface and the MooseFS filesystem.

**Functionality:**

- **Filesystem Abstraction:** Converts high-level user actions into POSIX-compliant operations on MooseFS (create, delete, rename, read, write).
- **Metadata Access:** Retrieves MooseFS file information such as size, timestamps, and replica count using standard MooseFS client utilities.
- **REST API Exposure:** Provides endpoints for file listing, uploads, downloads, deletions, renaming, and metadata retrieval.
- **Request Handling:** Ensures consistent input validation and structured API responses.
- **Stateless Operation:** Does not retain any application state aside from instantaneous filesystem actions, allowing horizontal scalability.

### **3.3 Frontend Service (React.js)**

**Role:** Delivers the graphical user interface that enables users to interact with the filesystem through the backend API.

**Functionality:**

- **User Interaction Layer:** Provides file browsing, detail inspection, uploading, deletion, and renaming through a modern web interface.
- **API Integration:** Forwards user actions to the backend through HTTP requests and renders returned results.
- **Interface Abstraction:** Shields the user entirely from the underlying distributed architecture of MooseFS.

## 4. Implementation of the Infrastructure

### 4.1 Infrastructure Overview

The MooseFS cluster deployment is organized into modular Terraform configuration files, each addressing a specific aspect of the infrastructure. This modular approach enhances maintainability and follows Infrastructure-as-Code best practices:

- **provider.tf:** Defines the libvirt provider and connection parameters
- **variables.tf:** Declares configurable parameters for cluster customization
- **main.tf:** Serves as the orchestration entry point
- **storage.tf:** Manages virtual disk provisioning for all VMs
- **vms.tf:** Defines virtual machine resources and hardware specifications
- **cloud-init.tf:** Generates cloud-init seed ISOs with node-specific configurations
- **master.yaml, metalogger.yaml, chunkserver.yaml:** Cloud-init templates for each node type

This separation of concerns enables independent modification of infrastructure components without cross-dependencies, facilitating version control and collaborative development.

### 4.2 DNS Configuration Strategy

MooseFS documentation mandates proper DNS configuration for master server resolution, stating that "DNS can resolve one host name as more than one IP address" to support high availability architectures with multiple master servers. The conventional approach involves configuring DNS servers with A records mapping `mfsmaster` to one or more master server IP addresses.

Our implementation satisfies this requirement through static IP assignment combined with `/etc/hosts` file injection via cloud-init, rather than deploying dedicated DNS infrastructure. This approach provides:

- **Consistency:** All nodes receive identical hostname-to-IP mappings during initialization
- **Simplicity:** Eliminates external DNS server dependencies and configuration complexity
- **Reliability:** Hostname resolution functions immediately without network-dependent DNS queries
- **Isolation:** Operates seamlessly in NAT-isolated networks where external DNS may be unavailable

Each cloud-init configuration injects cluster-wide DNS records into `/etc/hosts`:

```
10.0.1.100  mfsmaster mfs-master
10.0.1.100  mfsmaster01 mfs-master
10.0.1.101  mfs-metalogger
10.0.1.102  mfs-chunk1
10.0.1.103  mfs-chunk2

```

The master server is resolvable via both `mfsmaster` and `mfsmaster01` hostnames, providing the flexibility to expand to multiple master servers in future deployments while maintaining backward compatibility with existing configurations.

### 4.3 Terraform Configuration Structure

### 4.3.1 Provider Configuration

The deployment utilizes the community-maintained [terraform-provider-libvirt](https://github.com/dmacvicar/terraform-provider-libvirt), which enables Terraform to manage libvirt resources on non-cloud environments. The provider connects to the local libvirt daemon via the system socket:

```hcl
provider "libvirt" {
  uri = "qemu:///system"
}

```

This configuration allows Terraform to provision KVM virtual machines on a single physical host or dedicated server without dependency on public cloud providers.

### 4.3.2 Variable Definitions

The `variables.tf` file declares all configurable parameters, enabling customization without modifying core infrastructure code:

- **Network Configuration:** IP addresses, netmask, gateway, and domain suffix
- **Resource Allocation:** Memory and vCPU counts for each node type
- **Cluster Sizing:** Number of chunkservers to deploy
- **Storage:** Pool name and disk sizes
- **Authentication:** Default user credentials and SSH configuration

This parameterization supports multiple deployment scenarios—development, testing, and production—through different variable value files.

### 4.4 Storage Provisioning

The `storage.tf` configuration manages virtual disk creation for all cluster nodes. Each VM requires two storage volumes:

1. **Primary OS Disk:** Cloned from Debian 13 "Trixie" cloud image
    - Format: qcow2 (copy-on-write, space-efficient)
    - Attached as virtio device (vda) for optimal I/O performance
    - Contains operating system and MooseFS binaries
2. **Cloud-Init Seed ISO:** Contains initialization data
    - Generated from cloud-init disk resources
    - Attached as CDROM device (sda) via SATA bus
    - Read during first boot for automated configuration

**Resource Naming Convention:**

```
{cluster_prefix}-master-disk, {cluster_prefix}-master-seed.iso
{cluster_prefix}-metalogger-disk, {cluster_prefix}-metalogger-seed.iso
{cluster_prefix}-chunk{N}-disk, {cluster_prefix}-chunk{N}-seed.iso

```

The base Debian cloud image is downloaded once and cached in the libvirt storage pool, with subsequent VM disks created as copy-on-write clones to minimize storage consumption and provisioning time.

### 4.5 Virtual Machine Definitions

The `vms.tf` file defines hardware specifications using the libvirt provider v0.9.0 schema. All VMs share common structural elements while allowing role-specific resource allocation.

### 4.5.1 Common VM Configuration

**Hardware Emulation:**

- OS Type: HVM (Hardware Virtual Machine) with full virtualization
- Architecture: x86_64
- Machine Type: Q35 chipset (modern PCI Express-based platform)
- Boot Behavior: `running = true` ensures immediate startup after creation

**Device Configuration:**

The v0.9.0 schema organizes devices under a unified `devices` block:

```hcl
devices = {
  disks = [
    { source = {...}, target = { dev = "vda", bus = "virtio" } },
    { device = "cdrom", source = {...}, target = { dev = "sda", bus = "sata" } }
  ]
  interfaces = [
    { type = "network", source = { network = var.network_name }, model = "virtio" }
  ]
  consoles = [
    { type = "pty", target_type = "serial", target_port = 0 }
  ]
  graphics = { vnc = { listen = "0.0.0.0" } }
  video = { type = "vga" }
}

```

**Network Configuration:**

- Virtio network model for paravirtualized performance
- Connected to NAT-isolated virtual network
- Enables inter-VM communication while isolating from external hosts

**Management Interfaces:**

- Serial console via PTY for emergency access (`virsh console`)
- VNC graphics interface for GUI-based management
- VGA video adapter for graphical console

### 4.5.2 Node-Specific Specifications

**Master Server (10.0.1.100):**

- Handles metadata operations and cluster coordination
- Hosts CGI web interface for monitoring
- Resource allocation: Configurable memory and vCPU based on cluster size

**Metalogger Server (10.0.1.101):**

- Passive metadata backup with minimal computational overhead
- Lower resource requirements compared to master
- Can be co-located with other services in resource-constrained environments

**Chunkserver Array (10.0.1.102, 10.0.1.103 ):**

- Deployed using Terraform `count` parameter for horizontal scaling
- Resource allocation typically higher for I/O-intensive operations
- Indexed access to storage resources: `libvirt_volume.chunk_disk[count.index]`

The `count` meta-argument enables declarative scaling—adjusting `var.chunkserver_count` automatically provisions or destroys instances without manual configuration changes.

### 4.6 Cloud-Init Configuration Architecture

The `cloud-init.tf` file generates role-specific initialization configurations using Terraform's `templatefile()` function to inject variables into YAML templates.

### 4.6.1 Cloud-Init Components

Each cloud-init disk resource comprises three configuration sections:

**User-Data:** Primary configuration YAML containing:

- Hostname and FQDN settings
- User account creation and authentication
- Package installation directives
- System configuration commands (runcmd)
- Service initialization sequences

**Meta-Data:** Instance-specific identifiers:

```yaml
instance-id: {cluster_prefix}-{role}-001
local-hostname: {cluster_prefix}-{role}

```

**Network-Config:** Static IP configuration using Netplan v2 format:

```yaml
version: 2
ethernets:
  id0:
    match:
      name: "en*"
    dhcp4: false
    addresses:
      - {static_ip}/{netmask}
    routes:
      - to: default
        via: {gateway}
    nameservers:
      addresses:
        - {gateway}
        - 8.8.8.8

```

The wildcard interface matching (`name: "en*"`) accommodates modern predictable network interface naming schemes (ens3, enp1s0) without hardcoding specific interface names.

### 4.7 Node-Specific Cloud-Init Configurations

### 4.7.1 Master Server Configuration

The master server requires comprehensive initialization as the central coordinator.

**Package Installation:**

- System utilities: vim, curl, wget, htop, net-tools, qemu-guest-agent
- MooseFS components: `moosefs-master`, `moosefs-cli`, `moosefs-cgi`, `moosefs-cgiserv`

**Repository Configuration:**

```bash
mkdir -p /etc/apt/keyrings
curl -fsSL https://repository.moosefs.com/moosefs.key | gpg --dearmor -o /etc/apt/keyrings/moosefs.gpg
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/moosefs.gpg] http://repository.moosefs.com/moosefs-4/apt/debian/trixie trixie main" > /etc/apt/sources.list.d/moosefs.list

```

This configuration adds the official MooseFS repository with GPG signature verification for package authenticity.

**Configuration Deployment:**

- Example configurations copied from `/usr/share/doc/moosefs-master/examples/` to `/etc/mfs/`
- Files: `mfsmaster.cfg` (server configuration), `mfsexports.cfg` (client access control)
- Ownership: `mfs:mfs` with permissions 750

**Metadata Initialization:**

```bash
mkdir -p /var/lib/mfs
if [ ! -f /var/lib/mfs/metadata.mfs ]; then
  if [ -f /var/lib/mfs/metadata.mfs.empty ]; then
    mv /var/lib/mfs/metadata.mfs.empty /var/lib/mfs/metadata.mfs
  else
    touch /var/lib/mfs/metadata.mfs
  fi
fi
chmod 600 /var/lib/mfs/metadata.mfs

```

The metadata file initialization handles both fresh installations (using provided empty template) and ensures proper permissions (600) for security.

**Service Initialization:**

- `moosefs-master.service`: Core metadata management daemon
- `moosefs-cgiserv.service`: Web monitoring interface (accessible on port 9425)

Both services are enabled for automatic startup and immediately started during provisioning.

**Apt Lock Prevention:**

Debian systems may execute automatic unattended-upgrades at boot, potentially causing package installation conflicts. The configuration includes a wait loop to ensure exclusive apt access:

```bash
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || \
      fuser /var/lib/dpkg/lock >/dev/null 2>&1; do
  echo "Apt is locked – waiting..."
  sleep 5
done

```

This mechanism prevents race conditions and ensures reliable package installation.

### 4.7.2 Metalogger Server Configuration

The metalogger configuration is streamlined, reflecting its passive role in metadata backup.

**Installation:**

- Single package: `moosefs-metalogger`
- Minimal configuration: Default settings from `/usr/share/doc/moosefs-metalogger/examples/mfsmetalogger.cfg`

**Service Management:**

```bash
systemctl enable moosefs-metalogger.service
systemctl start moosefs-metalogger.service

```

### 4.7.3 Chunkserver Configuration

Chunkserver initialization focuses on storage preparation and master registration.

**Storage Directory Preparation:**

```bash
mkdir -p /mnt/chunks
chown -R mfs:mfs /mnt/chunks
chmod 770 /mnt/chunks

```

The `/mnt/chunks` directory serves as the primary chunk storage location. Proper ownership and permissions ensure the MooseFS daemon has full access while maintaining security.

**Storage Path Registration:**

```bash
cp /usr/share/doc/moosefs-chunkserver/examples/mfshdd.cfg /etc/mfs/mfshdd.cfg
echo "/mnt/chunks" >> /etc/mfs/mfshdd.cfg

```

The `mfshdd.cfg` file enumerates all directories where chunks should be stored. Multiple paths can be specified for load distribution across different disks.

## 5. Implementation of the Web-Based File Manager

### **5.1 Overview**

The second major component of the project is a lightweight microservice-based web application that provides an interface for interacting with the MooseFS distributed file system. In order to maintain the DevOps and cloud-centric nature of the overall system, the application is designed as two decoupled microservices:

1. **A FastAPI backend** — exposing a REST API for filesystem operations
2. **A React.js frontend** — providing a modern, responsive user interface

Both services are deployed as Docker containers and orchestrated through a Docker Compose stack. The application does not directly access MooseFS through proprietary APIs; instead, it interacts with MooseFS through a POSIX mount exposed to the host. 


### **5.2 Architectural Design**

The microservice architecture follows a simple but effective separation of concerns:

- The **FastAPI backend** handles all filesystem logic, including file uploads, downloads, deletions, renaming, and metadata queries.
- The **React frontend** communicates with the backend through REST endpoints.
- Both services share access to MooseFS through a bind-mounted directory (`/mnt/mfs`) on the host.

This results in the following interaction model:

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   React.js      │────▶│    FastAPI      │────▶│    MooseFS      │
│   Frontend      │     │    Backend      │     │   /mnt/mfs      │
│   (Port 3000)   │     │   (Port 8000)   │     │ (POSIX Mount)   │
└─────────────────┘     └─────────────────┘     └─────────────────┘

```

## **5.3 Backend Microservice (FastAPI)**

### **5.3.1 Role and Responsibilities**

The backend implements the core functionality of the file manager by acting as an intermediary between the UI and the filesystem. Its primary responsibilities include:

- Receiving HTTP requests from the frontend
- Performing filesystem operations directly on the MooseFS mount
- Querying file metadata, including replica information
- Providing standardized JSON responses for all operations
- Exposing automatically documented API endpoints via OpenAPI

The backend service is written in Python and built using FastAPI with asynchronous support, and automatic documentation.

### **5.3.2 REST API Endpoints**

The backend provides a minimal but complete set of endpoints:

- `GET /api/files` — list files
- `POST /api/files/upload` — upload a file
- `GET /api/files/{filename}/download` — stream file to user
- `DELETE /api/files/{filename}` — delete file
- `PUT /api/files/{filename}/rename` — rename file
- `GET /health` — used by Docker healthcheck

Internally, the backend interacts with MooseFS **exactly like a normal Linux client**, using the directory supplied through the environment variable `MFS_MOUNT_PATH`.

### **5.3.3 Containerization and Configuration**

The backend container is built from a small image using a dedicated Dockerfile and configured through Docker Compose:

- Exposes port **8000**
- Mounts `/mnt/mfs` from the host into the container
- Supplies `MFS_MOUNT_PATH` through environment variables
- Includes a healthcheck to monitor container readiness
- Automatically restarts unless stopped manually

## **5.4 Frontend Microservice (React.js)**

### **5.4.1 Role and User Experience**

The React frontend provides a clean graphical interface for interacting with MooseFS. It renders files in a grid-based layout and enables:
- Uploading files
- Downloading files
- Deleting files
- Renaming files
- Viewing detailed metadata in modals
- Browsing storage visually

It communicates only with the backend through REST endpoints and does not have access to the filesystem directly.

### 5.4.2 Build and Deployment

The frontend is packaged as a Docker container:

- Exposes port **3000**
- Communicates with the backend through the environment variable `REACT_APP_API_URL`
- Includes a Docker healthcheck for uptime monitoring

This makes it fully portable and independent of the backend implementation.

### 5.4.3 Docker Compose

The two microservices are deployed together using a `docker-compose.yml` file that defines:

- Build instructions for both containers
- Shared network `mfs-network`
- Environment variables for configuration
- Healthchecks for continuous monitoring

## 6. Preparing the Host

These are the necessary steps we need to take before provisioning our VMs. It should be noted that the following instructions have been tested on Ubuntu distribution(Ubuntu 20.04.6 LTS).

### 6.1 Installation of Terraform

Install HashiCorp's GPG key.

`wget -O - https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg`

Add the official Hashicord repository to the sources list.

`echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] [https://apt.releases.hashicorp.com](https://apt.releases.hashicorp.com/) $(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release || lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list`

Update the repositories and Install Terraform.

`sudo apt update && sudo apt install terraform`

### 6.2 Installation of Virsh (Libvirt command-line)

We need to install these packages via below command:
- libvirt-clients: contains virsh command-line tool 
- **l**ibvirt-daemon-system**:** the libvirt service
- qemu-kvm: QEMU-KVM is a Linux-based virtualization solution that combines QEMU, a machine emulator, with KVM, a kernel module that provides hardware acceleration
`sudo apt install libvirt-clients libvirt-daemon-system qemu-kvm`

### 6.3 Configuration of Storage Pool

Using virsh, storage pools can be defined in two primary ways:

- **Directory-based pool storage:** creates a pool from a simple directory path on the host filesystem where VM disk images are stored as individual files; straightforward to set up but offers limited performance optimization.
- **LVM pool storage:** leverages Logical Volume Manager to create pools from logical volumes; provides advanced features like snapshots and dynamic resizing, suited for production environments but requires pre-configured LVM and greater administrative complexity.

We’ll be using a directory based storage pool managed by Virsh for the sake of simplicity.

`virsh pool-define-as \
--name default \
--type dir \
--target ~/kvm-storage-pool`

Starting the storage pool and setting it to start on boot. 

`virsh pool-start default
virsh pool-autostart default`

### 6.4 Configuration of Virtual Network

Since we want to isolate the VMs from the external hosts, it’s a good practice to set forward mode to “NAT”.The **forward mode='nat'** setting implements Network Address Translation, which masquerades all outgoing VM traffic through the host's IP address. 
This command provides a streamlined approach to network configuration by automatically handling the define, validation, and application of changes without requiring separate manual steps.

`virsh net-edit default`

### 6.5 Installing MooseFS client

We need to install `moosefs-client` on the machine that is going to be use the file system. With this tool we can mount file systems, check the status of file, change the replication policy, and many other maintenance related tasks.

 `sudo apt install moosefs-client`

## 7 Deployment

We have to clone the project that is consisted of two modules:

- **mfs-infrastructure**: All the necessary scripts to provision the infrastructure
- **mfs-file-manager:** Contains the code and deployment logic of backend and frontend microservices

### 7.1.1 Initialize Terraform

Navigate to `mfs-infrastructure` ****directory and run below command to initialize Terraform.
This command will download the necessary dependencies, and create a file named `terraform.tfstate` ****to keep track of the state of deployment.

`terraform init` 

### 7.1.**2 Review the Infrastructure Plan**

By applying the command below we can see the description of the infrastructure to be deployed. This command will show the difference between the current deployed infrastructure and the changes to Terraform scripts:

`terraform plan`

### **7.1.3 Deploy the Infrastructure**

After reviewing the changes, we can deploy the infrastructure using below command:

`terraform apply`

### **7.1.4 Access the Virtual Machines**

It will take a few minutes to have all the VMs up and running.In the meantime we can inspect the deployed machines by having ssh access to them. These are the ssh credentials to enter each machine:

**username: debian**

**password: test**

### 7.1.5 Verify Cloud-Init Execution

After entering the machines we can check the logs of cloud-init to see if our cluster has been configured properly:

`sudo tail -f /var/log/cloud-init-output.log`

### 7.1.6 Access to MooseFS Web Interface

A successful deployment will result in deployment of MooseFS CGI server that we can manage the cluster via web interface it provides. You can have access to the web interface from this link:
[`http://10.0.1.100:9425/mfs.cgi`](http://10.0.1.100:9425/mfs.cgi)

![moose-fs-cgi-server.png](./figures/moose-fs-cgi-server.png)

### 7.1.7 Mount Point Configuration

We need to create the mount point directory, and mount it with below commands:

`mkdir -p /mnt/ mfs`

`sudo mfsmount /mnt/mfs -H 10.0.1.100`  

### 7.1.8 Checking Mount Point Status

We can check the mounted file system to view its available/uses storage simply by issuing this command:

`df -h | grep mfs` 

### 7.2.1 **Web-Based File Manager**

Navigate to `mfs-file-manager` directory and change the permission to `start.sh` bash script so we could execute it:
`chmod +x start.sh`

### 7.2.1 Running the Deployment Script

Run the command below and select the first option to build and start the microservices:

`./start.sh`

![moose-fs-file-manager-deployment.png](./figures/moose-fs-file-manager-deployment.png)

### 7.2.2 Access to MooseFS File Manager

After a successful deployment via docker-compose, we can have access to file manager interface from the host machine:
`http://localhost:3000/`

![moose-fs-file-manager-web-app.png](./figures/moose-fs-file-manager-web-app.png)
