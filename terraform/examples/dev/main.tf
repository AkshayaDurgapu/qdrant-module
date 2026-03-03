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

  # Uncomment the following block to enable remote state management
  # backend "s3" {
  #   bucket         = "your-terraform-state-bucket"
  #   key            = "qdrant/dev/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Terraform   = "true"
      Environment = var.environment
      Project     = var.project_name
    }
  }
}

# Configure Kubernetes provider to use the existing EKS cluster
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

# Deploy Qdrant module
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
    ManagedBy   = "Terraform"
    CostCenter  = "Engineering"
    Department  = "Platform"
  }

  # Optional: Override Helm values if needed
  # helm_values_override = {
  #   image = {
  #     tag = "v1.8.0"
  #   }
  # }
}
