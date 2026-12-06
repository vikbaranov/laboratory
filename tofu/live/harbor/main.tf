resource "harbor_registry" "proxy" {
  for_each = var.proxy_cache_projects

  name          = each.key
  provider_name = each.value.provider_name
  endpoint_url  = each.value.upstream_url
}

resource "harbor_project" "proxy" {
  for_each = var.proxy_cache_projects

  name        = each.key
  registry_id = harbor_registry.proxy[each.key].registry_id
  public      = true
}

resource "harbor_project" "this" {
  for_each = var.projects

  name                   = each.key
  public                 = each.value.public
  vulnerability_scanning = each.value.vulnerability_scanning
  storage_quota          = each.value.storage_quota
}

resource "harbor_robot_account" "this" {
  for_each = var.robot_accounts

  name        = each.key
  description = each.value.description
  duration    = each.value.duration
  level       = each.value.level

  dynamic "permissions" {
    for_each = each.value.permissions

    content {
      kind      = permissions.value.kind
      namespace = permissions.value.namespace

      dynamic "access" {
        for_each = permissions.value.access

        content {
          resource = access.value.resource
          action   = access.value.action
        }
      }
    }
  }
  depends_on = [harbor_project.this]
}

resource "harbor_config_auth" "oidc" {
  auth_mode                     = "oidc_auth"
  primary_auth_mode             = false
  oidc_name                     = "Authentik"
  oidc_endpoint                 = var.oidc_endpoint
  oidc_client_id                = var.oidc_client_id
  oidc_client_secret_wo         = var.oidc_client_secret
  oidc_client_secret_wo_version = "1"
  oidc_scope                    = "openid,profile,email,offline_access"
  oidc_verify_cert              = true
  oidc_auto_onboard             = true
  oidc_logout                   = true
  oidc_user_claim               = "preferred_username"
  oidc_admin_group              = "harbor-admins"
  oidc_group_filter             = "^harbor-"
  oidc_groups_claim             = "groups"
}