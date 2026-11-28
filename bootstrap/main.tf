# Bootstrap du backend Terraform pour AWS Academy Learner Lab.
#
# Contrainte du lab : une SCP refuse s3:GetBucketObjectLockConfiguration. Or le
# fournisseur AWS appelle cette API à chaque lecture d'une ressource "aws_s3_bucket"
# (toutes versions 4.x, 5.x, 6.x) et échoue. Solution retenue :
#   1. le bucket est CRÉÉ par scripts/create-state-bucket.sh (AWS CLI) ;
#   2. Terraform le LIT via la source de données "aws_s3_bucket" (n'appelle pas
#      l'API refusée) et GÈRE toute sa configuration de sécurité ci-dessous.
# Le lab interdit aussi la création de rôles IAM et d'OIDC : aucun n'est créé ici.

data "aws_caller_identity" "current" {}

locals {
  # L'ID de compte rend le nom unique au niveau mondial.
  state_bucket = "${var.project_name}-tfstate-${data.aws_caller_identity.current.account_id}"
}

data "aws_s3_bucket" "state" {
  bucket = local.state_bucket
}

# Ancienne version de ce fichier : le bucket était une ressource. Ce bloc retire
# l'entrée de l'état SANS supprimer le bucket dans AWS.
removed {
  from = aws_s3_bucket.state

  lifecycle {
    destroy = false
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = data.aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = data.aws_s3_bucket.state.id
  rule {
    object_ownership = "BucketOwnerEnforced" # ACL désactivées
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = data.aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = data.aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms" # clé gérée par AWS (aws/s3), sans coût de clé dédiée
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = data.aws_s3_bucket.state.id

  rule {
    id     = "keep-90-days-of-history"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }

  depends_on = [aws_s3_bucket_versioning.state]
}

data "aws_iam_policy_document" "state_bucket" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [data.aws_s3_bucket.state.arn, "${data.aws_s3_bucket.state.arn}/*"]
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

resource "aws_s3_bucket_policy" "state" {
  bucket     = data.aws_s3_bucket.state.id
  policy     = data.aws_iam_policy_document.state_bucket.json
  depends_on = [aws_s3_bucket_public_access_block.state]
}
