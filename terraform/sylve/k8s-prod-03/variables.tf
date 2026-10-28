variable "vm_id" {
  description = "Unused Sylve guest ID (1-9999), shared with VM and jail IDs."
  type        = number
  default     = 101
}

variable "vm_name" {
  description = "Name displayed in Sylve."
  type        = string
  default     = "example-vm"
}

variable "pool" {
  description = "Existing ZFS pool enabled for Sylve use."
  type        = string
}

variable "switch_name" {
  description = "Existing Sylve switch, or none for an isolated VM."
  type        = string
}

variable "iso_uuid" {
  description = "UUID of an installer ISO already downloaded by Sylve."
  type        = string
}

variable "cpu_cores" {
  description = "Number of virtual CPU cores."
  type        = number
  default     = 2
}

variable "memory_mib" {
  description = "VM memory in MiB."
  type        = number
  default     = 2048
}

variable "disk_size_gib" {
  description = "Size of the primary ZVOL disk in GiB."
  type        = number
  default     = 20
}

variable "vnc_enabled" {
  description = "Enable the graphical console for installing the guest OS."
  type        = bool
  default     = true
}

variable "vnc_port" {
  description = "Free VNC port on the Sylve host; ignored when VNC is disabled."
  type        = number
  default     = 5901
}

variable "running" {
  description = "Whether the VM should run. Start it after reviewing the ISO and console settings."
  type        = bool
  default     = false
}

variable "start_at_boot" {
  description = "Start the VM automatically when the Sylve host boots."
  type        = bool
  default     = false
}

variable "delete_storage_on_destroy" {
  description = "Delete the VM's disks when destroying it. False retains them."
  type        = bool
  default     = false
}

variable "sylve_password" {
  description = "Sylve password"
  type        = string
  default     = ""
}