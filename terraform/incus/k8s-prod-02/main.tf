terraform {
  required_version = ">= 1.6.0"
  required_providers {
    incus = {
      source  = "lxc/incus"
      version = "1.2.0"
    }
  }
  backend "gcs" {
    bucket = "hyphenspace"
    prefix = "incus/k8s-prod-02"
  }
}

provider "incus" {
  # Configuration options
}

locals {
  containers = {
    "k8s-prod-02" = {
      image                = "images:ubuntu/resolute/cloud"
      ip                   = "10.20.30.9/24"
      group                = "sudo"
      sshd                 = "ssh"
      type                 = "virtual-machine"
      install_packages_cmd = "apt update; apt install openssh-server -y"
    }
  }
}

resource "incus_instance" "k8s-prod-02" {
  for_each = local.containers

  name  = each.key
  image = each.value.image
  type  = each.value.type

  config = {
    "boot.autostart"            = "true"
    "security.secureboot"       = "false"
    "limits.cpu"                = 4
    "limits.memory"             = "8GiB"
    "cloud-init.network-config" = <<-EOT
    #cloud-config
    version: 2
    ethernets:
      enp5s0:
        dhcp4: false
        dhcp6: false
        addresses:
          - "${each.value.ip}"
        routes:
          - to: 0.0.0.0/0
            via: 10.20.30.1
        nameservers:
          search: [hyphenspace.net]
          addresses: ["10.20.30.6", "10.20.30.10"]
    EOT
    "cloud-init.user-data"      = <<-EOT
    #cloud-config
    hostname: k8s-prod-02
    users:
    - name: nd
      groups:
      - wheel
      shell: /bin/bash
      ssh_authorized_keys:
      - ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBBfp2vsa7syXoXpR9enPcr3v7euTQZFOfncmJDN7x6YAczWFvU2umWpHmtTz4oANO6nsxE5Eyp3jQ+K8BdGvfi8= nd@x1c9
      - ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP6lNLvCJJj+uN9YwQr0A0SMjoUQ/R6Wqf1CiK57Riap
      sudo: ALL=(ALL) NOPASSWD:ALL
      passwd: "$6$M/U.ndGkt4AZsQfd$ErJ/SKndLLCP8ZuJhny8i5WdesF3ad/JMkp1C4NAWIx1OMPSRufAU3C6omt60JmKrJNGwEiuIOioa2qmli6A80"
      lock_passwd: false
    runcmd:
      - |
          for i in $(seq 1 30); do
            if getent hosts example.com >/dev/null 2>&1; then
              echo "DNS is ready."
              break
            fi
            echo "Waiting for DNS resolution... ($i/30)"
            sleep 1
          done
      - ${each.value.install_packages_cmd}
      - systemctl enable ${each.value.sshd} --now
    EOT
  }

  device {
    name = "agent"
    type = "disk"
    properties = {
      source = "agent:config"
    }
  }

}

