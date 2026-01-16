# Helm Release Configuration
variable "release_name" {
  description = "Name of the Helm release"
  type        = string
  default     = "traefik"
}

variable "chart_version" {
  description = "Version of the Traefik Helm chart"
  type        = string
  default     = "33.2.1"
}

variable "namespace" {
  description = "Namespace to install Traefik into"
  type        = string
  default     = "traefik"
}

variable "timeout" {
  description = "Time in seconds to wait for Helm operations"
  type        = number
  default     = 300
}

variable "atomic" {
  description = "If set, installation process purges chart on fail"
  type        = bool
  default     = true
}

variable "cleanup_on_fail" {
  description = "Allow deletion of new resources created in this upgrade when upgrade fails"
  type        = bool
  default     = true
}

# Pod Security Configuration
variable "pod_security_enforce" {
  description = "Pod security enforcement level"
  type        = string
  default     = "privileged"
  validation {
    condition     = contains(["privileged", "baseline", "restricted"], var.pod_security_enforce)
    error_message = "Must be one of: privileged, baseline, restricted"
  }
}

variable "pod_security_warn" {
  description = "Pod security warning level"
  type        = string
  default     = "privileged"
  validation {
    condition     = contains(["privileged", "baseline", "restricted"], var.pod_security_warn)
    error_message = "Must be one of: privileged, baseline, restricted"
  }
}

variable "pod_security_audit" {
  description = "Pod security audit level"
  type        = string
  default     = "privileged"
  validation {
    condition     = contains(["privileged", "baseline", "restricted"], var.pod_security_audit)
    error_message = "Must be one of: privileged, baseline, restricted"
  }
}

# Service Configuration
variable "service_type" {
  description = "Kubernetes service type (LoadBalancer or NodePort)"
  type        = string
  default     = "LoadBalancer"
  validation {
    condition     = contains(["LoadBalancer", "NodePort", "ClusterIP"], var.service_type)
    error_message = "Must be one of: LoadBalancer, NodePort, ClusterIP"
  }
}

variable "service_annotations" {
  description = "Annotations to add to the Traefik service"
  type        = map(string)
  default     = {}
}

variable "external_traffic_policy" {
  description = "External traffic policy (Local or Cluster)"
  type        = string
  default     = "Local"
  validation {
    condition     = contains(["Local", "Cluster"], var.external_traffic_policy)
    error_message = "Must be one of: Local, Cluster"
  }
}

# IngressClass Configuration
variable "ingress_class_enabled" {
  description = "Enable IngressClass creation"
  type        = bool
  default     = true
}

variable "ingress_class_is_default" {
  description = "Set Traefik as the default IngressClass"
  type        = bool
  default     = true
}

# Entry Points Configuration
variable "entry_points" {
  description = "Map of entry point configurations"
  type = map(object({
    port         = number
    exposed_port = optional(number)
    protocol     = string
    expose       = optional(bool, true)
    tls_enabled  = optional(bool, false)
    http_redirections = optional(object({
      entry_point_to = optional(string)
      scheme         = optional(string)
    }))
  }))
  default = {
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
}

# Metrics Configuration
variable "enable_metrics" {
  description = "Enable Prometheus metrics"
  type        = bool
  default     = true
}

variable "metrics_entry_point" {
  description = "Entry point to use for metrics"
  type        = string
  default     = "metrics"
}

# Logging Configuration
variable "log_level" {
  description = "Log level (DEBUG, INFO, WARN, ERROR, FATAL, PANIC)"
  type        = string
  default     = "INFO"
  validation {
    condition     = contains(["DEBUG", "INFO", "WARN", "ERROR", "FATAL", "PANIC"], var.log_level)
    error_message = "Must be one of: DEBUG, INFO, WARN, ERROR, FATAL, PANIC"
  }
}

variable "enable_access_logs" {
  description = "Enable access logs"
  type        = bool
  default     = true
}

# Dashboard Configuration
variable "enable_dashboard" {
  description = "Enable the Traefik dashboard (IngressRoute)"
  type        = bool
  default     = false
}

# Gateway API Configuration
variable "enable_gateway_api" {
  description = "Enable experimental Gateway API support"
  type        = bool
  default     = false
}

# Large Upload Middleware Configuration
variable "enable_large_upload_middleware" {
  description = "Enable large upload middleware"
  type        = bool
  default     = true
}

variable "large_upload_max_request_body_bytes" {
  description = "Maximum request body size in bytes for large uploads"
  type        = number
  default     = 10737418240 # 10GB
}

variable "large_upload_mem_request_body_bytes" {
  description = "Memory limit for request body buffering in bytes"
  type        = number
  default     = 2097152 # 2MB
}

variable "large_upload_max_response_body_bytes" {
  description = "Maximum response body size in bytes for large uploads"
  type        = number
  default     = 10737418240 # 10GB
}

variable "large_upload_mem_response_body_bytes" {
  description = "Memory limit for response body buffering in bytes"
  type        = number
  default     = 2097152 # 2MB
}

# Additional Services Configuration
variable "additional_services" {
  description = "Map of additional LoadBalancer services to create"
  type = map(object({
    name                    = string
    annotations             = map(string)
    external_traffic_policy = string
    ports                   = list(map(string))
  }))
  default = {}
}

# OpenTelemetry Configuration
variable "enable_otel_metrics" {
  description = "Enable OpenTelemetry metrics export"
  type        = bool
  default     = false
}

variable "enable_otel_tracing" {
  description = "Enable OpenTelemetry tracing"
  type        = bool
  default     = false
}

variable "otel_metrics_endpoint" {
  description = "OpenTelemetry metrics collector endpoint (e.g., http://otel-collector:4318/v1/metrics)"
  type        = string
  default     = ""
}

variable "otel_tracing_endpoint" {
  description = "OpenTelemetry tracing collector endpoint (e.g., http://otel-collector:4318/v1/traces)"
  type        = string
  default     = ""
}

variable "otel_protocol" {
  description = "Protocol for OTEL communication (http or grpc)"
  type        = string
  default     = "http"
  validation {
    condition     = contains(["http", "grpc"], var.otel_protocol)
    error_message = "Must be 'http' or 'grpc'"
  }
}

variable "otel_sample_rate" {
  description = "Tracing sample rate (0.0 to 1.0, where 1.0 = 100%)"
  type        = number
  default     = 1.0
  validation {
    condition     = var.otel_sample_rate >= 0.0 && var.otel_sample_rate <= 1.0
    error_message = "Sample rate must be between 0.0 and 1.0"
  }
}

variable "otel_tls_enabled" {
  description = "Enable TLS for OTEL collector connection"
  type        = bool
  default     = false
}

variable "otel_tls_insecure_skip_verify" {
  description = "Skip TLS certificate verification for OTEL collector"
  type        = bool
  default     = false
}

variable "otel_headers" {
  description = "Custom HTTP headers for OTEL collector requests"
  type        = map(string)
  default     = {}
}

variable "otel_metrics_add_entrypoints_labels" {
  description = "Enable entrypoints labels in OTEL metrics"
  type        = bool
  default     = true
}

variable "otel_metrics_add_routers_labels" {
  description = "Enable routers labels in OTEL metrics"
  type        = bool
  default     = false
}

variable "otel_metrics_add_services_labels" {
  description = "Enable services labels in OTEL metrics"
  type        = bool
  default     = true
}

variable "otel_tracing_capture_request_headers" {
  description = "List of request headers to capture in traces"
  type        = list(string)
  default     = []
}

variable "otel_tracing_capture_response_headers" {
  description = "List of response headers to capture in traces"
  type        = list(string)
  default     = []
}

# Additional Helm Values
variable "additional_helm_values" {
  description = "Additional Helm values to merge with the default configuration"
  type        = any
  default     = {}
}
