#!/usr/bin/env bash
# Test "Auto Scaling" : modifie temporairement la capacité souhaitée.
# Usage : scripts/test-scaling.sh <env> <capacite>
set -euo pipefail
ENV="${1:?env requis}"; CAP="${2:?capacité requise}"
ASG=$(terraform -chdir="$(dirname "$0")/../environments/$ENV" output -raw autoscaling_group_name)
aws autoscaling set-desired-capacity --auto-scaling-group-name "$ASG" --desired-capacity "$CAP"
echo "Capacité souhaitée de $ASG fixée à $CAP. Suivi :"
for _ in $(seq 12); do
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
    --query 'AutoScalingGroups[0].[DesiredCapacity, length(Instances[?LifecycleState==`InService`])]' --output text
  sleep 15
done
