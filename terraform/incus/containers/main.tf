terraform {
  required_providers {
    incus = {
      source  = "lxc/incus"
      version = "1.0.0"
    }
  }
  backend "gcs" {
    bucket = "hyphenspace"
    prefix = "incus/dev"
  }
}

provider "incus" {
  # Configuration options
}

locals {
  containers = {
    "ubuntu" = {
      image                = "images:ubuntu/resolute/cloud"
      ip                   = "10.20.30.20/24"
      group                = "sudo"
      sshd                 = "ssh"
      install_packages_cmd = "apt update; apt install openssh-server -y"
    }
    "almalinux" = {
      image                = "images:almalinux/10/cloud"
      ip                   = "10.20.30.21/24"
      group                = "wheel"
      sshd                 = "sshd"
      install_packages_cmd = "dnf install openssh-server -y"
    }
    "archlinux" = {
      image                = "images:archlinux/cloud"
      ip                   = "10.20.30.22/24"
      group                = "wheel"
      sshd                 = "sshd"
      install_packages_cmd = "pacman -Syu --needed --noconfirm openssh cronie"
    }
  }
}

resource "incus_instance" "containers" {
  for_each = local.containers

  name  = each.key
  image = each.value.image

  config = {
    "boot.autostart"            = true
    "limits.cpu"                = 4
    "cloud-init.network-config" = <<-EOT
    #cloud-config
    version: 2
    ethernets:
      eth0:
        dhcp4: false
        dhcp6: false
        addresses:
          - ${each.value.ip}
        routes:
          - to: 0.0.0.0/0
            via: 10.20.30.1
        nameservers:
          search: [hyphenspace.net]
          addresses: ["10.20.30.6", "10.20.30.10"]
    EOT
    "cloud-init.user-data"      = <<-EOT
    #cloud-config
    hostname: ${each.key}.
    ssh_pwauth: false
    users:
    - name: nd
      groups:
      - ${each.value.group}
      shell: /bin/bash
      ssh_authorized_keys:
      - ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBBfp2vsa7syXoXpR9enPcr3v7euTQZFOfncmJDN7x6YAczWFvU2umWpHmtTz4oANO6nsxE5Eyp3jQ+K8BdGvfi8= nd@x1c9
      - ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP6lNLvCJJj+uN9YwQr0A0SMjoUQ/R6Wqf1CiK57Riap
      sudo: ALL=(ALL) NOPASSWD:ALL
      lock_passwd: true
    runcmd:
      - |
          set -e
          for i in $(seq 1 30); do
            if getent hosts example.com >/dev/null 2>&1; then
              echo "DNS is ready."
              break
            fi
            echo "Waiting for DNS resolution... ($i/30)"
            sleep 1
          done
          # Keep cloud-init's password policy and let the package install its main config.
          if ! test -x /usr/sbin/sshd && printf '%s\n' 'PasswordAuthentication no' | cmp -s - /etc/ssh/sshd_config; then
            mkdir -p /etc/ssh/sshd_config.d
            mv /etc/ssh/sshd_config /etc/ssh/sshd_config.d/00-cloud-init-password-auth.conf
          fi
          ${each.value.install_packages_cmd}
      - systemctl enable ${each.value.sshd} --now
    EOT
  }
}
