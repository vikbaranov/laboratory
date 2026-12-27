# Full schema and defaults: tofu/modules/proxmox_lxc/variables.tf (var.containers).
# Module-wide tags "terraform" and "lxc" are added automatically.
images = {
  "debian-13"    = "debian-13-standard_13.6-1_amd64.tar.zst"
  "ubuntu-24.04" = "ubuntu-24.04-standard_24.04-2_amd64.tar.zst"
  "ubuntu-26.10" = "ubuntu-26.10-standard_26.10-1_amd64.tar.zst"
}

containers = {
  p-harbor-01 = {
    vm_id        = 109
    cpu_cores    = 1
    memory       = 512
    swap         = 1024
    disk_size    = 30
    image        = "ubuntu-26.10"
    os_type      = "ubuntu"
    ipv4_address = "192.168.100.7/24"
    ipv4_gateway = "192.168.100.1"
    nesting      = true
    tags         = ["harbor"]
  }

  p-openbao-01 = {
    vm_id        = 110
    cpu_cores    = 1
    memory       = 512
    swap         = 0
    disk_size    = 5
    image        = "ubuntu-26.10"
    os_type      = "ubuntu"
    ipv4_address = "192.168.100.8/24"
    ipv4_gateway = "192.168.100.1"
    nesting      = true
    tags         = ["openbao"]
  }
}
