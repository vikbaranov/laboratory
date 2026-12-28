vms = {
  p-talos-01 = {
    vm_id          = 100
    cpu_cores      = 4
    memory         = 10240
    boot_disk_size = 32
    additional_disks = [
      { interface = "scsi1", size = 300, iothread = true },
    ]
  }
}
