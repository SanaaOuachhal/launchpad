terraform {
  required_version = ">= 1.6.0"

  # Partial backend. Copy backend.hcl.example to backend.hcl (gitignored via
  # the example workflow, not committed with a real bucket) and run:
  #   terraform init -backend-config=backend.hcl
  # CI and `make tf-validate` pass -backend=false so no bucket is required.
  backend "gcs" {}

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }
}
