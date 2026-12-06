variable "state_passphrase" {
  description = "The passphrase to encrypt state file."
  type        = string
  nullable    = false
  sensitive   = true
}

variable "proxy_cache_projects" {
  description = "Map of proxy cache projects: project name => upstream registry URL"
  type = map(object({
    upstream_url  = string
    endpoint_name = optional(string)               # defaults to project name
    provider_name = optional(string, "docker-hub") # docker-hub, docker-registry, etc.
  }))
  default = {}
}

variable "projects" {
  description = "Map of regular Harbor projects to create"
  type = map(object({
    public                 = optional(bool, false)
    vulnerability_scanning = optional(bool, true)
    storage_quota          = optional(number, -1)
  }))
  default = {}
}

variable "robot_accounts" {
  description = "Map of robot accounts to create"
  type = map(object({
    description = optional(string, "")
    duration    = optional(number, -1)
    level       = optional(string, "system")
    permissions = list(object({
      kind      = string
      namespace = string
      access = list(object({
        resource = string
        action   = string
      }))
    }))
  }))
  default = {}
}

variable "oidc_endpoint" {
  description = "OIDC provider endpoint"
  type        = string
  nullable    = false
}
variable "oidc_client_id" {
  description = "OIDC provider client_id"
  type        = string
  nullable    = false
  sensitive   = true
}
variable "oidc_client_secret" {
  description = "OIDC provider client_secret"
  type        = string
  nullable    = false
  sensitive   = true
}