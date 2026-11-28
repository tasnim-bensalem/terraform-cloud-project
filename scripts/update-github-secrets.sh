#!/usr/bin/env bash
# Copie les identifiants Learner Lab (~/.aws/credentials) dans les secrets GitHub.
# Prerequis : GitHub CLI connecte (gh auth login), lance depuis le depot.
set -euo pipefail

aws sts get-caller-identity --query Account --output text >/dev/null \
  || { echo "Identifiants AWS invalides : recopier le bloc AWS CLI du lab."; exit 1; }

for name in aws_access_key_id aws_secret_access_key aws_session_token; do
  value=$(aws configure get "$name")
  [ -n "$value" ] || { echo "Valeur manquante : $name"; exit 1; }
  printf '%s' "$value" | gh secret set "$(echo "$name" | tr '[:lower:]' '[:upper:]')"
done
echo "Secrets AWS mis a jour."
