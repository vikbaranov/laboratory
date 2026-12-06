mock_provider "proxmox" {}

variables {
  node_name   = "test-node"
  clone_vm_id = 9000
}

run "provider_assigned_ids" {
  command = plan

  variables {
    vms = {
      first  = { cloud_init = false }
      second = { cloud_init = false }
    }
  }

  assert {
    condition = (
      join(",", keys(output.vms)) == "first,second" &&
      alltrue([for vm in output.vms : contains(keys(vm), "vm_id")])
    )
    error_message = "VMs without explicit IDs should plan successfully and expose their assigned IDs in the output."
  }
}

run "boot_disk_collision" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init          = false
        boot_disk_interface = "virtio0"
        disks               = [{ interface = "virtio0", size = 10 }]
      }
    }
  }

  expect_failures = [var.vms]
}

run "duplicate_disk_slot" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init = false
        disks = [
          { interface = "scsi1", size = 10 },
          { interface = "scsi1", size = 20 },
        ]
      }
    }
  }

  expect_failures = [var.vms]
}

run "disk_slots_are_per_vm" {
  command = plan

  variables {
    vms = {
      first = {
        cloud_init = false
        disks      = [{ interface = "scsi1", size = 10 }]
      }
      second = {
        cloud_init = false
        disks      = [{ interface = "scsi1", size = 10 }]
      }
    }
  }

  assert {
    condition     = length(proxmox_virtual_environment_vm.this) == 2
    error_message = "Separate VMs may use the same additional disk interface."
  }
}

run "invalid_disk_discard" {
  command = plan

  variables {
    vms = {
      demo = { cloud_init = false, disk_discard = "off" }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_extra_disk_discard" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init = false
        disks      = [{ interface = "scsi1", size = 10, discard = "off" }]
      }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_boot_disk_slot" {
  command = plan

  variables {
    vms = {
      demo = { cloud_init = false, boot_disk_interface = "sata6" }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_extra_disk_slot" {
  command = plan

  variables {
    vms = {
      demo = {
        cloud_init = false
        disks      = [{ interface = "virtio16", size = 10 }]
      }
    }
  }

  expect_failures = [var.vms]
}
