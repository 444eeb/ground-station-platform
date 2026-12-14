# APIs this project needs. Enabling an API is free; usage is what costs.
resource "google_project_service" "enabled" {
  for_each = toset([
    "cloudresourcemanager.googleapis.com", # lets Terraform manage project IAM
    "iam.googleapis.com",                  # service accounts + Workload Identity pools
    "iamcredentials.googleapis.com",       # short-lived tokens for CI (no keys)
    "sts.googleapis.com",                  # swaps GitHub's OIDC token for a Google token
    "artifactregistry.googleapis.com",     # container images
    "run.googleapis.com",                  # Cloud Run (serverless containers)
  ])

  service            = each.value
  disable_on_destroy = false # don't switch APIs off on destroy (can break other things)
}
