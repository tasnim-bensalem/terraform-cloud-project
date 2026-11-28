#!/usr/bin/env bash
# Test "Panne" : arrête une instance de l'ASG puis vérifie que le service reste disponible.
# Usage : scripts/test-failover.sh <env>
set -euo pipefail
ENV="${1:?env requis}"
TFDIR="$(dirname "$0")/../environments/$ENV"
URL=$(terraform -chdir="$TFDIR" output -raw alb_url)
ASG=$(terraform -chdir="$TFDIR" output -raw autoscaling_group_name)

VICTIM=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService`].InstanceId | [0]' --output text)
read -r -p "Arrêter l'instance $VICTIM de $ASG ? [o/N] " ok
[ "$ok" = "o" ] || exit 0

aws ec2 stop-instances --instance-ids "$VICTIM" >/dev/null
echo "$(date +%T) instance $VICTIM arrêtée. Surveillance de $URL pendant 3 minutes..."
OKC=0; KO=0
END=$((SECONDS + 180))
while [ $SECONDS -lt $END ]; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL" || echo 000)
  if [ "$code" = "200" ]; then OKC=$((OKC+1)); else KO=$((KO+1)); echo "$(date +%T) HTTP $code"; fi
  sleep 1
done
echo "Réponses 200 : $OKC, erreurs : $KO"
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]' --output table
