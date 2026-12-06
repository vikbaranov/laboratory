locals {
  os_types = ["alpine", "archlinux", "centos", "debian", "devuan", "fedora", "gentoo", "nixos", "opensuse", "ubuntu", "unmanaged"]
}

resource "proxmox_virtual_environment_container" "this" {
  for_each    = var.containers
  description = var.description

  node_name = var.node_name
  vm_id     = each.value.vm_id

  unprivileged = true

  started       = each.value.started
  start_on_boot = each.value.on_boot

  tags = sort(tolist(setunion(var.tags, each.value.tags)))

  cpu {
    cores = each.value.cpu_cores
  }

  memory {
    dedicated = each.value.memory
    swap      = each.value.swap
  }

  features {
    nesting = each.value.nesting
  }

  initialization {
    hostname = each.key

    ip_config {
      ipv4 {
        address = each.value.ipv4_address
        gateway = each.value.ipv4_address == "dhcp" ? null : each.value.ipv4_gateway
      }
    }

    user_account {
      keys = var.ssh_keys
    }
  }

  network_interface {
    name   = "eth0"
    bridge = var.network_bridge
  }

  disk {
    datastore_id = var.disk_datastore_id
    size         = each.value.disk_size
  }

  operating_system {
    template_file_id = coalesce(each.value.template_file_id, var.template_file_id)
    type             = coalesce(each.value.os_type, var.os_type)
  }

  lifecycle {
    # Changing the template forces replacement; a newer template must not rebuild running containers.
    ignore_changes = [operating_system[0].template_file_id]

    precondition {
      condition     = contains(local.os_types, coalesce(each.value.os_type, var.os_type))
      error_message = "os_type must be one of: ${join(", ", local.os_types)}."
    }
  }
}
