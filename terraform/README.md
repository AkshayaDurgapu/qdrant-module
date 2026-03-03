# Terraform - Qdrant Vector Database on EKS

This directory contains Terraform code for deploying Qdrant Vector Database on AWS EKS clusters.

## Structure

```
terraform/
├── modules/
│   └── qdrant/              # Reusable Qdrant module
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── README.md        # Detailed module documentation
├── examples/
│   ├── dev/                 # Development environment example
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── terraform.tfvars
│   │   └── versions.tf
│   └── README.md            # Examples documentation
└── README.md                # This file
```

## Quick Start

### Prerequisites
1. AWS Account with EKS cluster created
2. Terraform >= 1.0 installed
3. kubectl configured for EKS access
4. AWS credentials configured

### Deploy in Development

```bash
# Navigate to dev example
cd terraform/examples/dev

# Initialize Terraform
terraform init

# Update cluster name in terraform.tfvars
vi terraform.tfvars

# Review planned changes
terraform plan

# Deploy
terraform apply
```

### Verify Deployment

```bash
# Check Helm release
helm list -n qdrant

# Check pods
kubectl get pods -n qdrant

# Port forward to access Qdrant
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333

# Test API
curl http://localhost:6333/health
```

## Key Files

### Module Files (`modules/qdrant/`)
- **main.tf** - Helm release, namespace, StatefulSet configuration
- **variables.tf** - Input variables with validation
- **outputs.tf** - Output values (endpoints, IPs, etc.)
- **versions.tf** - Provider version requirements
- **README.md** - Complete module documentation

### Example Files (`examples/dev/`)
- **main.tf** - Uses the module with EKS cluster configuration
- **variables.tf** - Input variables for the example
- **terraform.tfvars** - Example values to customize
- **outputs.tf** - Output values from the deployment

## Module Usage

### Basic Usage
```hcl
module "qdrant" {
  source = "./modules/qdrant"

  cluster_name   = "my-eks-cluster"
  namespace      = "qdrant"
  environment    = "dev"
  project_name   = "myapp"
  replica_count  = 1
}
```

### Production Usage
```hcl
module "qdrant" {
  source = "./modules/qdrant"

  cluster_name        = "prod-eks"
  namespace           = "qdrant"
  environment         = "prod"
  project_name        = "myapp"
  replica_count       = 3
  storage_size        = "200Gi"
  storage_class_name  = "ebs-sc"
  cpu_request         = "2000m"
  memory_request      = "4Gi"
  cpu_limit           = "4000m"
  memory_limit        = "8Gi"
}
```

See [modules/qdrant/README.md](modules/qdrant/README.md) for complete documentation.

## Configuration

### Variables

| Variable | Description | Default | Type |
|----------|-------------|---------|------|
| `cluster_name` | EKS cluster name | - | string |
| `namespace` | Kubernetes namespace | `qdrant` | string |
| `environment` | Environment (dev/staging/prod) | - | string |
| `project_name` | Project name for tagging | - | string |
| `replica_count` | Number of Qdrant pods | `1` | number |
| `storage_size` | Persistent volume size | `20Gi` | string |
| `storage_class_name` | StorageClass name | `gp3` | string |
| `service_type` | Service type (ClusterIP/LoadBalancer) | `ClusterIP` | string |
| `cpu_request` | CPU request | `250m` | string |
| `memory_request` | Memory request | `512Mi` | string |
| `cpu_limit` | CPU limit | `1000m` | string |
| `memory_limit` | Memory limit | `2Gi` | string |

See [modules/qdrant/variables.tf](modules/qdrant/variables.tf) for all options.

## Deployment

### Step 1: Initialize Terraform
```bash
cd examples/dev
terraform init
```

### Step 2: Review Changes
```bash
terraform plan
```

### Step 3: Apply Configuration
```bash
terraform apply
```

### Step 4: Get Outputs
```bash
terraform output
```

## Outputs

After deployment, you'll get:
- `qdrant_namespace` - Kubernetes namespace
- `qdrant_service_name` - Service name
- `qdrant_service_cluster_ip` - Internal IP address
- `qdrant_endpoint` - HTTP endpoint (internal)
- `qdrant_grpc_endpoint` - gRPC endpoint (internal)

## Storage Configuration

### EBS StorageClass Setup (One-time)

```bash
# Install EBS CSI Driver
helm repo add aws-ebs-csi-driver https://kubernetes-sigs.github.io/aws-ebs-csi-driver
helm install aws-ebs-csi-driver aws-ebs-csi-driver/aws-ebs-csi-driver \
  -n kube-system

# Create gp3 StorageClass
kubectl apply -f - <<EOF
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: gp3
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  iops: "3000"
  throughput: "125"
EOF
```

## Common Operations

### Scale Qdrant
```bash
terraform apply -var="replica_count=3"
```

### Increase Storage
```bash
terraform apply -var="storage_size=100Gi"
```

### upgrade Version
```bash
terraform apply -var="qdrant_version=0.8.0"
```

### Expose via LoadBalancer
```bash
terraform apply -var="service_type=LoadBalancer"
```

## Monitoring

### Check Deployment Status
```bash
# Helm release
helm status myapp-qdrant -n qdrant

# Pods
kubectl get pods -n qdrant

# Storage
kubectl get pvc -n qdrant
```

### View Logs
```bash
kubectl logs -n qdrant -l app=qdrant -f
```

### Port Forward for Testing
```bash
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333
curl http://localhost:6333/health
```

## State Management

### Remote State (Recommended)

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

### State Commands
```bash
# List resources in state
terraform state list

# Show resource details
terraform state show module.qdrant.helm_release.qdrant

# Refresh state
terraform refresh
```

## Cleanup

```bash
# Destroy Qdrant deployment
terraform destroy

# Confirm when prompted
```

## CI/CD Integration

### GitHub Actions
```yaml
name: Deploy Qdrant
on:
  push:
    branches: [main]
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: hashicorp/setup-terraform@v1
      - run: |
          cd terraform/examples/dev
          terraform init
          terraform apply -auto-approve
```

### GitLab CI
```yaml
deploy_qdrant:
  stage: deploy
  image: hashicorp/terraform:latest
  script:
    - cd terraform/examples/dev
    - terraform init
    - terraform plan
    - terraform apply -auto-approve
```

## Best Practices Implemented

✅ **Modular Design** - Reusable across environments
✅ **Input Validation** - Prevents invalid configurations
✅ **No Hardcoding** - All values are variables
✅ **Consistent Naming** - Based on environment and project
✅ **Security** - Non-root user, resource limits, no public exposure by default
✅ **High Availability** - Pod anti-affinity, health checks
✅ **Documentation** - Comprehensive README files
✅ **CI/CD Ready** - Works with automated pipelines

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod -n qdrant <pod-name>
kubectl logs -n qdrant <pod-name>
```

### PVC not binding
```bash
kubectl describe pvc -n qdrant
kubectl get storageclass
```

### Helm release issues
```bash
helm status myapp-qdrant -n qdrant
helm get values myapp-qdrant -n qdrant
```

## Requirements

- **Terraform** >= 1.0
- **AWS Provider** >= 5.0
- **Kubernetes Provider** >= 2.20.0
- **Helm Provider** >= 2.10.0
- **EKS Cluster** already created
- **kubectl** configured for cluster access

## Documentation

- [Module Documentation](modules/qdrant/README.md) - Complete module reference
- [Examples Documentation](examples/README.md) - Deployment examples
- [Qdrant Docs](https://qdrant.tech/documentation/) - Qdrant Vector Database docs
- [Qdrant Helm Chart](https://github.com/qdrant/qdrant-helm) - Helm chart repository

## Support

For issues or questions:
1. Check [modules/qdrant/README.md](modules/qdrant/README.md) for detailed documentation
2. Review [examples/](examples/) for configuration examples
3. Check [Qdrant documentation](https://qdrant.tech/documentation/)
4. Review [AWS EKS documentation](https://docs.aws.amazon.com/eks/)

## License

This Terraform code is provided as-is.

---

**Last Updated:** March 2026
**Maintained By:** Platform Engineering Team
