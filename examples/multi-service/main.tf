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

  namespace     = "traefik"
  chart_version = "33.2.1"
  service_type  = "LoadBalancer"

  service_annotations = {
    "metallb.universe.tf/address-pool" = "main-pool"
  }

  external_traffic_policy = "Local"

  # Custom entry points for different services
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
    # Unifi-specific entry points
    unifi-http = {
      port         = 8001
      exposed_port = 80
      protocol     = "TCP"
    }
    unifi-https = {
      port         = 8444
      exposed_port = 443
      protocol     = "TCP"
      tls_enabled  = true
    }
    unifi-inform = {
      port         = 8080
      exposed_port = 8080
      protocol     = "TCP"
    }
    unifi-stun = {
      port         = 3478
      exposed_port = 3478
      protocol     = "UDP"
    }
    unifi-discovery = {
      port         = 10001
      exposed_port = 10001
      protocol     = "UDP"
    }
    # Forgejo-specific entry points
    forgejo-http = {
      port         = 8002
      exposed_port = 80
      protocol     = "TCP"
    }
    forgejo-https = {
      port         = 8445
      exposed_port = 443
      protocol     = "TCP"
      tls_enabled  = true
    }
    forgejo-ssh = {
      port         = 2222
      exposed_port = 22
      protocol     = "TCP"
    }
  }

  # Additional LoadBalancer services with dedicated IPs
  additional_services = {
    unifi = {
      name = "traefik-unifi"
      annotations = {
        "metallb.universe.tf/address-pool" = "dedicated-pool"
      }
      external_traffic_policy = "Local"
      ports = [
        {
          name       = "unifi-http"
          port       = "80"
          targetPort = "unifi-http"
          protocol   = "TCP"
        },
        {
          name       = "unifi-https"
          port       = "443"
          targetPort = "unifi-https"
          protocol   = "TCP"
        },
        {
          name       = "unifi-inform"
          port       = "8080"
          targetPort = "unifi-inform"
          protocol   = "TCP"
        },
        {
          name       = "unifi-stun"
          port       = "3478"
          targetPort = "unifi-stun"
          protocol   = "UDP"
        },
        {
          name       = "unifi-discovery"
          port       = "10001"
          targetPort = "unifi-discovery"
          protocol   = "UDP"
        }
      ]
    }
    forgejo = {
      name = "traefik-forgejo"
      annotations = {
        "metallb.universe.tf/address-pool" = "dedicated-pool"
      }
      external_traffic_policy = "Local"
      ports = [
        {
          name       = "forgejo-http"
          port       = "80"
          targetPort = "forgejo-http"
          protocol   = "TCP"
        },
        {
          name       = "forgejo-https"
          port       = "443"
          targetPort = "forgejo-https"
          protocol   = "TCP"
        },
        {
          name       = "forgejo-ssh"
          port       = "22"
          targetPort = "forgejo-ssh"
          protocol   = "TCP"
        }
      ]
    }
  }

  enable_large_upload_middleware = true
}

output "traefik_namespace" {
  value = module.traefik.namespace
}

output "traefik_service" {
  value = module.traefik.service_name
}

output "additional_services" {
  value = module.traefik.additional_service_names
}
