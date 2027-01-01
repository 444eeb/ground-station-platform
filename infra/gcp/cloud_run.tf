# Public HTTPS service for the Ground Station API.
# Terraform owns the configuration; CI/CD owns which image is running.
resource "google_cloud_run_v2_service" "api" {
  name                = "ground-station-api"
  location            = local.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false # lab project: teardown must work

  template {
    service_account = google_service_account.runtime.email
    timeout         = "30s"

    scaling {
      min_instance_count = 0 # scale to zero: no cost when idle
      max_instance_count = 1 # cost cap: the URL is public
    }

    containers {
      # Google's sample image, until the CD workflow deploys the real one.
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
        cpu_idle          = true # request-based billing (free tier)
        startup_cpu_boost = false
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image, # set by CD
      client,                          # set by gcloud on deploy
      client_version,
    ]
  }

  depends_on = [google_project_service.enabled]
}

# Anyone may call the API (public demo, read-only, no user data).
resource "google_cloud_run_v2_service_iam_member" "public_invoker" {
  project  = google_cloud_run_v2_service.api.project
  location = google_cloud_run_v2_service.api.location
  name     = google_cloud_run_v2_service.api.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# Deployer may update THIS service only (not project-wide).
resource "google_cloud_run_v2_service_iam_member" "deployer_run" {
  project  = google_cloud_run_v2_service.api.project
  location = google_cloud_run_v2_service.api.location
  name     = google_cloud_run_v2_service.api.name
  role     = "roles/run.developer"
  member   = "serviceAccount:${google_service_account.deployer.email}"
}

# Deployer may run the service as gsp-runtime, and as no other account.
resource "google_service_account_iam_member" "deployer_act_as_runtime" {
  service_account_id = google_service_account.runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.deployer.email}"
}

output "service_url" {
  value = google_cloud_run_v2_service.api.uri
}
