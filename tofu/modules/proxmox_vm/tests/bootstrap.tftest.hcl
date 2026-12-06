mock_provider "proxmox" {
  mock_resource "proxmox_virtual_environment_file" {
    defaults = {
      id = "local:snippets/mock.yaml"
    }
  }
}

variables {
  node_name   = "test-node"
  clone_vm_id = 9000
}

run "safe_defaults" {
  command = plan

  variables {
    vms = {
      demo  = {}
      plain = { cloud_init = false }
    }
  }

  assert {
    condition = (
      proxmox_virtual_environment_vm.this["demo"].started == null &&
      !proxmox_virtual_environment_vm.this["demo"].on_boot &&
      !proxmox_virtual_environment_vm.this["demo"].agent[0].enabled &&
      !proxmox_virtual_environment_vm.this["plain"].agent[0].enabled
    )
    error_message = "Host-boot startup and the guest agent should both be opt-in."
  }

  assert {
    condition = (
      length(proxmox_virtual_environment_vm.this["plain"].initialization) == 0 &&
      join(",", keys(proxmox_virtual_environment_file.user_data)) == "demo" &&
      join(",", keys(proxmox_virtual_environment_file.meta_data)) == "demo" &&
      proxmox_virtual_environment_file.user_data["demo"].source_raw[0].file_name == "tf-demo-user-data.yaml" &&
      proxmox_virtual_environment_file.meta_data["demo"].source_raw[0].file_name == "tf-demo-meta-data.yaml"
    )
    error_message = "Only cloud-init VMs should have snippets, with predictable file names."
  }

  assert {
    condition = (
      join(",", keys(output.vms)) == "demo,plain" &&
      output.vms["demo"].node_name == "test-node"
    )
    error_message = "The VM output should remain keyed by VM name and include its node."
  }

  assert {
    condition = alltrue([
      for config in [yamldecode(proxmox_virtual_environment_file.user_data["demo"].source_raw[0].data)] :
      !can(config.users[1].groups) && !can(config.users[1].sudo)
    ])
    error_message = "The custom user should not get sudo by default."
  }
}

run "explicit_boot_and_admin" {
  command = plan

  variables {
    ci_passwordless_sudo = true
    vms = {
      demo = { started = false, on_boot = true }
    }
  }

  assert {
    condition = (
      !proxmox_virtual_environment_vm.this["demo"].started &&
      proxmox_virtual_environment_vm.this["demo"].on_boot
    )
    error_message = "A stopped VM can still opt in to starting when its Proxmox host boots."
  }

  assert {
    condition = alltrue([
      for config in [yamldecode(proxmox_virtual_environment_file.user_data["demo"].source_raw[0].data)] :
      contains(config.users[1].groups, "sudo") && config.users[1].sudo == "ALL=(ALL) NOPASSWD:ALL"
    ])
    error_message = "Explicit opt-in should give the custom user passwordless sudo."
  }
}

run "agent_variants" {
  command = plan

  variables {
    base_packages = ["curl"]
    vms = {
      disabled = { guest_agent = "disabled" }
      prebaked = { guest_agent = "preinstalled" }
      plain    = { guest_agent = "preinstalled", cloud_init = false }
    }
  }

  assert {
    condition = (
      !proxmox_virtual_environment_vm.this["disabled"].agent[0].enabled &&
      proxmox_virtual_environment_vm.this["prebaked"].agent[0].enabled &&
      proxmox_virtual_environment_vm.this["plain"].agent[0].enabled &&
      length(proxmox_virtual_environment_vm.this["plain"].initialization) == 0 &&
      join(",", keys(proxmox_virtual_environment_file.user_data)) == "disabled,prebaked"
    )
    error_message = "Preinstalled agents should be enabled in Proxmox, even without cloud-init."
  }

  assert {
    condition = alltrue([
      for name in ["disabled", "prebaked"] :
      join(",", yamldecode(proxmox_virtual_environment_file.user_data[name].source_raw[0].data).packages) == "curl" &&
      !can(yamldecode(proxmox_virtual_environment_file.user_data[name].source_raw[0].data).runcmd)
    ])
    error_message = "Skipping automatic agent setup should keep ordinary caller packages."
  }
}

run "cloud_init_guest_agent" {
  command = plan

  variables {
    base_packages = ["curl", "qemu-guest-agent"]
    vms = {
      demo = { guest_agent = "cloud_init" }
    }
  }

  assert {
    condition     = proxmox_virtual_environment_vm.this["demo"].agent[0].enabled
    error_message = "Cloud-init agent mode should enable the agent in Proxmox."
  }

  assert {
    condition = alltrue([
      for config in [yamldecode(proxmox_virtual_environment_file.user_data["demo"].source_raw[0].data)] :
      join(",", config.packages) == "qemu-guest-agent,curl" &&
      config.package_update &&
      join(",", config.runcmd) == "systemctl enable qemu-guest-agent,systemctl start qemu-guest-agent"
    ])
    error_message = "Cloud-init should install the agent once, retain base packages, and enable and start the service."
  }
}

run "guest_agent_requires_cloud_init" {
  command = plan

  variables {
    vms = {
      demo = { guest_agent = "cloud_init", cloud_init = false }
    }
  }

  expect_failures = [var.vms]
}

run "invalid_guest_agent_mode" {
  command = plan

  variables {
    vms = {
      demo = { guest_agent = "automatic" }
    }
  }

  expect_failures = [var.vms]
}

run "no_packages" {
  command = plan

  variables {
    vms = {
      demo = {}
    }
  }

  assert {
    condition = alltrue([
      for config in [yamldecode(proxmox_virtual_environment_file.user_data["demo"].source_raw[0].data)] :
      !can(config.packages) && !can(config.package_update) && !can(config.runcmd)
    ])
    error_message = "An empty package list should not refresh package indexes or start the agent."
  }
}

run "reserved_cloud_init_fallback" {
  command = plan

  variables {
    vms = {
      demo = { boot_disk_interface = "ide2" }
    }
  }

  expect_failures = [var.vms]
}

run "reserved_cloud_init_extra_slot" {
  command = plan

  variables {
    vms = {
      demo = {
        disks = [{ interface = "ide2", size = 10 }]
      }
    }
  }

  expect_failures = [var.vms]
}

run "ide2_without_cloud_init" {
  command = plan

  variables {
    vms = {
      demo = {
        boot_disk_interface = "ide2"
        cloud_init          = false
      }
    }
  }

  assert {
    condition = (
      proxmox_virtual_environment_vm.this["demo"].disk[0].interface == "ide2" &&
      length(proxmox_virtual_environment_vm.this["demo"].initialization) == 0
    )
    error_message = "A VM can use ide2 for boot when module-managed cloud-init is disabled."
  }
}
