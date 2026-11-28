terraform {
  required_version = ">= 1.10.0" # use_lockfile (verrou S3 natif) requiert 1.10+

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}
