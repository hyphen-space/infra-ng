terraform {
  required_version = ">= 1.6.0"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.109.0"
    }
  }
  backend "gcs" {
    bucket = "hyphenspace"
    prefix = "pve1/containerhost"
  }
}

provider "proxmox" {
  endpoint = "https://pve1.hyphenspace.net"
  username = "root@pam"
  insecure = true
}

resource "proxmox_virtual_environment_file" "cloud_config_containerhost" {
  content_type = "snippets"
  datastore_id = "local"
  node_name    = "pve1"

  source_raw {
    data      = <<EOF
#cloud-config
hostname: containerhost.
ssh_pwauth: false
packages:
  - qemu-guest-agent
  - podman
users:
  - name: nd
    groups: sudo
    shell: /bin/bash
    ssh-authorized-keys:
      - ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBBfp2vsa7syXoXpR9enPcr3v7euTQZFOfncmJDN7x6YAczWFvU2umWpHmtTz4oANO6nsxE5Eyp3jQ+K8BdGvfi8= nd@x1c9
      - ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP6lNLvCJJj+uN9YwQr0A0SMjoUQ/R6Wqf1CiK57Riap
    sudo: ALL=(ALL) NOPASSWD:ALL
package_update: yes
package_upgrade: yes
runcmd:
  - curl -OL --output-dir /usr/local/bin https://raw.githubusercontent.com/dylanaraps/pfetch/master/pfetch
  - chmod +x /usr/local/bin/pfetch
  - systemctl enable qemu-guest-agent --now
  EOF
    file_name = "cloud-config-containerhost.yaml"
  }
}


resource "proxmox_virtual_environment_vm" "vm_van" {
  name        = "containerhost"
  vm_id       = 300
  description = "Host for Podman containers"
  tags        = ["terraform", "ssh", "podman"]
  node_name   = "pve1"

  agent {
    enabled = true
  }

  memory {
    dedicated = 2048
  }

  clone {
    datastore_id = "local-lvm"
    node_name    = "pve1"
    vm_id        = 1001
    full         = true
  }

  cpu {
    cores = 2
    type  = "host"
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = 30
  }

  initialization {
    dns {
      servers = ["10.20.30.6", "10.20.30.10"]
      domain  = "hyphenspace.net"
    }
    ip_config {
      ipv4 {
        address = "10.20.30.9/24"
        gateway = "10.20.30.1"
      }
    }

    user_data_file_id = proxmox_virtual_environment_file.cloud_config_containerhost.id
  }

  network_device {
    bridge = "vmbr0"
  }

  serial_device {}
}
