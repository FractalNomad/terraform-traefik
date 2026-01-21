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
}

output "traefik_namespace" {
  value = module.traefik.namespace
}

output "traefik_service" {
  value = module.traefik.service_name
}
