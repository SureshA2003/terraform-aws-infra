#!/bin/bash
# deploy-all-parallel.sh — Deploy all 3 environments in parallel
# Usage: ./scripts/deploy-all-parallel.sh [plan|apply]

set -e

ACTION=${1:-plan}
ENVS=("dev" "staging" "prod")

if [ -z "$TF_VAR_db_password" ]; then
  echo "ERROR: TF_VAR_db_password is not set. Using same password for all envs."
  echo "  For per-env passwords, set TF_VAR_DB_PASSWORD_DEV, STAGING, PROD"
  exit 1
fi

PIDS=()
LOGS=()

for ENV in "${ENVS[@]}"; do
  LOG="/tmp/tf-${ENV}.log"
  LOGS+=("$LOG")
  echo "==> Launching $ENV ($ACTION) — logging to $LOG"

  (
    cd "environments/${ENV}"
    terraform init -reconfigure -input=false >> "$LOG" 2>&1
    if [ "$ACTION" = "apply" ]; then
      terraform apply -auto-approve >> "$LOG" 2>&1
    else
      terraform plan >> "$LOG" 2>&1
    fi
    echo "==> $ENV complete" >> "$LOG"
  ) &

  PIDS+=($!)
done

echo ""
echo "All 3 environments running in parallel (PIDs: ${PIDS[*]})"
echo "Waiting for completion..."

FAILED=0
for i in "${!PIDS[@]}"; do
  if ! wait "${PIDS[$i]}"; then
    echo "FAILED: ${ENVS[$i]} — see ${LOGS[$i]}"
    FAILED=1
  else
    echo "OK:     ${ENVS[$i]}"
  fi
done

echo ""
if [ "$FAILED" = "1" ]; then
  echo "One or more environments FAILED. Check the logs above."
  exit 1
else
  echo "All environments completed successfully."
fi
