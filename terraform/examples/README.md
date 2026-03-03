# Qdrant EKS Deployment Examples

This directory contains example configurations for deploying Qdrant on EKS using the module.

## Examples

### `dev/` - Development Environment
Minimal configuration for development/testing:
- 1 replica
- 20Gi storage
- ClusterIP service (internal only)
- Lower resource limits

**Usage:**
```bash
cd dev
terraform init
terraform apply -var-file="terraform.tfvars"
```

## Additional Environment Examples

### Staging Configuration

Create `examples/staging/` with:

```hcl
# main.tf
module "qdrant" {
  source = "../../modules/qdrant"

  cluster_name        = "staging-eks"
  namespace           = "qdrant"
  environment         = "staging"
  project_name        = "myapp"
  replica_count       = 2
  persistence_enabled = true
  storage_size        = "50Gi"
  storage_class_name  = "gp3"
  service_type        = "ClusterIP"
  cpu_request         = "500m"
  memory_request      = "1Gi"
  cpu_limit           = "1500m"
  memory_limit        = "3Gi"
}
```

### Production Configuration

Create `examples/prod/` with:

```hcl
# main.tf
module "qdrant" {
  source = "../../modules/qdrant"

  cluster_name        = "prod-eks"
  namespace           = "qdrant"
  environment         = "prod"
  project_name        = "myapp"
  replica_count       = 3
  persistence_enabled = true
  storage_size        = "200Gi"
  storage_class_name  = "ebs-sc-prod"
  service_type        = "ClusterIP"
  cpu_request         = "2000m"
  memory_request      = "4Gi"
  cpu_limit           = "4000m"
  memory_limit        = "8Gi"
  qdrant_version      = "0.7.0"

  common_tags = {
    Tier            = "Production"
    BackupPolicy    = "Daily"
    MonitoringLevel = "High"
  }

  helm_values_override = {
    qdrant = {
      apiKey = var.qdrant_api_key  # Use variable for sensitive data
    }
  }
}
```

## Deployment Workflow

### Step 1: Initialize
```bash
cd examples/dev
terraform init
```

### Step 2: Validate
```bash
terraform validate
```

### Step 3: Plan
```bash
terraform plan -out=tfplan
```

### Step 4: Apply
```bash
terraform apply tfplan
```

### Step 5: Verify
```bash
# Check Helm release
helm list -n qdrant

# Check pods
kubectl get pods -n qdrant -l app=qdrant

# Port forward to test
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333

# Test API
curl http://localhost:6333/health
```

## Variable Override Methods

### Method 1: Using tfvars file
```bash
terraform apply -var-file="terraform.tfvars"
```

### Method 2: Command-line variables
```bash
terraform apply \
  -var="cluster_name=my-eks" \
  -var="replica_count=3" \
  -var="storage_size=100Gi"
```

### Method 3: Environment variables
```bash
export TF_VAR_cluster_name="my-eks"
export TF_VAR_replica_count="3"
terraform apply
```

## Common Tasks

### Upgrade Qdrant Version
```bash
terraform apply -var="qdrant_version=0.8.0"
```

### Scale Horizontally
```bash
terraform apply -var="replica_count=5"
```

### Increase Storage
```bash
terraform apply -var="storage_size=100Gi"
```

### Change Resource Limits
```bash
terraform apply \
  -var="cpu_request=2000m" \
  -var="memory_request=4Gi"
```

## Debugging

### Terraform Debug
```bash
export TF_LOG=DEBUG
terraform plan
```

### Kubernetes Debugging
```bash
# Check all Qdrant resources
kubectl get all -n qdrant

# Describe pod for events
kubectl describe pod -n qdrant myapp-qdrant-0

# Check logs
kubectl logs -n qdrant myapp-qdrant-0

# Check resource usage
kubectl top pods -n qdrant
```

### Helm Debugging
```bash
# Get Helm values used
helm get values myapp-qdrant -n qdrant

# Get full manifest
helm get manifest myapp-qdrant -n qdrant

# Rollback if needed
helm rollback myapp-qdrant -n qdrant
```

## State Management

### Remote State (Recommended for Production)

Update `versions.tf`:
```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "qdrant/dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}
```

### Local State
Default behavior - state stored in `terraform.tfstate` (use only for dev).

## Cleanup

### Destroy with Terraform
```bash
terraform destroy
```

### Manual Cleanup (if needed)
```bash
# Remove PVCs
kubectl delete pvc -n qdrant --all

# Remove namespace
kubectl delete namespace qdrant
```

## Tips & Tricks

1. **Test Changes First**
   Always run `terraform plan` before `apply`

2. **Keep State Secure**
   Use S3 with encryption + DynamoDB for state locking

3. **Use terraform.tfvars.example**
   Document expected variables

4. **Tag Everything**
   Makes tracking and billing easier

5. **Monitor Resources**
   ```bash
   kubectl top pods,nodes -n qdrant
   ```

6. **Use CloudWatch**
   Configure EKS logging to CloudWatch for centralized monitoring

## Troubleshooting

### Module not found
```bash
terraform init
```

### State lock issues
```bash
# Force unlock (use cautiously)
terraform force-unlock <lock_id>
```

### Pod pending
```bash
# Check node resources
kubectl describe nodes

# Check PVC status
kubectl describe pvc -n qdrant
```

### Helm chart not found
```bash
# Update Helm repositories
helm repo update

# List available Qdrant charts
helm search repo qdrant
```

---

For more details, see [../modules/qdrant/README.md](../modules/qdrant/README.md)
