# Production Qdrant Deployment on EKS

terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.10.0"
    }
  }

  # Uncomment for remote state
  # backend "s3" {
  #   bucket         = "my-terraform-state"
  #   key            = "qdrant/prod/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-locks"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Terraform   = "true"
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Platform-Engineering"
    }
  }
}

data "aws_eks_cluster" "main" {
  name = var.cluster_name
}

data "aws_eks_cluster_auth" "main" {
  name = var.cluster_name
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.main.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.main.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.main.token
}

provider "helm" {
  kubernetes {
    host                   = data.aws_eks_cluster.main.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.main.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.main.token
  }
}

# Production Qdrant deployment
module "qdrant" {
  source = "../../modules/qdrant"

  cluster_name        = var.cluster_name
  namespace           = var.namespace
  environment         = var.environment
  project_name        = var.project_name
  replica_count       = var.replica_count
  persistence_enabled = var.persistence_enabled
  storage_size        = var.storage_size
  storage_class_name  = var.storage_class_name
  service_type        = var.service_type
  cpu_request         = var.cpu_request
  memory_request      = var.memory_request
  cpu_limit           = var.cpu_limit
  memory_limit        = var.memory_limit
  qdrant_version      = var.qdrant_version
  create_namespace    = var.create_namespace

  common_tags = {
    Tier              = "Production"
    CostCenter        = var.cost_center
    DataClassification = var.data_classification
    BackupPolicy      = "Daily"
    SLA               = "99.9%"
  }

  # Production-specific configurations
  helm_values_override = {
    # Add any production-specific overrides here
    # Example: API key, custom config, etc.
  }
}

# CloudWatch Log Group for monitoring
resource "aws_cloudwatch_log_group" "qdrant" {
  name              = "/aws/eks/${var.cluster_name}/qdrant"
  retention_in_days = var.log_retention_days

  tags = {
    Environment = var.environment
    Purpose     = "Qdrant-Logs"
  }
}
