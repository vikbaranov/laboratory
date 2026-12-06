output "tunnel_credentials" {
  description = "Tunnel data"
  sensitive   = true
  value = jsonencode({
    AccoundTag   = var.account_id
    TunnelID     = cloudflare_zero_trust_tunnel_cloudflared.lab.id
    TunnelSecret = cloudflare_zero_trust_tunnel_cloudflared.lab.tunnel_secret
  })
}
