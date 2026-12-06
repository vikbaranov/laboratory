output "vms" {
  description = "Created VMs keyed by name."
  value = {
    for name, vm in proxmox_virtual_environment_vm.this : name => {
      node_name = vm.node_name
      vm_id     = vm.vm_id
      name      = vm.name
    }
  }
}
