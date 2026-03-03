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
  description = "ClusterIP of the Qdrant service"
  value       = module.qdrant.service_cluster_ip
}

output "qdrant_endpoint" {
  description = "Internal Qdrant endpoint"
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

output "qdrant_chart_version" {
  description = "Deployed Qdrant Helm chart version"
  value       = module.qdrant.helm_chart_version
}
