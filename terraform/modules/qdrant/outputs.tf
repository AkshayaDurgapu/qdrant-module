output "namespace" {
  description = "Kubernetes namespace where Qdrant is deployed"
  value       = var.namespace
}

output "helm_release_name" {
  description = "Helm release name"
  value       = helm_release.qdrant.name
}

output "service_name" {
  description = "Kubernetes service name"
  value       = "${local.service_name}"
}

output "service_cluster_ip" {
  description = "Cluster IP of the Qdrant service"
  value = try(
    data.kubernetes_service.qdrant[0].spec[0].cluster_ip,
    "pending"
  )
  depends_on = [helm_release.qdrant]
}

output "service_type" {
  description = "Type of Kubernetes service"
  value       = var.service_type
}

output "replicas" {
  description = "Number of Qdrant replicas deployed"
  value       = var.replica_count
}

output "persistence_enabled" {
  description = "Whether persistence is enabled"
  value       = var.persistence_enabled
}

output "storage_size" {
  description = "Size of persistent volume"
  value       = var.storage_size
}

output "storage_class_name" {
  description = "StorageClass name used for persistence"
  value       = var.storage_class_name
}

output "helm_chart_version" {
  description = "Installed Helm chart version"
  value       = helm_release.qdrant.version
}

output "qdrant_endpoint_internal" {
  description = "Internal Qdrant endpoint (ClusterIP service)"
  value       = "http://${local.service_name}.${var.namespace}.svc.cluster.local:6333"
}

output "qdrant_grpc_endpoint_internal" {
  description = "Internal Qdrant gRPC endpoint"
  value       = "http://${local.service_name}.${var.namespace}.svc.cluster.local:6334"
}

# Data source to fetch service details
data "kubernetes_service" "qdrant" {
  count = 1

  metadata {
    name      = local.service_name
    namespace = var.namespace
  }

  depends_on = [helm_release.qdrant]
}
