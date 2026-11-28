resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "showcase" {
  bucket = "${var.project_name}-${var.environment}-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "${var.project_name}-bucket"
  }
}

resource "aws_s3_bucket_versioning" "showcase" {
  bucket = aws_s3_bucket.showcase.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "showcase" {
  bucket = aws_s3_bucket.showcase.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "showcase" {
  bucket = aws_s3_bucket.showcase.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# AWS/CIS S3.5 control: deny any request to the bucket that isn't over TLS.
data "aws_iam_policy_document" "showcase_tls_only" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.showcase.arn, "${aws_s3_bucket.showcase.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "showcase_tls_only" {
  bucket = aws_s3_bucket.showcase.id
  policy = data.aws_iam_policy_document.showcase_tls_only.json
}
