include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../terraform"
}

inputs = {
  aws_region   = include.root.locals.aws_region
  project_name = include.root.locals.project_name
  environment  = "dev"

  vpc_cidr            = "10.0.0.0/16"
  availability_zone   = "eu-west-2a"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.2.0/24"

  instance_type = "t3.micro"
  key_pair_name = null

  # REQUIRED — replace with your own IP in CIDR form, e.g. "203.0.113.25/32".
  # Never leave this as 0.0.0.0/0.
  ssh_allowed_cidr = "203.0.113.25/32"
}
