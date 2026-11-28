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
  environment  = "nonprod"

  vpc_cidr            = "10.1.0.0/16"
  availability_zone   = "eu-west-2b"
  public_subnet_cidr  = "10.1.1.0/24"
  private_subnet_cidr = "10.1.2.0/24"

  instance_type = "t3.small"
  key_pair_name = null

  ssh_allowed_cidr = "0.0.0.0/0" # TODO: open to the world for now — lock this back down before any real use
}
