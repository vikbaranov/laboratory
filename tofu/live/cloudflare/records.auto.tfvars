records = {
  "immich.boollab.dev" = {
    tunnel = true
  }
  "auth.boollab.dev" = {
    tunnel = true
  }
  "paperless.boollab.dev" = {
    tunnel = true
  }
  "*.apps.boollab.dev" = {
    type    = "A"
    content = "192.168.100.24"
    comment = "Kubernetes ingress node"
  }
  "bao.boollab.dev" = {
    type    = "A"
    content = "192.168.100.8"
    comment = "Openbao"
  }
  "harbor.boollab.dev" = {
    type    = "A"
    content = "192.168.100.7"
    comment = "Harbor container registry"
  }
  "pve-01.boollab.dev" = {
    type    = "A"
    content = "192.168.100.4"
    comment = "ProxmoxVE server"
  }
  "edge.boollab.dev" = {
    type    = "A"
    content = "176.123.163.162"
    comment = "Hiddify pull base hots"
  }
}
