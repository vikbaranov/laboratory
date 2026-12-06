variable "node_name" {
  description = "Proxmox node where containers are created."
  type        = string
}

variable "description" {
  description = "Description applied to each container."
  type        = string
  default     = "Managed by Terraform"
}

variable "tags" {
  description = "Lowercase Proxmox tags applied to every container."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition = alltrue([
      for tag in var.tags : can(regex("^[a-z0-9_][a-z0-9_+.-]*$", tag))
    ])
    error_message = "Each tag must start with a lowercase letter, digit, or underscore and contain only lowercase letters, digits, underscores, plus signs, dots, or hyphens."
  }
}

variable "ssh_keys" {
  description = "List of ssh keys to add."
  type        = list(string)
  default     = []
}

variable "network_bridge" {
  description = "Linux bridge for container network interfaces."
  type        = string
  default     = "vmbr0"
  nullable    = false
}

variable "disk_datastore_id" {
  description = "Datastore for container root disks."
  type        = string
  default     = "local-lvm"
}
variable "template_file_id" {
  description = "Default OS template file ID, e.g. local:vztmpl/debian-13-standard_13.6-1_amd64.tar.zst."
  type        = string
  nullable    = false
}

variable "os_type" {
  description = "OS type of the template. Proxmox uses it to configure hostname and network inside the container; \"unmanaged\" skips that."
  type        = string
  default     = "debian"
  nullable    = false
}

variable "containers" {
  description = "Containers to create. Each map key is the container name."
  type = map(object({
    vm_id        = optional(number)
    cpu_cores    = optional(number, 1)
    memory       = optional(number)
    swap         = optional(number)
    disk_size    = optional(number, 10)
    ipv4_address = optional(string, "dhcp")
    ipv4_gateway = optional(string)

    nesting = optional(bool, true)

    started = optional(bool)
    on_boot = optional(bool)
    tags    = optional(set(string), [])

    # Overrides of module-wide defaults
    template_file_id = optional(string)
    os_type          = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue(flatten([
      for c in var.containers : [for tag in c.tags : can(regex("^[a-z0-9_][a-z0-9_+.-]*$", tag))]
    ]))
    error_message = "Per-container tags follow the same rules as var.tags."
  }
}
