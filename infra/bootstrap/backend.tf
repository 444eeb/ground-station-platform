terraform {
  backend "gcs" {
    bucket = "gsp-habeeb-dev-tfstate"
    prefix = "bootstrap" # state goes to gs://gsp-habeeb-dev-tfstate/bootstrap/default.tfstate
  }
}
