output "namespace" {
  description = "Namespace where Traefik is installed"
  value       = var.namespace
}

output "release_name" {
  description = "Name of the Helm release"
  value       = helm_release.traefik.name
}

output "chart_version" {
  description = "Version of the Traefik chart deployed"
  value       = helm_release.traefik.version
}

output "service_name" {
  description = "Name of the Traefik service"
  value       = "${var.release_name}-traefik"
}

output "additional_service_names" {
  description = "Names of additional LoadBalancer services created"
  value       = [for k, v in var.additional_services : v.name]
}
