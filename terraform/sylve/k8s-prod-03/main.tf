terraform {
  required_version = ">= 1.9.0, < 2.0.0"

  required_providers {
    sylve = {
      source  = "local/sylve"
      version = "0.1.0"
    }
  }
}

# Reads SYLVE_ENDPOINT and SYLVE_TOKEN (or SYLVE_USERNAME/SYLVE_PASSWORD).
provider "sylve" {
  endpoint = "https://sylve.hyphenspace.net"
  username = "codex"
  password = var.sylve_password
}

module "sylve" {
  source = "local/sylve"

  vms = {
    vm = {
      id            = var.vm_id
      name          = var.vm_name
      pool          = var.pool
      switch_name   = var.switch_name
      iso           = var.iso_uuid
      cpu_cores     = var.cpu_cores
      memory_mib    = var.memory_mib
      disk_size_gib = var.disk_size_gib
      cloud_init    = true

      vnc_enabled = var.vnc_enabled
      vnc_port    = var.vnc_enabled ? var.vnc_port : 0
      vnc_bind    = "127.0.0.1"

      running                   = var.running
      start_at_boot             = var.start_at_boot
      delete_storage_on_destroy = var.delete_storage_on_destroy
    }
  }

  vm_cloud_init = {
    vm = {
      cloud_init_user_data = file("${path.module}/cloud-init.yaml")

      cloud_init_meta_data = yamlencode({
        "instance-id"    = "vm-${var.vm_id}"
        "local-hostname" = var.vm_name
      })

      cloud_init_network_config = file("${path.module}/network-config.yaml")
    }
  }
}

output "vm" {
  description = "The VM's ID, name, power state, and storage/network attachment IDs."
  value       = module.sylve.vms["vm"]
}