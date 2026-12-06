mock_provider "proxmox" {}

variables {
  node_name   = "test-node"
  clone_vm_id = 9000
}

run "hardware_defaults" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init = false
        disks      = [{ interface = "scsi1", size = 10 }]
      }
    }
  }

  assert {
    condition     = length(proxmox_virtual_environment_vm.this["demo"].tags) == 0
    error_message = "No tags should be added unless the caller supplies them."
  }

  assert {
    condition = alltrue([
      for vm in [proxmox_virtual_environment_vm.this["demo"]] :
      vm.scsi_hardware == "virtio-scsi-single" && vm.disk[0].interface == "scsi0" &&
      vm.network_device[0].model == null && vm.operating_system[0].type == "l26" &&
      alltrue([for disk in vm.disk : disk.discard == "on" && !disk.iothread])
    ])
    error_message = "Keep the VirtIO Linux hardware defaults and discard, but leave I/O threads off."
  }
}

run "hardware_overrides" {
  command = plan

  variables {
    tags = ["owner-platform", "managed", "owner-platform"]
    vms = {
      demo = {
        cloud_init            = false
        scsi_hardware         = "lsi"
        boot_disk_interface   = "sata0"
        disk_discard          = "ignore"
        network_model         = "e1000"
        operating_system_type = "other"
        disks = [
          { interface = "scsi0", size = 10 },
          { interface = "virtio1", size = 10, discard = "on", iothread = true },
        ]
      }
    }
  }

  assert {
    condition     = join(",", proxmox_virtual_environment_vm.this["demo"].tags) == "managed,owner-platform"
    error_message = "Proxmox tags should be sorted and deduplicated without rewriting them."
  }

  assert {
    condition = alltrue([
      for vm in [proxmox_virtual_environment_vm.this["demo"]] :
      vm.scsi_hardware == "lsi" && vm.disk[0].interface == "sata0" &&
      vm.network_device[0].model == "e1000" && vm.operating_system[0].type == "other"
    ])
    error_message = "The module should pass the selected controller, boot slot, NIC model, and OS type to Proxmox."
  }

  assert {
    condition = join(",", sort([
      for disk in proxmox_virtual_environment_vm.this["demo"].disk :
      "${disk.interface}:${disk.discard}:${disk.iothread}"
    ])) == "sata0:ignore:false,scsi0:ignore:false,virtio1:on:true"
    error_message = "Disks should inherit discard unless overridden and use I/O threads only when requested."
  }
}

run "boot_disk_iothread_opt_in" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init         = false
        boot_disk_iothread = true
        disks              = [{ interface = "scsi1", size = 10 }]
      }
    }
  }

  assert {
    condition = join(",", sort([
      for disk in proxmox_virtual_environment_vm.this["demo"].disk : "${disk.interface}:${disk.iothread}"
    ])) == "scsi0:true,scsi1:false"
    error_message = "Enabling an I/O thread on the boot disk should not enable it on additional disks."
  }
}

run "invalid_boot_disk_iothread" {
  command = plan

  variables {
    vms = {
      demo = { cloud_init = false, boot_disk_interface = "sata0", boot_disk_iothread = true }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_extra_disk_iothread" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init    = false
        scsi_hardware = "lsi"
        disks         = [{ interface = "scsi1", size = 10, iothread = true }]
      }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_tags" {
  command = plan

  variables {
    tags = ["team ops"]
  }

  expect_failures = [var.tags]
}

run "uppercase_tags" {
  command = plan

  variables {
    tags = ["Platform"]
  }

  expect_failures = [var.tags]
}

run "talos_style_vm" {
  command = plan

  variables {
    clone_vm_id = null
    tags        = ["terraform"]
    vms = {
      talos = {
        vm_id         = 100
        cloud_init    = false
        mac_address   = "BC:24:11:E1:8D:98"
        disk_ssd      = true
        boot_order    = ["scsi0", "ide3"]
        cdrom_file_id = "local:iso/talos.iso"
        tags          = ["talos"]
        disks         = [{ interface = "scsi1", size = 32 }]
      }
    }
  }

  assert {
    condition = alltrue([
      for vm in [proxmox_virtual_environment_vm.this["talos"]] :
      vm.vm_id == 100 && length(vm.clone) == 0 &&
      vm.cdrom[0].interface == "ide3" && vm.cdrom[0].file_id == "local:iso/talos.iso" &&
      vm.network_device[0].mac_address == "BC:24:11:E1:8D:98" &&
      join(",", vm.boot_order) == "scsi0,ide3" &&
      join(",", vm.tags) == "talos,terraform" &&
      alltrue([for disk in vm.disk : disk.ssd])
    ])
    error_message = "A VM without a template should get no clone block, keep its ID/MAC, inherit ssd, and merge tags."
  }
}

run "invalid_mac_address" {
  command = plan

  variables {
    vms = {
      demo = { cloud_init = false, mac_address = "not-a-mac" }
    }
  }

  expect_failures = [var.vms]
}
