# Pre-create and label the namespace for Traefik
resource "kubectl_manifest" "traefik_namespace" {
  yaml_body = <<-YAML
    apiVersion: v1
    kind: Namespace
    metadata:
      name: ${var.namespace}
      labels:
        pod-security.kubernetes.io/enforce: "${var.pod_security_enforce}"
        pod-security.kubernetes.io/enforce-version: "latest"
        pod-security.kubernetes.io/warn: "${var.pod_security_warn}"
        pod-security.kubernetes.io/warn-version: "latest"
        pod-security.kubernetes.io/audit: "${var.pod_security_audit}"
        pod-security.kubernetes.io/audit-version: "latest"
  YAML
}

# Install Traefik Ingress Controller via Helm
resource "helm_release" "traefik" {
  name             = var.release_name
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = false
  timeout          = var.timeout
  atomic           = var.atomic
  cleanup_on_fail  = var.cleanup_on_fail

  values = [
    yamlencode(local.helm_values)
  ]

  depends_on = [
    kubectl_manifest.traefik_namespace
  ]
}

# Traefik Middleware for Large File Uploads
resource "kubectl_manifest" "traefik_large_upload_middleware" {
  count = var.enable_large_upload_middleware ? 1 : 0

  yaml_body = <<-YAML
    apiVersion: traefik.io/v1alpha1
    kind: Middleware
    metadata:
      name: large-upload
      namespace: ${var.namespace}
    spec:
      buffering:
        maxRequestBodyBytes: ${var.large_upload_max_request_body_bytes}
        memRequestBodyBytes: ${var.large_upload_mem_request_body_bytes}
        maxResponseBodyBytes: ${var.large_upload_max_response_body_bytes}
        memResponseBodyBytes: ${var.large_upload_mem_response_body_bytes}
  YAML

  depends_on = [
    helm_release.traefik,
    kubectl_manifest.traefik_namespace
  ]
}

# Additional LoadBalancer Services
resource "kubectl_manifest" "additional_services" {
  for_each = var.additional_services

  yaml_body = <<-YAML
    apiVersion: v1
    kind: Service
    metadata:
      name: ${each.value.name}
      namespace: ${var.namespace}
      labels:
        app.kubernetes.io/name: traefik
        app.kubernetes.io/instance: ${var.release_name}-traefik
      annotations: ${yamlencode(each.value.annotations)}
    spec:
      type: LoadBalancer
      externalTrafficPolicy: ${each.value.external_traffic_policy}
      selector:
        app.kubernetes.io/name: traefik
        app.kubernetes.io/instance: ${var.release_name}-traefik
      ports:
        ${yamlencode(each.value.ports)}
  YAML

  depends_on = [
    helm_release.traefik
  ]
}
