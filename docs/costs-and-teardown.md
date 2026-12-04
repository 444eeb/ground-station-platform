# Costs and teardown

## Guardrails
| Cloud | Plan | Protection |
|---|---|---|
| Google Cloud | Free Trial (90 days, never upgraded) | £5 monthly budget, alerts at 25/50/90% actual and 100% forecast, promotional credits excluded |
| AWS | Free plan (no card on account) | Zero-spend budget, Builder ID protected with MFA |

## Currently running (since 4 Dec 2026)

| Resource | Region | Expected cost |
|---|---|---|
| GCS bucket `gsp-habeeb-dev-tfstate` (Terraform state, a few KB) | us-central1 | £0 (free tier) |
| Artifact Registry repo `ground-station` (empty) | us-central1 | £0 (0.5 GB free) |
| 5 enabled APIs, 2 service accounts, WIF pool + provider | global | £0 |

## Teardown checklist

1. `cd infra/gcp && terraform destroy`. Note: the WIF pool ID `github` stays reserved for 30 days after deletion.
2. Bootstrap: remove `prevent_destroy`, delete `backend.tf`, run `terraform init -migrate-state` to bring state back to local, empty the bucket including old versions, then `terraform destroy`.
3. Check in the Console that nothing is left and the budget shows £0.
