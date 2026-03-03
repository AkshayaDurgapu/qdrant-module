# Quick Start Guide - Deploy Qdrant on EKS in 5 Minutes

This guide gets you from zero to Qdrant running on EKS in a few commands.

## Prerequisites (2 minutes)

1. **Install required tools:**
   ```bash
   # Terraform
   brew install terraform              # macOS
   choco install terraform             # Windows
   
   # kubectl
   brew install kubectl
   
   # Helm
   brew install helm
   ```

2. **Configure AWS credentials:**
   ```bash
   aws configure
   # Enter your AWS Access Key ID and Secret Access Key
   ```

3. **Configure kubectl for EKS:**
   ```bash
   aws eks update-kubeconfig \
     --name <your-cluster-name> \
     --region <your-region>
   
   # Verify connection
   kubectl get nodes
   ```

## Quick Deploy (3 minutes)

### Step 1: Update Configuration
```bash
cd terraform/examples/dev

# Edit terraform.tfvars with your values
# Most important: update 'cluster_name' to your EKS cluster
nano terraform.tfvars
```

**Key values to verify:**
```hcl
cluster_name = "my-eks-cluster"    # YOUR EKS CLUSTER NAME
aws_region   = "us-east-1"         # YOUR REGION
environment  = "dev"
project_name = "myapp"
```

### Step 2: Deploy with Terraform
```bash
# Initialize Terraform
terraform init

# Review what will be created
terraform plan

# Deploy Qdrant
terraform apply
```

**This will create:**
- Kubernetes namespace (qdrant)
- Helm release (myapp-qdrant)
- StatefulSet with 1 replica
- Service (ClusterIP, internal only)
- Persistent volume (20Gi)

### Step 3: Verify Deployment (Takes ~2 minutes)
```bash
# Check Helm release
helm list -n qdrant

# Check pods
kubectl get pods -n qdrant

# Wait for pod to be Running
kubectl rollout status sts/myapp-qdrant -n qdrant
```

## Access Qdrant (for testing)

```bash
# Port-forward to local machine
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333

# In another terminal, test the API
curl http://localhost:6333/health

# Access Swagger UI
open http://localhost:6333/docs
```

## View Deployment Info

```bash
# Get all outputs
terraform output

# Get specific values
terraform output qdrant_endpoint
terraform output qdrant_service_cluster_ip
```

## Common Tasks

### Scale Up
```bash
terraform apply -var="replica_count=3"
```

### Increase Storage
```bash
terraform apply -var="storage_size=50Gi"
```

### View Logs
```bash
kubectl logs -n qdrant myapp-qdrant-0 -f
```

### Describe Pod
```bash
kubectl describe pod -n qdrant myapp-qdrant-0
```

### Destroy (Cleanup)
```bash
terraform destroy

# When prompted, confirm
```

## Troubleshooting

### Pod not starting
```bash
# Check pod events
kubectl describe pod -n qdrant myapp-qdrant-0

# Check logs
kubectl logs -n qdrant myapp-qdrant-0
```

### Storage not bound
```bash
# Check PVC status
kubectl describe pvc -n qdrant

# Check StorageClass exists
kubectl get storageclass
```

### Port-forward fails
```bash
# Verify pod is running
kubectl get pods -n qdrant

# Try again with different port if 6333 is taken
kubectl port-forward -n qdrant svc/myapp-qdrant 6334:6333
# Then use localhost:6334
```

## Next Steps

1. **Production deployment:** See `examples/prod/` for HA setup
2. **Integrate with apps:** Use endpoint `http://myapp-qdrant.qdrant.svc.cluster.local:6333`
3. **Configure monitoring:** Add Prometheus scrape configs
4. **Setup backups:** Configure EBS snapshot policies
5. **Read full docs:** See [README.md](README.md)

## Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│          AWS EKS Cluster                            │
│                                                     │
│  ┌──────────────────────────────────────────────────┤
│  │  Namespace: qdrant                              │
│  │                                                  │
│  │  ┌─────────────────────────────────────────────┐ │
│  │  │  StatefulSet: myapp-qdrant                  │ │
│  │  │                                              │ │
│  │  │  Pod 1 (myapp-qdrant-0)                     │ │
│  │  │  ├─ Volume: PVC (20Gi)                      │ │
│  │  │  ├─ CPU: Request 250m, Limit 1000m         │ │
│  │  │  └─ Memory: Request 512Mi, Limit 2Gi       │ │
│  │  │                                              │ │
│  │  │  Service (ClusterIP: Internal Only)         │ │
│  │  │  ├─ Port 6333 (REST API)                    │ │
│  │  │  └─ Port 6334 (gRPC)                        │ │
│  │  └─────────────────────────────────────────────┘ │
│  │                                                  │
│  │  Persistent Volume (EBS gp3)                    │
│  │  Size: 20Gi                                     │
│  └──────────────────────────────────────────────────┘
└─────────────────────────────────────────────────────┘
```

## File Structure

```
terraform/
├── examples/
│   ├── dev/
│   │   ├── main.tf              ← Edit cluster_name here
│   │   └── terraform.tfvars     ← Edit values here
│   └── prod/
│       └── (production example)
├── modules/
│   └── qdrant/
│       ├── main.tf              ← Module code
│       ├── variables.tf
│       └── outputs.tf
└── README.md                    ← Full documentation
```

## Environment Variables

Instead of editing `terraform.tfvars`, you can set environment variables:

```bash
export TF_VAR_cluster_name="my-eks"
export TF_VAR_environment="dev"
export TF_VAR_replica_count="3"

terraform apply
```

## Getting Help

1. **Check Terraform output:** Look for error messages
2. **Check pod logs:** `kubectl logs -n qdrant <pod-name>`
3. **Check events:** `kubectl get events -n qdrant`
4. **Read full README:** [README.md](README.md)
5. **Deployment checklist:** [DEPLOYMENT_CHECKLIST.md](DEPLOYMENT_CHECKLIST.md)

## Cleanup When Done

```bash
# Remove Qdrant deployment
terraform destroy

# Confirm when prompted
```

---

**Estimated time:** 5-10 minutes
**Cost to run:** ~$2-5/day for dev (t3.medium nodes + EBS)

For detailed information, see [README.md](README.md)
