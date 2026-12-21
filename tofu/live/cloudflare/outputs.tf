output "tunnel_credentials" {
  description = "Tunnel data"
  sensitive   = true
  value = jsonencode({
    AccoundTag   = var.account_id
    TunnelID     = cloudflare_zero_trust_tunnel_cloudflared.homelab.id
    TunnelSecret = cloudflare_zero_trust_tunnel_cloudflared.homelab.tunnel_secret
  })
}
