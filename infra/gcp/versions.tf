terraform {
  required_version = ">= 1.17.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }

  backend "gcs" {
    bucket = "gsp-habeeb-dev-tfstate"
    prefix = "gcp"
  }
}

provider "google" {
  project = local.project_id
  region  = local.region
}
