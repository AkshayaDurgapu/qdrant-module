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
  description = "Kubernetes namespace for Qdrant deployment"
  type        = string
  default     = "qdrant"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "myapp"
}

variable "replica_count" {
  description = "Number of Qdrant replicas"
  type        = number
  default     = 1
}

variable "persistence_enabled" {
  description = "Enable persistent storage"
  type        = bool
  default     = true
}

variable "storage_size" {
  description = "Size of persistent volume"
  type        = string
  default     = "20Gi"
}

variable "storage_class_name" {
  description = "StorageClass name for EBS"
  type        = string
  default     = "gp3"
}

variable "service_type" {
  description = "Kubernetes service type"
  type        = string
  default     = "ClusterIP"
}

variable "cpu_request" {
  description = "CPU request for Qdrant"
  type        = string
  default     = "250m"
}

variable "memory_request" {
  description = "Memory request for Qdrant"
  type        = string
  default     = "512Mi"
}

variable "cpu_limit" {
  description = "CPU limit for Qdrant"
  type        = string
  default     = "1000m"
}

variable "memory_limit" {
  description = "Memory limit for Qdrant"
  type        = string
  default     = "2Gi"
}

variable "qdrant_version" {
  description = "Qdrant Helm chart version"
  type        = string
  default     = "0.7.0"
}

variable "create_namespace" {
  description = "Create namespace if it does not exist"
  type        = bool
  default     = true
}
