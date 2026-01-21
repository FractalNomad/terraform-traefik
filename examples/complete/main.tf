terraform {
  required_version = ">= 1.0"
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

provider "kubectl" {
  config_path = "~/.kube/config"
}

module "traefik" {
  source = "../../traefik"

  # Release configuration
  release_name  = "traefik"
  chart_version = "33.2.1"
  namespace     = "traefik"
  timeout       = 600
  atomic        = true

  # Pod security configuration
  pod_security_enforce = "privileged"
  pod_security_warn    = "privileged"
  pod_security_audit   = "privileged"

  # Service configuration
  service_type = "LoadBalancer"
  service_annotations = {
    "metallb.universe.tf/address-pool" = "traefik-pool"
  }
  external_traffic_policy = "Local"

  # IngressClass configuration
  ingress_class_enabled    = true
  ingress_class_is_default = true

  # Entry points configuration
  entry_points = {
    traefik = {
      port     = 9000
      expose   = false
      protocol = "TCP"
    }
    web = {
      port         = 8000
      exposed_port = 80
      protocol     = "TCP"
      http_redirections = {
        entry_point_to = "websecure"
        scheme         = "https"
      }
    }
    websecure = {
      port         = 8443
      exposed_port = 443
      protocol     = "TCP"
      tls_enabled  = true
    }
    metrics = {
      port     = 9100
      protocol = "TCP"
    }
  }

  # Metrics configuration
  enable_metrics      = true
  metrics_entry_point = "metrics"

  # Logging configuration
  log_level          = "INFO"
  enable_access_logs = true

  # Dashboard configuration
  enable_dashboard = false

  # Gateway API (experimental)
  enable_gateway_api = false

  # Large upload middleware
  enable_large_upload_middleware       = true
  large_upload_max_request_body_bytes  = 10737418240 # 10GB
  large_upload_mem_request_body_bytes  = 2097152     # 2MB
  large_upload_max_response_body_bytes = 10737418240 # 10GB
  large_upload_mem_response_body_bytes = 2097152     # 2MB

  # Additional Helm values (merged with module defaults)
  additional_helm_values = {
    deployment = {
      replicas = 3
    }
    resources = {
      requests = {
        cpu    = "100m"
        memory = "128Mi"
      }
      limits = {
        cpu    = "1000m"
        memory = "1Gi"
      }
    }
  }
}

output "traefik_namespace" {
  description = "Namespace where Traefik is deployed"
  value       = module.traefik.namespace
}

output "traefik_release" {
  description = "Helm release name"
  value       = module.traefik.release_name
}

output "traefik_version" {
  description = "Traefik chart version deployed"
  value       = module.traefik.chart_version
}

output "traefik_service" {
  description = "Main Traefik service name"
  value       = module.traefik.service_name
}
