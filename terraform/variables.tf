variable "aws_region" {
  # When run via Terragrunt (the documented path), this is supplied by
  # terragrunt.hcl's inputs block, which shares a single source of truth with
  # the backend bucket's region/name. The default below only applies to a
  # standalone `terraform apply` run outside terragrunt.
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Short name used to prefix/tag resources"
  type        = string
  default     = "showcase-pipeline"
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone" {
  description = "Availability zone for the public/private subnet pair"
  type        = string
  default     = "eu-west-2a"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.2.0/24"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_pair_name" {
  description = "Name of an existing EC2 key pair for SSH access (leave null for no key pair)"
  type        = string
  default     = null
}

variable "ssh_allowed_cidr" {
  description = "CIDR block allowed to SSH into the EC2 instance. No default on purpose — you must set this explicitly (e.g. your own IP/32) rather than opening SSH to the world."
  type        = string
}
