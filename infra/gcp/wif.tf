# A pool is a container for external identities (here: GitHub Actions runs).
resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "github"
  display_name              = "GitHub Actions"
  description               = "OIDC identities from GitHub Actions"
  depends_on                = [google_project_service.enabled]
}

# The provider trusts GitHub's OIDC issuer, but ONLY for tokens from this exact repo.
resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-actions"
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"                = "assertion.sub"
    "attribute.repository"          = "assertion.repository"
    "attribute.repository_id"       = "assertion.repository_id"
    "attribute.repository_owner_id" = "assertion.repository_owner_id"
    "attribute.ref"                 = "assertion.ref"
  }

  # Gate: any token not from my repo (by immutable ID) is rejected before IAM is even checked.
  attribute_condition = "assertion.repository_id == '${local.github_repository_id}' && assertion.repository_owner_id == '${local.github_owner_id}'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# Only jobs in the `production` environment (needs my approval, runs from main only)
# can impersonate the deployer. PRs, other branches and other jobs get a different
# `sub` (e.g. ...:pull_request) and are denied.
resource "google_service_account_iam_member" "deployer_wif" {
  service_account_id = google_service_account.deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/subject/${local.github_production_sub}"
}

output "wif_provider" {
  value = google_iam_workload_identity_pool_provider.github.name
}
