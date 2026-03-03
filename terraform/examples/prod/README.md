# Production Qdrant Configuration

This example shows a production-ready Qdrant deployment with high availability, proper resource allocation, and security hardening.

## Features

- **3 replicas** for high availability
- **200Gi storage** for large datasets
- **Pod anti-affinity** for distribution across nodes
- **Resource limits** to prevent resource exhaustion
- **Security hardening** with non-root user
- **Health checks** for automatic recovery
- **Monitoring ready** with metrics exposed

## Configuration

Before deploying:

1. Update `main.tf` with your EKS cluster details
2. Review and adjust resource limits in `terraform.tfvars`
3. Ensure EBS StorageClass is created
4. Set appropriate limits based on your data size

## EBS StorageClass Setup (One-time)

```bash
# Create EBS gp3 StorageClass
kubectl apply -f - <<EOF
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: ebs-sc-prod
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  iops: "4000"
  throughput: "250"
allowVolumeExpansion: true
EOF
```

## Deployment

```bash
# Initialize
terraform init

# Plan
terraform plan -var-file="terraform.tfvars"

# Apply
terraform apply -var-file="terraform.tfvars"
```

## Storage Expansion (Post-deployment)

To increase storage without recreating the StatefulSet:

```bash
# Update the Terraform variable
terraform apply -var="storage_size=300Gi"

# Terraform handles the PVC expansion automatically
# Qdrant will continue running during the expansion
```

## Replica Management

To scale the deployment:

```bash
# Scale up
terraform apply -var="replica_count=5"

# The new pods will be created with their own PVCs
# Data is not shared between replicas (distributed search)
```

## Monitoring

### CPU/Memory Usage
```bash
kubectl top pods -n qdrant
```

### Storage Usage
```bash
kubectl exec -it -n qdrant myapp-qdrant-0 -- df -h /qdrant/storage
```

### Qdrant Health
```bash
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333
curl http://localhost:6333/health
```

### Prometheus Metrics
```bash
# Access metrics endpoint
curl http://localhost:6333/metrics
```

## Backup Strategy

### Option 1: EBS Snapshots (Automated)
```bash
# Create lifecycle policy to backup PVCs
# This is handled by AWS Backup or similar service
```

### Option 2: Manual Snapshots
```bash
# Get PVC names
kubectl get pvc -n qdrant

# Create EBS snapshots of associated volumes
aws ec2 create-snapshot --volume-id <volume-id>
```

### Option 3: Qdrant Snapshots API
```bash
kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333

# Create snapshot
curl -X POST "http://localhost:6333/snapshots?wait=true"

# List snapshots
curl "http://localhost:6333/snapshots"

# Download snapshot
curl "http://localhost:6333/snapshots/<snapshot-name>" -o snapshot.tar
```

## Disaster Recovery

### Restore from Snapshot
```bash
# Restore PVC from EBS snapshot
aws ec2 describe-snapshots --snapshot-ids snap-xxxxxxxx

# Create volume from snapshot
aws ec2 create-volume --snapshot-id snap-xxxxxxxx --availability-zone us-east-1a

# Attach to existing pods or recreate PVC
```

## Security Hardening

### Network Policies
Adding network policies to restrict traffic:

```bash
kubectl apply -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-myapp-to-qdrant
  namespace: qdrant
spec:
  podSelector:
    matchLabels:
      app: qdrant
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          access: qdrant
    ports:
    - protocol: TCP
      port: 6333
    - protocol: TCP
      port: 6334
EOF
```

### API Authentication (Optional)
Set API key in Helm values override:

```hcl
helm_values_override = {
  qdrant = {
    apiKey = var.qdrant_api_key
  }
}
```

## Performance Tuning

### Increase Throughput
```bash
terraform apply \
  -var="replica_count=5" \
  -var="cpu_request=2000m" \
  -var="memory_request=8Gi"
```

### Optimize for Large Collections
```bash
terraform apply \
  -var="storage_size=500Gi" \
  -var="memory_limit=16Gi"
```

## Cleanup

```bash
# Destroy deployment (keeps PVCs for safety)
terraform destroy

# Delete persistent volumes (if no longer needed)
kubectl delete pvc -n qdrant --all
```

## Troubleshooting

### StatefulSet not scaling
```bash
kubectl describe sts -n qdrant myapp-qdrant
```

### PVC stuck in pending
```bash
kubectl describe pvc -n qdrant
kubectl get storageclass
```

### Pods restarting
```bash
kubectl logs -n qdrant myapp-qdrant-0 --previous
```

---

See [../README.md](../README.md) for general information.
