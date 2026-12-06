terraform {
  required_version = "~> 1.10"

  required_providers {
    harbor = {
      source  = "goharbor/harbor"
      version = "3.12.5"
    }
  }
}
