resource "google_artifact_registry_repository" "app" {
  location      = local.region
  repository_id = "ground-station"
  format        = "DOCKER"
  description   = "Ground Station API container images"

  docker_config {
    immutable_tags = true # a tag (e.g. a git SHA) can never be overwritten with a different image
  }

  # Stay under the 0.5 GB free storage: keep the 3 newest images, delete anything older than 1 day.
  cleanup_policy_dry_run = false

  cleanup_policies {
    id     = "keep-3-newest"
    action = "KEEP"
    most_recent_versions {
      keep_count = 3
    }
  }

  cleanup_policies {
    id     = "delete-old"
    action = "DELETE"
    condition {
      tag_state  = "ANY"
      older_than = "86400s"
    }
  }

  depends_on = [google_project_service.enabled]
}

output "image_repo" {
  value = "${local.region}-docker.pkg.dev/${local.project_id}/${google_artifact_registry_repository.app.repository_id}"
}
