# Holds Terraform state for this project. us-central1 = inside the Cloud Storage free tier.
resource "google_storage_bucket" "tfstate" {
  name          = "gsp-habeeb-dev-tfstate"
  location      = "US-CENTRAL1"
  storage_class = "STANDARD"

  uniform_bucket_level_access = true       # IAM only, no per-object ACLs
  public_access_prevention    = "enforced" # can never be made public
  force_destroy               = false      # refuse to delete while it holds files

  versioning {
    enabled = true # keeps old state versions so a bad apply can be rolled back
  }

  lifecycle_rule {
    condition {
      num_newer_versions = 5
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete" # keep only the 5 most recent old versions
    }
  }

  labels = {
    purpose = "terraform-state"
  }

  lifecycle {
    prevent_destroy = true # Terraform will refuse to destroy this by mistake
  }
}

output "tfstate_bucket" {
  value = google_storage_bucket.tfstate.name
}
