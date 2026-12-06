variable "base_packages" {
  description = "Packages installed on first boot by cloud-init."
  type        = list(string)
  default     = []
}

variable "ci_passwordless_sudo" {
  description = "Grant the custom cloud-init user passwordless sudo."
  type        = bool
  default     = false
  nullable    = false
}

variable "ci_ssh_keys" {
  description = "SSH public keys added to the cloud-init user."
  type        = list(string)
  default     = []
}

variable "ci_username" {
  description = "User created by cloud-init."
  type        = string
  default     = "cloud"
}

variable "clone_vm_id" {
  description = "Template VM ID to clone for every VM. Leave null to create VMs from scratch (e.g. booted from an ISO)."
  type        = number
  default     = null
}

variable "cloud_init_datastore_id" {
  description = "Datastore for cloud-init drives."
  type        = string
  default     = "local-lvm"
}

variable "description" {
  description = "Description applied to each virtual machine."
  type        = string
  default     = "Managed by Terraform"
}

variable "disk_datastore_id" {
  description = "Datastore for cloned VM disks."
  type        = string
  default     = "local-lvm"
}

variable "network_bridge" {
  description = "Linux bridge for VM network devices."
  type        = string
  default     = "vmbr0"
}

variable "node_name" {
  description = "Proxmox node where VMs are created."
  type        = string
}

variable "snippets_datastore_id" {
  description = "Datastore with the Snippets content type enabled."
  type        = string
  default     = "local"
}

variable "tags" {
  description = "Lowercase Proxmox tags applied to every VM."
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

variable "vms" {
  description = "VMs to create. Each map key is the VM name."
  type = map(object({
    vm_id                 = optional(number)
    cpu_cores             = optional(number, 2)
    cpu_type              = optional(string, "x86-64-v2-AES")
    machine               = optional(string, "q35")
    memory                = optional(number, 2048)
    scsi_hardware         = optional(string, "virtio-scsi-single")
    boot_disk_interface   = optional(string, "scsi0")
    boot_disk_iothread    = optional(bool, false)
    disk_size             = optional(number, 20)
    disk_discard          = optional(string, "on")
    disk_ssd              = optional(bool, false)
    boot_order            = optional(list(string))
    cdrom_file_id         = optional(string)
    network_model         = optional(string)
    mac_address           = optional(string)
    operating_system_type = optional(string, "l26")
    ipv4_address          = optional(string, "dhcp")
    ipv4_gateway          = optional(string)
    guest_agent           = optional(string, "disabled")
    started               = optional(bool)
    on_boot               = optional(bool, false)
    cloud_init            = optional(bool, true)
    tags                  = optional(set(string), [])
    disks = optional(list(object({
      interface    = string
      size         = number
      datastore_id = optional(string)
      discard      = optional(string)
      iothread     = optional(bool, false)
      ssd          = optional(bool)
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue(flatten([
      for vm in var.vms : [for tag in vm.tags : can(regex("^[a-z0-9_][a-z0-9_+.-]*$", tag))]
    ]))
    error_message = "Per-VM tags follow the same rules as var.tags."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : vm.mac_address == null || can(regex("^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$", vm.mac_address))
    ])
    error_message = "mac_address must look like BC:24:11:00:00:01."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : vm.cdrom_file_id == null || !contains(concat([vm.boot_disk_interface], [for disk in vm.disks : disk.interface]), "ide3")
    ])
    error_message = "ide3 is reserved for the CD-ROM when cdrom_file_id is set."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : contains(["disabled", "preinstalled", "cloud_init"], vm.guest_agent)
    ])
    error_message = "guest_agent must be disabled, preinstalled, or cloud_init."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : vm.guest_agent != "cloud_init" || vm.cloud_init
    ])
    error_message = "guest_agent = \"cloud_init\" requires cloud_init to be enabled."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : !contains([for disk in vm.disks : disk.interface], vm.boot_disk_interface)
    ])
    error_message = "Additional disks must not use the VM's boot_disk_interface."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : length(vm.disks) == length(distinct([for disk in vm.disks : disk.interface]))
    ])
    error_message = "Additional disk interfaces must be unique within each VM."
  }

  validation {
    condition = alltrue(flatten([
      for vm in var.vms : [
        for interface in concat([vm.boot_disk_interface], [for disk in vm.disks : disk.interface]) :
        can(regex("^(ide[0-3]|sata[0-5]|scsi([0-9]|[12][0-9]|30)|virtio([0-9]|1[0-5]))$", interface))
      ]
    ]))
    error_message = "Disk slots must be ide0–ide3, sata0–sata5, scsi0–scsi30, or virtio0–virtio15."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : !vm.cloud_init || (
        vm.boot_disk_interface != "ide2" && !contains([for disk in vm.disks : disk.interface], "ide2")
      )
    ])
    error_message = "Do not use ide2 for a boot or additional disk when cloud_init is enabled; the provider can use it for the cloud-init drive."
  }

  validation {
    condition = alltrue([
      for vm in var.vms : contains(["on", "ignore"], vm.disk_discard) && alltrue([
        for disk in vm.disks : disk.discard == null ? true : contains(["on", "ignore"], disk.discard)
      ])
    ])
    error_message = "Disk discard must be on or ignore for both boot and additional disks."
  }

  validation {
    condition = alltrue(flatten([
      for vm in var.vms : [
        for slot in concat(
          vm.boot_disk_iothread ? [vm.boot_disk_interface] : [],
          [for disk in vm.disks : disk.interface if disk.iothread],
          ) : startswith(slot, "virtio") || (
          startswith(slot, "scsi") && vm.scsi_hardware == "virtio-scsi-single"
        )
      ]
    ]))
    error_message = "I/O threads require a VirtIO disk or a SCSI disk using the virtio-scsi-single controller."
  }
}
