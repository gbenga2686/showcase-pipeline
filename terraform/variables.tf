# No defaults on the environment-specific variables below (aws_region through
# instance_type) — every value is supplied per-environment by Terragrunt
# (terragrunt/dev/terragrunt.hcl, terragrunt/nonprod/terragrunt.hcl). This module
# is driven exclusively through Terragrunt; there is no terraform.tfvars path.

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
}

variable "project_name" {
  description = "Short name used to prefix/tag resources"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g. dev, nonprod)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for the public/private subnet pair"
  type        = string
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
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
