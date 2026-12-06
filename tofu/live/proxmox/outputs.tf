output "talos_masters" {
  description = "Talos VMs keyed by name."
  value       = module.talos_masters.vms
}
output "containers" {
  description = "Created LXC containers by name."
  value       = module.lxc_containers.containers

}
