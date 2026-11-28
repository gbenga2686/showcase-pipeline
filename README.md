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
├── root.hcl                      # ROOT — shared remote_state (S3 backend) config
├── dev/
│   └── terragrunt.hcl            # includes root, sets dev's inputs
└── nonprod/
    └── terragrunt.hcl            # includes root, sets nonprod's inputs
```

There is no `terraform.tfvars` anywhere — every input is set per environment in
`terragrunt/<env>/terragrunt.hcl`'s `inputs` block, which Terragrunt passes straight
to the module at `terraform/`.

## Remote state

The root `terragrunt/root.hcl` configures one S3 bucket shared by both
environments, with **native S3 state locking** (`use_lockfile = true`,
Terraform ≥ 1.10 — no DynamoDB table needed) and a per-environment state key via
`path_relative_to_include()` (resolves to `dev/terraform.tfstate` /
`nonprod/terraform.tfstate`).

Current Terragrunt (1.0.x) no longer auto-creates the backend bucket the way older
versions did — plain `terragrunt plan`/`init` will fail with a "bucket doesn't exist"
error until it's bootstrapped. Rather than remembering a separate one-time step,
every command below passes `--backend-bootstrap`, which checks/creates the bucket
(versioning + encryption + public access block, applied automatically) before running
— idempotent, so it's a no-op once the bucket already exists.

## Usage

```bash
cd terragrunt/dev        # or terragrunt/nonprod
# edit terragrunt.hcl — set ssh_allowed_cidr to YOUR IP/32, never 0.0.0.0/0

terragrunt init  --backend-bootstrap
terragrunt plan  --backend-bootstrap
terragrunt apply --backend-bootstrap
```

To avoid typing the flag every time, export it once per shell session instead:

```bash
export TG_BACKEND_BOOTSTRAP=true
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

## CI (GitHub Actions)

`.github/workflows/terraform-dev.yml` runs on a GitHub-hosted runner, scoped to the
`dev` environment only, triggered on any push that touches `terraform/` or
`terragrunt/`:

- **Any branch other than `main`/`master`** → `terragrunt plan` (read-only, no changes).
- **`main` or `master`** → `terragrunt apply -auto-approve`.

**AWS auth:** OIDC, no long-lived keys. The workflow assumes IAM role
`github-actions-showcase-pipeline` (account `582534602355`) via
`aws-actions/configure-aws-credentials`. That role's trust policy is scoped to
`repo:gbenga2686@68301568/showcase-pipeline@1475443955:*` only — no other repo can
assume it. Its permissions are scoped to `ec2:*` (the module's resources) and `s3:*`
restricted to `showcase-pipeline-*` buckets — not full admin.

Note the trust policy's `sub` match uses GitHub's **immutable numeric IDs**
(`gbenga2686@68301568`, `showcase-pipeline@1475443955`), not just the plain
`owner/repo` names — GitHub now embeds these in the OIDC token's `sub` claim (e.g.
`repo:owner@user_id/repo@repo_id:environment:dev`), so a trust policy written against
the plain names alone won't match and `AssumeRoleWithWebIdentity` will fail with
`Not authorized`. The IDs survive a repo/user rename, so this is also more robust
than name-based matching, not just a workaround.

Both the GitHub OIDC identity provider and the IAM role already exist in the AWS
account, and the `AWS_ROLE_ARN` repo secret is set — the workflow is live.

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
