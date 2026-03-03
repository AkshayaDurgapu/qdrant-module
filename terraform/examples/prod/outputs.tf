output "qdrant_namespace" {
  description = "Qdrant deployment namespace"
  value       = module.qdrant.namespace
}

output "qdrant_helm_release" {
  description = "Helm release name"
  value       = module.qdrant.helm_release_name
}

output "qdrant_service_name" {
  description = "Kubernetes service name"
  value       = module.qdrant.service_name
}

output "qdrant_service_cluster_ip" {
  description = "ClusterIP of the service"
  value       = module.qdrant.service_cluster_ip
}

output "qdrant_endpoint" {
  description = "Internal Qdrant HTTP endpoint"
  value       = module.qdrant.qdrant_endpoint_internal
}

output "qdrant_grpc_endpoint" {
  description = "Internal Qdrant gRPC endpoint"
  value       = module.qdrant.qdrant_grpc_endpoint_internal
}

output "qdrant_replicas" {
  description = "Number of Qdrant replicas"
  value       = module.qdrant.replicas
}

output "qdrant_storage_size" {
  description = "Storage size allocated"
  value       = module.qdrant.storage_size
}

output "qdrant_storage_class" {
  description = "StorageClass used"
  value       = module.qdrant.storage_class_name
}

output "qdrant_chart_version" {
  description = "Deployed Qdrant Helm chart version"
  value       = module.qdrant.helm_chart_version
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for Qdrant"
  value       = aws_cloudwatch_log_group.qdrant.name
}

output "deployment_info" {
  description = "Summary of deployment configuration"
  value = {
    Environment     = var.environment
    Cluster         = var.cluster_name
    Namespace       = module.qdrant.namespace
    Replicas        = module.qdrant.replicas
    StorageSize     = module.qdrant.storage_size
    StorageClass    = module.qdrant.storage_class_name
    CPURequest      = var.cpu_request
    MemoryRequest   = var.memory_request
    CPULimit        = var.cpu_limit
    MemoryLimit     = var.memory_limit
    ServiceType     = module.qdrant.service_type
    InternalAddress = module.qdrant.qdrant_endpoint_internal
  }
}
