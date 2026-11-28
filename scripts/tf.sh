#!/usr/bin/env bash
# Usage : scripts/tf.sh <dev|test|prod> <init|plan|apply|destroy|output> [args...]
# Exige la variable TF_STATE_BUCKET (sortie state_bucket du bootstrap) et une session AWS
# active (aws sso login / profil), jamais de clé dans le dépôt.
set -euo pipefail

ENV="${1:?environnement requis : dev|test|prod}"
CMD="${2:?commande requise : init|plan|apply|destroy|output}"
shift 2
case "$ENV" in dev|test|prod) ;; *) echo "Environnement invalide : $ENV" >&2; exit 1 ;; esac

DIR="$(cd "$(dirname "$0")/.." && pwd)/environments/$ENV"
: "${TF_STATE_BUCKET:?exporter TF_STATE_BUCKET=<bucket d'état>}"

case "$CMD" in
  init)    terraform -chdir="$DIR" init -input=false -backend-config="bucket=$TF_STATE_BUCKET" "$@" ;;
  plan)    terraform -chdir="$DIR" plan -input=false -out=tfplan "$@" && terraform -chdir="$DIR" show -no-color tfplan > "$DIR/plan.txt" && echo "Plan écrit dans $DIR/plan.txt" ;;
  apply)   terraform -chdir="$DIR" apply -input=false tfplan "$@" ;;
  destroy) terraform -chdir="$DIR" destroy -input=false "$@" ;;
  output)  terraform -chdir="$DIR" output "$@" ;;
  *) echo "Commande inconnue : $CMD" >&2; exit 1 ;;
esac
