#!/usr/bin/env bash
# Crée le bucket S3 d'état Terraform s'il n'existe pas encore (idempotent).
# Nécessaire en Learner Lab : Terraform ne peut pas créer de ressource aws_s3_bucket
# (SCP refusant s3:GetBucketObjectLockConfiguration). La configuration de sécurité
# (versioning, chiffrement, blocage public, HTTPS) est ensuite appliquée par bootstrap/.
#
# Usage : scripts/create-state-bucket.sh [project_name] [region]
set -euo pipefail

PROJECT="${1:-cloud5}"
REGION="${2:-us-east-1}"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="${PROJECT}-tfstate-${ACCOUNT_ID}"

if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Le bucket $BUCKET existe déjà dans ce compte : rien à créer."
else
  echo "Création du bucket $BUCKET dans $REGION..."
  if [ "$REGION" = "us-east-1" ]; then
    # us-east-1 n'accepte pas de LocationConstraint.
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
  fi
  # Blocage public immédiat, avant même l'application du bootstrap.
  aws s3api put-public-access-block --bucket "$BUCKET" \
    --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  echo "Bucket créé."
fi

echo "Étape suivante : cd bootstrap && terraform init && terraform apply"
