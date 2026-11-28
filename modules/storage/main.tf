# Bucket S3 applicatif (app/, logs/, backups/).
# Learner Lab : bucket cree/supprime par l'AWS CLI (terraform_data + script),
# puis lu par la data source ; toute la securite reste geree par Terraform.

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  bucket_name = "${var.name_prefix}-${var.bucket_suffix}-${data.aws_caller_identity.current.account_id}"
  script      = "${path.module}/scripts/s3-bucket.sh"
}

resource "terraform_data" "bucket" {
  input = {
    bucket        = local.bucket_name
    region        = data.aws_region.current.name
    force_destroy = var.force_destroy
    script        = local.script
  }

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = "bash '${self.input.script}' create '${self.input.bucket}' '${self.input.region}'"
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["bash", "-c"]
    command     = "bash '${self.input.script}' delete '${self.input.bucket}' '${self.input.region}' '${self.input.force_destroy}'"
  }
}

data "aws_s3_bucket" "this" {
  bucket     = terraform_data.bucket.output.bucket
  depends_on = [terraform_data.bucket]
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = data.aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = data.aws_s3_bucket.this.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = data.aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = data.aws_s3_bucket.this.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = data.aws_s3_bucket.this.id

  rule {
    id     = "expire-logs"
    status = "Enabled"
    filter {
      prefix = "logs/"
    }
    expiration {
      days = var.logs_expiration_days
    }
  }

  rule {
    id     = "backups-to-ia"
    status = "Enabled"
    filter {
      prefix = "backups/"
    }
    transition {
      days          = var.transition_to_ia_days
      storage_class = "STANDARD_IA"
    }
  }

  rule {
    id     = "cleanup-old-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_expiration_days
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

data "aws_iam_policy_document" "bucket" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      data.aws_s3_bucket.this.arn,
      "${data.aws_s3_bucket.this.arn}/*",
    ]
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

resource "aws_s3_bucket_policy" "this" {
  bucket     = data.aws_s3_bucket.this.id
  policy     = data.aws_iam_policy_document.bucket.json
  depends_on = [aws_s3_bucket_public_access_block.this]
}
