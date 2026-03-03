variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Name of the existing EKS cluster"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace"
  type        = string
  default     = "qdrant"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "myapp"
}

variable "replica_count" {
  description = "Number of Qdrant replicas"
  type        = number
  default     = 3

  validation {
    condition     = var.replica_count >= 3 && var.replica_count <= 10
    error_message = "Production should have at least 3 replicas."
  }
}

variable "persistence_enabled" {
  description = "Enable persistent storage (required for production)"
  type        = bool
  default     = true
}

variable "storage_size" {
  description = "Size of persistent volume"
  type        = string
  default     = "200Gi"
}

variable "storage_class_name" {
  description = "StorageClass name for EBS (production should use ebs-sc-prod)"
  type        = string
  default     = "ebs-sc-prod"
}

variable "service_type" {
  description = "Kubernetes service type"
  type        = string
  default     = "ClusterIP"

  validation {
    condition     = var.service_type == "ClusterIP"
    error_message = "Production should use ClusterIP (no public exposure)."
  }
}

variable "cpu_request" {
  description = "CPU request for Qdrant"
  type        = string
  default     = "2000m"
}

variable "memory_request" {
  description = "Memory request for Qdrant"
  type        = string
  default     = "4Gi"
}

variable "cpu_limit" {
  description = "CPU limit for Qdrant"
  type        = string
  default     = "4000m"
}

variable "memory_limit" {
  description = "Memory limit for Qdrant"
  type        = string
  default     = "8Gi"
}

variable "qdrant_version" {
  description = "Qdrant Helm chart version"
  type        = string
  default     = "0.7.0"
}

variable "create_namespace" {
  description = "Create namespace"
  type        = bool
  default     = true
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "Engineering"
}

variable "data_classification" {
  description = "Data classification level"
  type        = string
  default     = "Internal"

  validation {
    condition     = contains(["Public", "Internal", "Confidential", "Restricted"], var.data_classification)
    error_message = "Data classification must be one of: Public, Internal, Confidential, Restricted."
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 30
}
