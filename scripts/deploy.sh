#!/bin/bash
# deploy.sh — Deploy a specific environment
# Usage: ./scripts/deploy.sh <dev|staging|prod> [plan|apply|destroy]

set -e

ENV=${1:-dev}
ACTION=${2:-plan}

VALID_ENVS=("dev" "staging" "prod")
VALID_ACTIONS=("plan" "apply" "destroy")

if [[ ! " ${VALID_ENVS[*]} " =~ " ${ENV} " ]]; then
  echo "ERROR: Invalid environment '$ENV'. Choose: dev, staging, prod"
  exit 1
fi

if [[ ! " ${VALID_ACTIONS[*]} " =~ " ${ACTION} " ]]; then
  echo "ERROR: Invalid action '$ACTION'. Choose: plan, apply, destroy"
  exit 1
fi

ENV_DIR="environments/${ENV}"

if [ -z "$TF_VAR_db_password" ]; then
  echo "ERROR: TF_VAR_db_password is not set."
  echo "  Export it first:  export TF_VAR_db_password='YourPassword'"
  exit 1
fi

echo ""
echo "============================================"
echo "  Environment : $ENV"
echo "  Action      : $ACTION"
echo "  Directory   : $ENV_DIR"
echo "============================================"
echo ""

cd "$ENV_DIR"

terraform init -reconfigure -input=false

if [ "$ACTION" = "plan" ]; then
  terraform plan -out=tfplan
elif [ "$ACTION" = "apply" ]; then
  terraform plan -out=tfplan
  echo ""
  read -rp "Proceed with apply to '$ENV'? (yes/no): " CONFIRM
  if [ "$CONFIRM" = "yes" ]; then
    terraform apply tfplan
    echo ""
    echo "Outputs:"
    terraform output
  else
    echo "Apply cancelled."
    exit 0
  fi
elif [ "$ACTION" = "destroy" ]; then
  if [ "$ENV" = "prod" ]; then
    echo "WARNING: You are about to destroy PRODUCTION infrastructure!"
    read -rp "Type 'destroy-prod' to confirm: " CONFIRM
    if [ "$CONFIRM" != "destroy-prod" ]; then
      echo "Destroy cancelled."
      exit 0
    fi
  fi
  terraform destroy
fi
