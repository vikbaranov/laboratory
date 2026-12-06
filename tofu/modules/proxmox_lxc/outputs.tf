output "containers" {
  description = "Created containers keyed by name."
  value = {
    for key, value in proxmox_virtual_environment_container.this : key => {
      node_name    = value.node_name
      container_id = value.vm_id
    }
  }
}
