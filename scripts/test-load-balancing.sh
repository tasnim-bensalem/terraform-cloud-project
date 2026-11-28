#!/usr/bin/env bash
# Test "Répartition" : interroge l'ALB N fois et compte les instances qui répondent.
# Usage : scripts/test-load-balancing.sh <env> [nombre_requetes]
set -euo pipefail
ENV="${1:?env requis}"; N="${2:-20}"
URL=$(terraform -chdir="$(dirname "$0")/../environments/$ENV" output -raw alb_url)
echo "URL : $URL ($N requêtes)"
for _ in $(seq "$N"); do
  curl -s --max-time 5 "$URL" | grep -o 'i-[0-9a-f]\{8,17\}' | head -1 || echo "ERREUR"
  sleep 0.3
done | sort | uniq -c
