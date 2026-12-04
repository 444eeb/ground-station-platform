# Identity for GitHub Actions. Used only via Workload Identity Federation (no keys).
resource "google_service_account" "deployer" {
  account_id   = "gsp-deployer"
  display_name = "GitHub Actions deployer"
  description  = "Impersonated by GitHub Actions via WIF. No keys are ever created."
  depends_on   = [google_project_service.enabled]
}

# Identity the app runs as on Cloud Run. Starts with zero roles on purpose.
resource "google_service_account" "runtime" {
  account_id   = "gsp-runtime"
  display_name = "Ground Station API runtime"
  description  = "Cloud Run runtime identity. Least privilege: no roles until needed."
  depends_on   = [google_project_service.enabled]
}

# Deployer may push images to THIS repository only (not project-wide).
resource "google_artifact_registry_repository_iam_member" "deployer_push" {
  project    = local.project_id
  location   = google_artifact_registry_repository.app.location
  repository = google_artifact_registry_repository.app.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.deployer.email}"
}

output "deployer_sa_email" {
  value = google_service_account.deployer.email
}

output "runtime_sa_email" {
  value = google_service_account.runtime.email
}
