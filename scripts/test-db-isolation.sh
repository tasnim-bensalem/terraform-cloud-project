#!/usr/bin/env bash
# Test "Sécurité DB" : depuis le poste (Internet), la base ne doit pas être joignable.
# Usage : scripts/test-db-isolation.sh <env>
set -euo pipefail
ENV="${1:?env requis}"
TFDIR="$(dirname "$0")/../environments/$ENV"
HOST=$(terraform -chdir="$TFDIR" output -raw db_endpoint | cut -d: -f1)
echo "Endpoint : $HOST"
echo "Résolution DNS (doit renvoyer une IP privée 10.x) :"
getent hosts "$HOST" || dig +short "$HOST" || true
echo "Tentative de connexion TCP 5432 (doit échouer) :"
if timeout 8 bash -c "</dev/tcp/$HOST/5432" 2>/dev/null; then
  echo "ÉCHEC DU TEST : la base est joignable depuis Internet"; exit 1
else
  echo "OK : connexion refusée / impossible depuis Internet"
fi
aws rds describe-db-instances --db-instance-identifier "cloud5-$ENV-rds" \
  --query 'DBInstances[0].[PubliclyAccessible,DBSubnetGroup.DBSubnetGroupName]' --output text
