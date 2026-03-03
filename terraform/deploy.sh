#!/bin/bash

# Qdrant Deployment Helper Script
# Usage: ./deploy.sh <env> [action]
# Example: ./deploy.sh dev plan
#          ./deploy.sh prod apply

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$SCRIPT_DIR"
ENVIRONMENTS=("dev" "staging" "prod")
ACTIONS=("init" "validate" "plan" "apply" "destroy" "output" "refresh" "taint")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
print_success() {
  echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
  echo -e "${RED}✗ $1${NC}"
}

print_warning() {
  echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
  echo -e "${BLUE}ℹ $1${NC}"
}

print_usage() {
  cat <<EOF
Usage: $0 <environment> [action] [options]

Environments:
  dev       - Development environment
  staging   - Staging environment
  prod      - Production environment

Actions:
  init      - Initialize Terraform (run first)
  validate  - Validate Terraform configuration
  plan      - Show planned changes
  apply     - Apply changes (requires plan first)
  destroy   - Destroy resources
  output    - Show outputs
  refresh   - Refresh state
  taint     - Taint a resource for recreation

Examples:
  $0 dev init                    # Initialize dev environment
  $0 dev plan                    # Plan dev deployment
  $0 dev apply                   # Apply dev deployment
  $0 prod validate               # Validate prod configuration
  $0 dev destroy                 # Destroy dev resources
  $0 prod output                 # Show production outputs

Options for apply/plan:
  -var="key=value"              # Set variable
  -var-file="vars.tfvars"       # Load variables from file
  -auto-approve                 # Auto-approve apply (dangerous!)

EOF
  exit 1
}

check_prerequisites() {
  print_info "Checking prerequisites..."
  
  # Check Terraform
  if ! command -v terraform &> /dev/null; then
    print_error "Terraform not found. Please install Terraform >= 1.0"
    exit 1
  fi
  print_success "Terraform found: $(terraform version | head -1)"
  
  # Check kubectl
  if ! command -v kubectl &> /dev/null; then
    print_error "kubectl not found. Please install kubectl"
    exit 1
  fi
  print_success "kubectl found: $(kubectl version --client --short 2>/dev/null || echo 'installed')"
  
  # Check Helm
  if ! command -v helm &> /dev/null; then
    print_error "Helm not found. Please install Helm"
    exit 1
  fi
  print_success "Helm found: $(helm version --short)"
  
  # Check AWS CLI
  if ! command -v aws &> /dev/null; then
    print_warning "AWS CLI not found (optional, but recommended)"
  else
    print_success "AWS CLI found"
  fi
}

validate_environment() {
  local env=$1
  
  if [[ ! " ${ENVIRONMENTS[@]} " =~ " ${env} " ]]; then
    print_error "Invalid environment: $env"
    print_info "Valid environments: ${ENVIRONMENTS[*]}"
    exit 1
  fi
}

validate_action() {
  local action=$1
  
  if [[ ! " ${ACTIONS[@]} " =~ " ${action} " ]]; then
    print_error "Invalid action: $action"
    print_info "Valid actions: ${ACTIONS[*]}"
    exit 1
  fi
}

run_terraform() {
  local env=$1
  local action=$2
  shift 2
  local extra_args=("$@")
  
  cd "$PROJECT_ROOT/examples/$env"
  
  print_info "Running terraform $action in environment: $env"
  
  case $action in
    init)
      terraform init
      ;;
    validate)
      terraform validate
      ;;
    plan)
      print_info "Planning Terraform changes..."
      terraform plan -input=false "${extra_args[@]}" -out="tfplan"
      print_success "Plan saved to tfplan. Run 'apply' to execute"
      ;;
    apply)
      if [[ -f "tfplan" ]]; then
        print_info "Using existing plan file (tfplan)"
        terraform apply -input=false "tfplan"
      else
        print_warning "No plan file found. Running plan first..."
        terraform plan -input=false "${extra_args[@]}" -out="tfplan"
        print_info "Review the plan above. Run again to apply."
      fi
      ;;
    destroy)
      print_warning "WARNING: This will destroy all Qdrant resources in $env!"
      read -p "Type '$env' to confirm: " confirm
      if [[ "$confirm" == "$env" ]]; then
        terraform destroy -input=false "${extra_args[@]}"
      else
        print_error "Destruction cancelled"
      fi
      ;;
    output)
      terraform output "${extra_args[@]}"
      ;;
    refresh)
      terraform refresh
      ;;
    taint)
      if [[ ${#extra_args[@]} -eq 0 ]]; then
        print_error "taint requires resource path"
        print_info "Example: $0 $env taint 'module.qdrant.helm_release.qdrant'"
        exit 1
      fi
      terraform taint "${extra_args[@]}"
      ;;
  esac
  
  print_success "Action completed: $action"
}

verify_deployment() {
  local env=$1
  
  print_info "Verifying deployment..."
  
  # Get namespace from outputs
  local namespace=$(cd "$PROJECT_ROOT/examples/$env" && terraform output -raw namespace 2>/dev/null || echo "qdrant")
  
  print_info "Checking Helm release status..."
  helm list -n "$namespace" 2>/dev/null || print_warning "Unable to check Helm release"
  
  print_info "Checking Qdrant pods..."
  kubectl get pods -n "$namespace" -l app=qdrant 2>/dev/null || print_warning "Unable to check pods"
  
  print_info "Checking persistent volumes..."
  kubectl get pvc -n "$namespace" 2>/dev/null || print_warning "Unable to check PVCs"
}

post_deployment_info() {
  local env=$1
  
  print_success "Deployment completed for environment: $env"
  print_info "Next steps:"
  echo ""
  echo "1. Verify deployment:"
  echo "   $0 $env verify"
  echo ""
  echo "2. Get outputs:"
  echo "   $0 $env output"
  echo ""
  echo "3. Port-forward to test (dev only):"
  echo "   kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333"
  echo "   curl http://localhost:6333/health"
  echo ""
  echo "4. View logs:"
  echo "   kubectl logs -n qdrant -l app=qdrant -f"
  echo ""
}

# Main execution
if [[ $# -lt 1 ]]; then
  print_usage
  exit 1
fi

ENVIRONMENT=$1
ACTION=${2:-plan}
shift 2
EXTRA_ARGS=("$@")

# Validate inputs
validate_environment "$ENVIRONMENT"

# Check if action is special for verification
if [[ "$ACTION" == "verify" ]]; then
  check_prerequisites
  verify_deployment "$ENVIRONMENT"
  post_deployment_info "$ENVIRONMENT"
  exit 0
fi

validate_action "$ACTION"

# Main execution
check_prerequisites
run_terraform "$ENVIRONMENT" "$ACTION" "${EXTRA_ARGS[@]}"

# Show post-deployment info for apply
if [[ "$ACTION" == "apply" ]]; then
  post_deployment_info "$ENVIRONMENT"
fi
