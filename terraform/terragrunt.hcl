locals {
  aws_region   = "eu-west-2"
  project_name = "showcase-pipeline"
}

# Remote state: S3 backend with native S3 state locking (Terraform >= 1.10, use_lockfile),
# no DynamoDB table needed. Terragrunt generates backend.tf for us (gitignored, regenerated
# on every run) so the .tf files never hardcode backend config.
#
# First-time setup: the target bucket must exist before state can be written to it.
# Run `terragrunt backend bootstrap` once (or pass --backend-bootstrap on your first
# init/plan/apply) to have Terragrunt create the bucket with versioning + encryption +
# public access block applied automatically.
remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = "${local.project_name}-tfstate-${get_aws_account_id()}"
    key          = "${local.project_name}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true
  }
}

# Feed the same locals used for the backend into the terraform variables, so
# aws_region/project_name have a single source of truth when run via terragrunt
# (the apply path this repo documents). The defaults in variables.tf only apply
# to a standalone `terraform apply` run outside terragrunt.
inputs = {
  aws_region   = local.aws_region
  project_name = local.project_name
}
