# Root Terragrunt config. Shared by every environment under this folder via `include`.
# Holds only what's common: the remote-state backend. Everything environment-specific
# lives in each env's own terragrunt.hcl (dev/, nonprod/).

locals {
  aws_region   = "eu-west-2"
  project_name = "showcase-pipeline"
}

# S3 backend with native S3 state locking (Terraform >= 1.10, use_lockfile) — no
# DynamoDB table needed. One bucket, one state file per environment via
# path_relative_to_include() (resolves to "dev" or "nonprod").
#
# First-time setup: run `terragrunt backend bootstrap` from an env folder (e.g.
# terragrunt/dev) once — Terragrunt creates the bucket with versioning + encryption +
# public access block applied automatically.
remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = "${local.project_name}-tfstate-${get_aws_account_id()}"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true
  }
}
