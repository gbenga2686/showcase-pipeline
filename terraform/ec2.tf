data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name = "name"
    # Pins to the plain base AL2023 image (al2023-ami-2023.<version>-...), excluding
    # variants like al2023-ami-ecs-hvm-* or al2023-ami-minimal-* that also match a
    # looser "al2023-ami-*" pattern.
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "web" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.ec2.id]
  key_name               = var.key_pair_name

  metadata_options {
    http_tokens   = "required" # enforce IMDSv2
    http_endpoint = "enabled"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }

  tags = {
    Name = "${var.project_name}-web"
  }

  lifecycle {
    # ami is ForceNew — without this, a routine apply after AWS publishes a newer
    # AL2023 build would destroy/recreate this instance. Re-roll the AMI deliberately
    # (e.g. terraform taint / remove this block for a one-off apply) instead.
    ignore_changes = [ami]
  }
}
