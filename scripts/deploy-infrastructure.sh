#!/bin/bash
set -euo pipefail

# ============================================================
# StartTech — Infrastructure Deployment Script
# Wraps Terraform init, plan, and apply with safety checks
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFRA]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

ACTION="${1:-plan}"
ENVIRONMENT="${ENVIRONMENT:-prod}"

# --- Validate ---
command -v terraform >/dev/null 2>&1 || error "Terraform not found. Install: https://terraform.io"
command -v aws >/dev/null 2>&1 || error "AWS CLI not found. Install: https://aws.amazon.com/cli/"

# Verify AWS credentials
aws sts get-caller-identity > /dev/null 2>&1 || error "AWS credentials not configured. Run: aws configure"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region || echo "us-east-1")

echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}  StartTech Infrastructure Deployment${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
log "Action:      $ACTION"
log "Environment: $ENVIRONMENT"
log "AWS Account: $ACCOUNT_ID"
log "AWS Region:  $REGION"
echo ""

cd "$TF_DIR"

# --- Init ---
log "Running terraform init..."
terraform init -input=false

# --- Validate ---
log "Validating configuration..."
terraform validate

case "$ACTION" in
  plan)
    log "Running terraform plan..."
    terraform plan \
      -var="environment=$ENVIRONMENT" \
      -out=tfplan
    log "Plan saved to tfplan"
    log "To apply: $0 apply"
    ;;

  apply)
    if [ -f tfplan ]; then
      log "Applying saved plan..."
      terraform apply tfplan
    else
      warn "No saved plan found. Running plan + apply..."
      terraform apply \
        -var="environment=$ENVIRONMENT" \
        -auto-approve
    fi

    echo ""
    log "============================================"
    log "  Infrastructure Outputs"
    log "============================================"
    terraform output
    log "✅ Infrastructure deployment complete!"
    ;;

  destroy)
    warn "⚠️  This will DESTROY all infrastructure!"
    read -p "Type 'destroy' to confirm: " CONFIRM
    if [ "$CONFIRM" != "destroy" ]; then
      error "Destroy cancelled"
    fi
    terraform destroy \
      -var="environment=$ENVIRONMENT" \
      -auto-approve
    log "✅ Infrastructure destroyed"
    ;;

  *)
    error "Unknown action: $ACTION. Use: plan, apply, destroy"
    ;;
esac
