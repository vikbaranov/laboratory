variable "state_passphrase" {
  description = "The passphrase to encrypt state file."
  type        = string
  nullable    = false
  sensitive   = true
}

variable "zone_id" {
  description = "Cloudflare zone id."
  type        = string
}

variable "account_id" {
  description = "Cloudflare account id."
  type        = string
}

variable "records" {
  description = "DNS records for creation"
  type = map(object({
    content = optional(string)
    type    = optional(string)
    ttl     = optional(number, 60)
    proxied = optional(bool, false)
    comment = optional(string)
    tunnel  = optional(bool, false)
  }))
}

variable "zone_settings" {
  description = "Cloudflare zone settings."

  type = object({
    ssl                      = optional(string, "strict")
    always_use_https         = optional(string, "on")
    min_tls_version          = optional(string, "1.2")
    tls_1_3                  = optional(string, "on")
    automatic_https_rewrites = optional(string, "on")
    http3                    = optional(string, "on")
    websockets               = optional(string, "on")
    ipv6                     = optional(string, "on")
    browser_cache_ttl        = optional(number, 0)
    rocket_loader            = optional(string, "off")
  })

  default  = {}
  nullable = false
}
