locals {
  # Naming convention based on environment and project
  release_name = "${var.project_name}-qdrant"
  service_name = "${var.project_name}-qdrant"

  # Default tags
  common_labels = {
    managed_by  = "terraform"
    environment = var.environment
    project     = var.project_name
  }

  # Merge common tags with provided tags
  all_tags = merge(
    local.common_labels,
    var.common_tags
  )

  # Helm values for Qdrant
  helm_values = {
    # Replica configuration
    replicaCount = var.replica_count

    # StatefulSet specific settings
    statefulset = {
      enabled = true
    }

    # Image configuration
    image = {
      repository = "qdrant/qdrant"
      tag        = var.qdrant_version
      pullPolicy = "IfNotPresent"
    }

    # Service configuration
    service = {
      type = var.service_type
      name = local.service_name
      port = 6333
      # Annotations to prevent external exposure by default
      annotations = var.service_type == "LoadBalancer" ? {} : {
        "service.spec.externalTrafficPolicy" = "Local"
      }
    }

    # Persistence configuration
    persistence = {
      enabled      = var.persistence_enabled
      storageClass = var.storage_class_name
      size         = var.storage_size
      # Use default path from Qdrant Helm chart
      mountPath = "/qdrant/storage"
    }

    # Resource requests and limits
    resources = {
      requests = {
        cpu    = var.cpu_request
        memory = var.memory_request
      }
      limits = {
        cpu    = var.cpu_limit
        memory = var.memory_limit
      }
    }

    # Pod annotations for tagging
    podAnnotations = {
      "environment"  = var.environment
      "project"      = var.project_name
      "managed_by"   = "terraform"
      "deployed_at"  = timestamp()
    }

    # Labels
    labels = local.all_tags

    # Security context
    securityContext = {
      runAsNonRoot = true
      runAsUser    = 1000
      fsGroup      = 1000
    }

    # Pod security standards
    podSecurityPolicy = {
      enabled = false
    }

    # Health checks
    livenessProbe = {
      enabled = true
      httpGet = {
        path = "/health"
        port = 6333
      }
      initialDelaySeconds = 30
      periodSeconds       = 10
      timeoutSeconds      = 5
      failureThreshold    = 3
    }

    readinessProbe = {
      enabled = true
      httpGet = {
        path = "/read_only"
        port = 6333
      }
      initialDelaySeconds = 10
      periodSeconds       = 5
      timeoutSeconds      = 5
      failureThreshold    = 3
    }

    # Node affinity (optional - can be used for specific node groups)
    affinity = {
      podAntiAffinity = {
        preferredDuringSchedulingIgnoredDuringExecution = [
          {
            weight = 100
            podAffinityTerm = {
              labelSelector = {
                matchExpressions = [
                  {
                    key      = "app.kubernetes.io/name"
                    operator = "In"
                    values   = ["qdrant"]
                  }
                ]
              }
              topologyKey = "kubernetes.io/hostname"
            }
          }
        ]
      }
    }
  }
}

# Create namespace
resource "kubernetes_namespace" "qdrant" {
  count = var.create_namespace ? 1 : 0

  metadata {
    name = var.namespace

    labels = merge(
      local.all_tags,
      {
        name = var.namespace
      }
    )
  }
}

# Deploy Qdrant using Helm
resource "helm_release" "qdrant" {
  name             = local.release_name
  namespace        = var.namespace
  create_namespace = var.create_namespace
  chart            = "qdrant"
  repository       = "https://qdrant.to/helm"
  version          = var.qdrant_version
  wait             = true
  timeout          = 600

  # Merge default values with overrides
  values = [
    yamlencode(merge(
      local.helm_values,
      var.helm_values_override
    ))
  ]

  # Ensure namespace is created first if specified
  depends_on = var.create_namespace ? [
    kubernetes_namespace.qdrant
  ] : []
}

# Wait for StatefulSet to be ready
resource "null_resource" "wait_for_statefulset" {
  triggers = {
    helm_release = helm_release.qdrant.id
  }

  provisioner "local-exec" {
    command = "kubectl rollout status statefulset/${local.service_name} -n ${var.namespace} --timeout=10m"
  }

  depends_on = [helm_release.qdrant]
}
