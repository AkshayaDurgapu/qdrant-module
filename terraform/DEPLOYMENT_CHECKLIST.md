# Qdrant Deployment Validation Checklist

Use this checklist to ensure your Qdrant deployment is properly configured and ready for production.

## Pre-Deployment Checklist

### Infrastructure Requirements
- [ ] EKS cluster is created and operational
- [ ] Cluster version is >= 1.24
- [ ] At least 3 worker nodes available (for production)
- [ ] Worker nodes have sufficient capacity:
  - [ ] CPU: At least 2 vCPU per node for dev, 4+ for production
  - [ ] Memory: At least 2GB per node for dev, 4GB+ for production
- [ ] EBS CSI Driver is installed (for persistent volumes)
- [ ] Required StorageClass exists (gp3 or custom)
- [ ] VPC and subnets are configured
- [ ] Security groups allow required ports (6333, 6334)
- [ ] IAM roles have required permissions

### Tools and Credentials
- [ ] Terraform >= 1.0 installed
- [ ] kubectl configured and working
- [ ] Helm >= 3.0 installed
- [ ] AWS credentials configured
- [ ] kubeconfig points to correct cluster
- [ ] kubectl can access the cluster: `kubectl get nodes`

### Terraform Setup
- [ ] `terraform init` completed successfully
- [ ] `terraform validate` passes without errors
- [ ] All variables are defined in `terraform.tfvars` or environment
- [ ] AWS region is correct
- [ ] EKS cluster name matches exactly

### Variables Configuration
- [ ] `cluster_name` - Correct EKS cluster name
- [ ] `environment` - Set to appropriate value (dev/staging/prod)
- [ ] `project_name` - Project identifiers set
- [ ] `namespace` - Kubernetes namespace defined
- [ ] `replica_count` - Appropriate number (1 for dev, 3+ for prod)
- [ ] `storage_size` - Adequate for your data (20Gi for dev, 100Gi+ for prod)
- [ ] `storage_class_name` - Matches existing StorageClass
- [ ] `cpu_request` and `memory_request` - Based on workload
- [ ] `cpu_limit` and `memory_limit` - Set appropriately
- [ ] `service_type` - ClusterIP for production (not LoadBalancer)

## Deployment Checklist

### Terraform Planning
- [ ] Run `terraform plan` and review changes
- [ ] Verify correct number of resources will be created
- [ ] Check that no unintended modifications will occur
- [ ] Save plan for consistency: `terraform plan -out=tfplan`
- [ ] Plan shows only additions, no deletions (first run)

### Running Terraform Apply
- [ ] Use the saved plan: `terraform apply tfplan`
- [ ] Monitor output for any errors
- [ ] Wait for Helm release to be created
- [ ] Wait for namespace to be created (if enabled)
- [ ] Confirm no errors occurred

## Post-Deployment Verification

### Kubernetes Resources
- [ ] Namespace created: `kubectl get namespace qdrant`
- [ ] StatefulSet created: `kubectl get sts -n qdrant`
- [ ] Pods are running: `kubectl get pods -n qdrant`
  - [ ] All replicas are running (expected count matches)
  - [ ] All pods have Ready status (should be "1/1")
  - [ ] No pods are in CrashLoopBackOff or Pending state
- [ ] Service created: `kubectl get svc -n qdrant`
  - [ ] Service IP is assigned (not pending)
  - [ ] Correct ports exposed (6333, 6334)
- [ ] Persistent Volumes bound: `kubectl get pvc -n qdrant`
  - [ ] All PVCs are bound to PVs
  - [ ] Storage size matches configuration
- [ ] ConfigMaps created: `kubectl get configmaps -n qdrant`
- [ ] No errors in events: `kubectl describe sts -n qdrant`

### Helm Release
- [ ] Helm release exists: `helm list -n qdrant`
- [ ] Release status is "deployed": `helm status myapp-qdrant -n qdrant`
- [ ] Chart version matches expected: `helm get values myapp-qdrant -n qdrant`

### Pod Health
- [ ] Liveness probe succeeding: `kubectl get pods -n qdrant -o wide`
- [ ] Readiness probe succeeding
- [ ] No pod restart loops
- [ ] CPU/memory usage is reasonable: `kubectl top pods -n qdrant`
- [ ] Pod logs show normal operation: `kubectl logs -n qdrant <pod-name>`

### Connectivity
- [ ] Port-forward works: `kubectl port-forward -n qdrant svc/myapp-qdrant 6333:6333`
- [ ] HTTP health check responds: `curl http://localhost:6333/health`
- [ ] API is accessible: `curl http://localhost:6333/docs` (shows Swagger UI)
- [ ] Service IP is reachable from other pods
- [ ] DNS resolution works: `nslookup myapp-qdrant.qdrant.svc.cluster.local`

### Storage Verification
- [ ] Persistent volumes are created
- [ ] Mounts are visible in pod filesystem
- [ ] Data directory exists: `kubectl exec -n qdrant myapp-qdrant-0 -- ls -la /qdrant/storage`
- [ ] Storage space is sufficient: `kubectl exec -n qdrant myapp-qdrant-0 -- df -h /qdrant/storage`

### Terraform Outputs
- [ ] Get outputs: `terraform output`
- [ ] Verify all expected outputs are present:
  - [ ] `qdrant_namespace` - Correct namespace name
  - [ ] `qdrant_service_name` - Service name
  - [ ] `qdrant_service_cluster_ip` - Internal IP assigned
  - [ ] `qdrant_endpoint` - HTTP endpoint correct
  - [ ] `qdrant_grpc_endpoint` - gRPC endpoint correct
  - [ ] `qdrant_replicas` - Correct replica count
  - [ ] `helm_chart_version` - Version matches
  - [ ] `storage_size` - Size matches configuration

## Security Verification

### Access Control
- [ ] Service type is ClusterIP (no public exposure by default)
- [ ] Namespace is created and isolated
- [ ] RBAC is properly configured
- [ ] Service accounts have minimal required permissions

### Pod Security
- [ ] Pods run as non-root user (uid 1000)
- [ ] No privileged containers
- [ ] Resource limits are set
- [ ] ReadOnlyRootFilesystem is false (Qdrant needs write access)
- [ ] AllowPrivilegeEscalation is false

### Network Security
- [ ] Network Policies are enabled (if required)
- [ ] Ingress is restricted to authorized pods
- [ ] Service is not exposed as LoadBalancer (production check)

## Production-Specific Checks

### High Availability
- [ ] Replica count >= 3 for production
- [ ] Pods are distributed across multiple nodes
- [ ] Pod anti-affinity is configured
- [ ] Each pod has its own PVC

### Backup & Disaster Recovery
- [ ] EBS snapshot schedule is configured (or equivalent)
- [ ] Backup retention policy is set
- [ ] Test backup restoration process
- [ ] Document recovery procedures

### Monitoring
- [ ] CloudWatch logs are aggregated
- [ ] Metric export is configured
- [ ] Alerts are configured for:
  - [ ] High memory usage
  - [ ] High disk usage
  - [ ] Pod restarts
  - [ ] Service unhealthy
- [ ] Dashboard is created for visibility

### Documentation
- [ ] Deployment details are documented
- [ ] Access procedures are documented
- [ ] Rollback procedures are documented
- [ ] Runbook for common issues is created
- [ ] Metrics and logging are documented

## Troubleshooting Checklist

If any verification fails, check:

### Pod Issues
```bash
# Check pod status
kubectl describe pod -n qdrant <pod-name>

# Check recent logs
kubectl logs -n qdrant <pod-name> --tail=50

# Check previous logs (if crashed)
kubectl logs -n qdrant <pod-name> --previous

# Check events
kubectl get events -n qdrant --sort-by='.lastTimestamp'
```

### Storage Issues
```bash
# Check PVC status
kubectl describe pvc -n qdrant

# Check StorageClass
kubectl get storageclass

# Check EBS volume in AWS
aws ec2 describe-volumes --volumes <volume-id>
```

### Helm Issues
```bash
# Check Helm release status
helm status myapp-qdrant -n qdrant

# Get Helm values
helm get values myapp-qdrant -n qdrant

# Get full manifest
helm get manifest myapp-qdrant -n qdrant

# Check Helm history
helm history myapp-qdrant -n qdrant
```

### Network Issues
```bash
# Check service
kubectl get svc -n qdrant -o wide

# Check endpoints
kubectl get endpoints -n qdrant

# Test connectivity
kubectl run -it --rm debug --image=busybox --restart=Never -- \
  wget -O- http://myapp-qdrant.qdrant.svc.cluster.local:6333/health
```

## Sign-Off

- [ ] All pre-deployment checks completed
- [ ] Terraform deployment successful
- [ ] All post-deployment verifications passed
- [ ] Security checks completed
- [ ] Production checks completed (if applicable)
- [ ] Documentation updated
- [ ] Team notified of deployment
- [ ] Baseline monitoring established

**Date:** ________________
**Deployed By:** ________________
**Reviewed By:** ________________
**Environment:** ________________

---

For detailed information, see [README.md](README.md)
