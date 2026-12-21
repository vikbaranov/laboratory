locals {
  node_name         = "pve-01"
  talos_iso_file_id = "local:iso/nocloud-amd64.iso"
  # Dynamically resolve image attribute to LXC image id  
  containers = { for k, v in var.containers : k => merge(v, { template_file_id = try(v.image, null) != null ? proxmox_download_file.lxc_images[v.image].id : null }) }
}

resource "proxmox_download_file" "lxc_images" {
  for_each     = var.images
  content_type = "vztmpl"
  datastore_id = "local"
  node_name    = local.node_name
  url          = "http://download.proxmox.com/images/system/${each.value}"
}

module "lxc_containers" {
  source = "../../modules/proxmox_lxc"

  node_name = local.node_name
  tags      = ["terraform", "lxc"]

  containers       = local.containers
  template_file_id = proxmox_download_file.lxc_images[var.default_image].id
  ssh_keys         = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEemqrUGzrLKfFF0Z0jZm1BhvBpvhGWAztfzL4woOFQi macos"]
}

module "talos_masters" {
  source = "../../modules/proxmox_vm"

  node_name = local.node_name
  tags      = ["terraform", "talos"]

  vms = {
    for name, node in var.vms : name => {
      vm_id              = node.vm_id
      cpu_cores          = node.cpu_cores
      cpu_type           = "host"
      memory             = node.memory
      cloud_init         = false
      guest_agent        = "preinstalled"
      boot_disk_iothread = true
      disk_size          = node.boot_disk_size
      disk_ssd           = true
      disks              = node.additional_disks
      cdrom_file_id      = local.talos_iso_file_id
      boot_order         = ["scsi0", "ide3", "net0"]
      on_boot            = true
    }
  }
}
