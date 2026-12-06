output "project_ids" {
  description = "Map of regular project names to their IDs"
  value       = { for k, v in harbor_project.this : k => v.id }
}

output "proxy_project_ids" {
  description = "Map of proxy cache project names to their IDs"
  value       = { for k, v in harbor_project.proxy : k => v.id }
}

output "robot_account_credentials" {
  description = "Robot account credentials (name => {id, name, secret})"
  sensitive   = true
  value = { for k, v in harbor_robot_account.this : k => {
    id     = v.id
    name   = v.full_name
    secret = v.secret
  } }
}
