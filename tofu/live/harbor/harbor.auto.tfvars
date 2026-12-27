proxy_cache_projects = {
  "dockerhub" = {
    upstream_url  = "https://hub.docker.com"
    provider_name = "docker-hub"
  }
  "k8s" = {
    upstream_url  = "https://registry.k8s.io"
    provider_name = "docker-registry"
  }
  "gcr" = {
    upstream_url  = "https://gcr.io"
    provider_name = "docker-registry"
  }
  "ghcr" = {
    upstream_url  = "https://ghcr.io"
    provider_name = "github"
  }
  "quay" = {
    upstream_url  = "https://quay.io"
    provider_name = "docker-registry"
  }
  "talos" = {
    upstream_url  = "https://factory.talos.dev"
    provider_name = "docker-registry"
  }
}

projects = {
  "local" = {
    public = false
  }
}

robot_accounts = {
  "system_ro" = {
    description = "Read-only pull access for all projects"
    duration    = -1
    level       = "system"
    permissions = [
      {
        kind      = "project"
        namespace = "*"
        access = [
          { resource = "repository", action = "pull" },
          { resource = "artifact", action = "read" },
        ]
      }
    ]
  }
  "local_rw" = {
    description = "Read-write access to local project"
    duration    = -1
    level       = "project"
    permissions = [
      {
        kind      = "project"
        namespace = "local"
        access = [
          { resource = "repository", action = "pull" },
          { resource = "repository", action = "push" },
        ]
      }
    ]
  }
}
