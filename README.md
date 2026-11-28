# showcase-pipeline — Terraform AWS infra

A simple, one-resource-per-file Terraform stack provisioning a VPC with a public and
private subnet, a NAT gateway, a security group, an EC2 instance, and an S3 bucket —
wired up through Terragrunt for remote state.

## Layout

```
terraform/
├── versions.tf               # terraform + provider version constraints
├── provider.tf                # aws provider + default tags
├── variables.tf                # all input variables
├── outputs.tf                  # all outputs
├── vpc.tf                      # aws_vpc
├── internet_gateway.tf        # aws_internet_gateway
├── public_subnet.tf            # aws_subnet (public)
├── private_subnet.tf          # aws_subnet (private)
├── nat_gateway.tf               # aws_eip + aws_nat_gateway
├── route_table_public.tf      # public route table + association
├── route_table_private.tf    # private route table + association
├── security_group.tf           # aws_security_group for the EC2 instance
├── ec2.tf                       # aws_instance + latest Amazon Linux 2023 AMI lookup
├── s3.tf                        # aws_s3_bucket + versioning + encryption + public access block
├── terraform.tfvars.example   # copy to terraform.tfvars and fill in
└── terragrunt.hcl              # remote state config (generates backend.tf)
```

## Remote state

`terragrunt.hcl` configures an S3 backend with **native S3 state locking**
(`use_lockfile = true`, Terraform ≥ 1.10) — no DynamoDB lock table needed.

**One-time setup** — the state bucket must exist before Terraform can write to it:

```bash
cd terraform
terragrunt backend bootstrap
```

This creates the bucket (named `showcase-pipeline-tfstate-<your-account-id>`) with
versioning, encryption, and public access blocked, applied automatically by Terragrunt.

## Usage

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars — set ssh_allowed_cidr to YOUR IP/32, never 0.0.0.0/0

terragrunt init
terragrunt plan
terragrunt apply
```

Everything runs through `terragrunt`, not raw `terraform` — Terragrunt generates
`backend.tf` on every run, so it should never be hand-edited or committed.

## Notes / next steps

- Single AZ, single NAT gateway — intentionally simple. For production HA, duplicate
  the subnet/NAT/route-table trio per AZ.
- The EC2 instance sits in the public subnet (the "web tier" of the classic
  public/private pattern). The private subnet is routed and ready for a backend
  resource (e.g. RDS) with no public IP.
- `ssh_allowed_cidr` has no default on purpose — you must set it explicitly.
