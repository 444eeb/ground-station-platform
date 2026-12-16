locals {
  project_id  = "gsp-habeeb-dev"
  region      = "us-central1"
  github_repo = "444eeb/ground-station-platform"

  # Immutable numeric IDs (names can be re-registered; IDs cannot).
  github_repository_id = "1472555988"
  github_owner_id      = "269241705"

  # GitHub OIDC `sub` for jobs in the `production` environment (immutable format with
  # numeric IDs). Read from a real run on 16 Dec 2026:
  # repo:444eeb@269241705/ground-station-platform@1472555988:environment:production
  github_production_sub = format(
    "repo:%s@%s/%s@%s:environment:production",
    split("/", local.github_repo)[0],
    local.github_owner_id,
    split("/", local.github_repo)[1],
    local.github_repository_id,
  )
}
