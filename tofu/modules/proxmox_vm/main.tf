locals {
  cloud_init_vms = { for name, vm in var.vms : name => vm if vm.cloud_init }
}

resource "proxmox_virtual_environment_file" "user_data" {
  for_each = local.cloud_init_vms

  content_type = "snippets"
  datastore_id = var.snippets_datastore_id
  node_name    = var.node_name

  source_raw {
    data = templatefile("${path.module}/cloud-init/user-data.yaml.tftpl", {
      username            = var.ci_username
      ssh_keys            = var.ci_ssh_keys
      passwordless_sudo   = var.ci_passwordless_sudo
      install_guest_agent = each.value.guest_agent == "cloud_init"
      packages            = distinct(concat(each.value.guest_agent == "cloud_init" ? ["qemu-guest-agent"] : [], var.base_packages))
    })
    file_name = "tf-${each.key}-user-data.yaml"
  }
}

resource "proxmox_virtual_environment_file" "meta_data" {
  for_each = local.cloud_init_vms

  content_type = "snippets"
  datastore_id = var.snippets_datastore_id
  node_name    = var.node_name

  source_raw {
    data      = <<-EOT
    #cloud-config
    instance-id: ${each.key}
    local-hostname: ${each.key}
    EOT
    file_name = "tf-${each.key}-meta-data.yaml"
  }
}

resource "proxmox_virtual_environment_vm" "this" {
  for_each = var.vms

  name        = each.key
  vm_id       = each.value.vm_id
  description = var.description
  node_name   = var.node_name

  started       = each.value.started
  on_boot       = each.value.on_boot
  scsi_hardware = each.value.scsi_hardware
  machine       = each.value.machine
  boot_order    = each.value.boot_order

  tags = sort(tolist(setunion(var.tags, each.value.tags)))

  agent {
    enabled = each.value.guest_agent != "disabled"
  }

  dynamic "clone" {
    for_each = var.clone_vm_id != null ? [1] : []

    content {
      vm_id        = var.clone_vm_id
      full         = true
      datastore_id = var.disk_datastore_id
    }
  }

  dynamic "cdrom" {
    for_each = each.value.cdrom_file_id != null ? [1] : []

    content {
      interface = "ide3"
      file_id   = each.value.cdrom_file_id
    }
  }

  cpu {
    cores = each.value.cpu_cores
    type  = each.value.cpu_type
  }

  memory {
    dedicated = each.value.memory
  }

  disk {
    interface    = each.value.boot_disk_interface
    size         = each.value.disk_size
    datastore_id = var.disk_datastore_id
    discard      = each.value.disk_discard
    iothread     = each.value.boot_disk_iothread
    ssd          = each.value.disk_ssd
  }

  dynamic "disk" {
    for_each = { for d in each.value.disks : d.interface => d }

    content {
      interface    = disk.value.interface
      size         = disk.value.size
      datastore_id = coalesce(disk.value.datastore_id, var.disk_datastore_id)
      discard      = coalesce(disk.value.discard, each.value.disk_discard)
      iothread     = disk.value.iothread
      ssd          = coalesce(disk.value.ssd, each.value.disk_ssd)
    }
  }

  dynamic "initialization" {
    for_each = each.value.cloud_init ? [1] : []

    content {
      datastore_id = var.cloud_init_datastore_id

      ip_config {
        ipv4 {
          address = each.value.ipv4_address
          gateway = each.value.ipv4_address == "dhcp" ? null : each.value.ipv4_gateway
        }
      }

      user_data_file_id = proxmox_virtual_environment_file.user_data[each.key].id
      meta_data_file_id = proxmox_virtual_environment_file.meta_data[each.key].id
    }
  }

  network_device {
    bridge      = var.network_bridge
    model       = each.value.network_model
    mac_address = each.value.mac_address
  }

  operating_system {
    type = each.value.operating_system_type
  }

  lifecycle {
    # prevent_destroy = true
    ignore_changes = [
      clone,
      initialization,
    ]
  }
}
