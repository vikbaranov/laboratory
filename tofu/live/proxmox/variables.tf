variable "state_passphrase" {
  description = "The passphrase to encrypt state file."
  type        = string
  nullable    = false
  sensitive   = true
}

variable "vms" {
  description = "VMs to create. Each map key is the VM name."
  type = map(object({
    vm_id          = number
    cpu_cores      = number
    memory         = number
    boot_disk_size = number
    additional_disks = list(object({
      interface = string
      size      = number
      iothread  = bool
    }))
  }))
}

variable "default_image" {
  description = "Key of var.images used for containers that don't set `image`."
  type        = string
  default     = "debian-13"
}

variable "containers" {
  description = "LXC containers keyed by name. Schema, defaults and validation live in modules/proxmox_lxc (var.containers), plus a root-only optional `image` field: a key of var.images, resolved to template_file_id. Falls back to var.default_image."
  type        = any
  default     = {}
}

variable "images" {
  description = "The list of LXC images to download."
  type        = map(string)
  default     = {}
}