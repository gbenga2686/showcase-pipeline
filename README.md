# showcase-pipeline — Terraform AWS infra

A simple, one-resource-per-file Terraform module provisioning a VPC with a public and
private subnet, a NAT gateway, a security group, an EC2 instance, and an S3 bucket —
deployed per environment (`dev`, `nonprod`) through Terragrunt.

## Layout

```
terraform/                       # the module — no env-specific values, no tfvars
├── versions.tf                  # terraform + provider version constraints
├── provider.tf                  # aws provider + default tags
├── variables.tf                 # all input variables (no defaults on env-specific ones)
├── outputs.tf                   # all outputs
├── vpc.tf                       # aws_vpc
├── internet_gateway.tf          # aws_internet_gateway
├── public_subnet.tf             # aws_subnet (public)
├── private_subnet.tf            # aws_subnet (private)
├── nat_gateway.tf               # aws_eip + aws_nat_gateway
├── route_table_public.tf        # public route table + association
├── route_table_private.tf       # private route table + association
├── security_group.tf            # aws_security_group for the EC2 instance
├── ec2.tf                       # aws_instance + latest Amazon Linux 2023 AMI lookup
└── s3.tf                        # aws_s3_bucket + versioning + encryption + TLS-only policy

terragrunt/                      # lives outside terraform/ — orchestration only
├── terragrunt.hcl                # ROOT — shared remote_state (S3 backend) config
├── dev/
│   └── terragrunt.hcl            # includes root, sets dev's inputs
└── nonprod/
    └── terragrunt.hcl            # includes root, sets nonprod's inputs
```

There is no `terraform.tfvars` anywhere — every input is set per environment in
`terragrunt/<env>/terragrunt.hcl`'s `inputs` block, which Terragrunt passes straight
to the module at `terraform/`.

## Remote state

The root `terragrunt/terragrunt.hcl` configures one S3 bucket shared by both
environments, with **native S3 state locking** (`use_lockfile = true`,
Terraform ≥ 1.10 — no DynamoDB table needed) and a per-environment state key via
`path_relative_to_include()` (resolves to `dev/terraform.tfstate` /
`nonprod/terraform.tfstate`).

**One-time setup** — the bucket must exist before Terraform can write to it. Run this
once from either env folder:

```bash
cd terragrunt/dev
terragrunt backend bootstrap
```

This creates `showcase-pipeline-tfstate-<your-account-id>` with versioning,
encryption, and public access blocked, applied automatically by Terragrunt. It covers
both environments since they share the one bucket.

## Usage

```bash
cd terragrunt/dev        # or terragrunt/nonprod
# edit terragrunt.hcl — set ssh_allowed_cidr to YOUR IP/32, never 0.0.0.0/0

terragrunt init
terragrunt plan
terragrunt apply
```

Each env's `terragrunt.hcl` sets `terraform { source = "../../terraform" }`, so
Terragrunt copies the module into its own `.terragrunt-cache` and runs there —
`dev` and `nonprod` never share a working directory or state file.

### Overriding environment values

To change an environment's CIDR, instance size, AZ, etc., edit that env's
`terragrunt.hcl` `inputs` block directly — there's no tfvars file to keep in sync.
`aws_region` and `project_name` come from the root config (via `include ... { expose
= true }` + `include.root.locals`), so they only need to change in one place for both
environments.

## Notes / next steps

- Single AZ, single NAT gateway per environment — intentionally simple. For
  production HA, duplicate the subnet/NAT/route-table trio per AZ.
- The EC2 instance sits in the public subnet (the "web tier" of the classic
  public/private pattern). The private subnet is routed and ready for a backend
  resource (e.g. RDS) with no public IP.
- `ssh_allowed_cidr` has no default on purpose — you must set it explicitly in each
  env's `terragrunt.hcl`.
- `dev` and `nonprod` use non-overlapping VPC CIDRs (`10.0.0.0/16` /
  `10.1.0.0/16`) so they could be peered later without renumbering.
