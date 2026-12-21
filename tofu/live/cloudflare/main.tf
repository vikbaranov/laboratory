locals {
  tunnel_cname = "${cloudflare_zero_trust_tunnel_cloudflared.homelab.id}.cfargotunnel.com"

  # Tunnel records become proxied CNAMEs to the tunnel; proxied records must use automatic TTL (1).
  records = {
    for name, r in var.records : name => {
      comment = r.comment
      content = r.tunnel ? local.tunnel_cname : r.content
      type    = r.tunnel ? "CNAME" : r.type
      proxied = r.tunnel || r.proxied
      ttl     = r.tunnel || r.proxied ? 1 : r.ttl
    }
  }
}

resource "random_bytes" "tunnel_secret" {
  length = 32
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "homelab" {
  name          = "homelab"
  account_id    = var.account_id
  tunnel_secret = random_bytes.tunnel_secret.base64
  config_src    = "local"
}

resource "cloudflare_dns_record" "this" {
  for_each = local.records

  name    = each.key
  zone_id = var.zone_id
  comment = each.value.comment
  content = each.value.content
  proxied = each.value.proxied
  ttl     = each.value.ttl
  type    = each.value.type
}

resource "cloudflare_zone_setting" "this" {
  for_each   = var.zone_settings
  zone_id    = var.zone_id
  setting_id = each.key
  value      = each.value
}
