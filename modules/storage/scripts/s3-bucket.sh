#!/usr/bin/env bash
# Cree ou supprime un bucket S3 avec l'AWS CLI (appele par Terraform, module storage).
# Learner Lab : une SCP refuse s3:GetBucketObjectLockConfiguration (aws_s3_bucket inutilisable).
# Usage : s3-bucket.sh create|delete <bucket> <region> [force_destroy=true|false]
set -euo pipefail

ACTION="$1"
BUCKET="$2"
REGION="$3"
FORCE="${4:-false}"

exists() { aws s3api head-bucket --bucket "$BUCKET" >/dev/null 2>&1; }

empty_bucket() {
  for kind in Versions DeleteMarkers; do
    while :; do
      batch=$(aws s3api list-object-versions --bucket "$BUCKET" \
        --query "{Objects: ${kind}[:500].{Key: Key, VersionId: VersionId}, Quiet: \`true\`}" --output json)
      echo "$batch" | grep -q '"Key"' || break
      aws s3api delete-objects --bucket "$BUCKET" --delete "$batch" >/dev/null
    done
  done
}

case "$ACTION" in
  create)
    if exists; then
      echo "Bucket $BUCKET deja present."
    else
      if [ "$REGION" = "us-east-1" ]; then
        aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null
      else
        aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
          --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
      fi
      aws s3api wait bucket-exists --bucket "$BUCKET"
      echo "Bucket $BUCKET cree."
    fi
    ;;
  delete)
    if ! exists; then
      echo "Bucket $BUCKET deja supprime."
      exit 0
    fi
    if [ "$FORCE" = "true" ]; then
      empty_bucket
    fi
    aws s3api delete-bucket --bucket "$BUCKET" --region "$REGION"
    echo "Bucket $BUCKET supprime."
    ;;
  *)
    echo "Action inconnue : $ACTION" >&2
    exit 1
    ;;
esac
