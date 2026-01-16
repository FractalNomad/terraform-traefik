locals {
  # Build entry points configuration for Helm values
  ports_config = {
    for name, config in var.entry_points : name => merge(
      {
        port     = config.port
        protocol = config.protocol
      },
      config.exposed_port != null ? { exposedPort = config.exposed_port } : {},
      config.expose != null ? { expose = { default = config.expose } } : {},
      config.tls_enabled ? { tls = { enabled = true } } : {},
      config.http_redirections != null ? {
        http = {
          redirections = {
            entryPoint = {
              to     = config.http_redirections.entry_point_to
              scheme = config.http_redirections.scheme
            }
          }
        }
      } : {}
    )
  }

  # OpenTelemetry configuration
  otel_metrics_config = var.enable_otel_metrics && var.otel_metrics_endpoint != "" ? {
    otlp = var.otel_protocol == "http" ? {
      http = merge(
        {
          endpoint = var.otel_metrics_endpoint
        },
        length(var.otel_headers) > 0 ? { headers = var.otel_headers } : {},
        var.otel_tls_enabled ? {
          tls = {
            insecureSkipVerify = var.otel_tls_insecure_skip_verify
          }
        } : {}
      )
      } : {
      grpc = merge(
        {
          endpoint = var.otel_metrics_endpoint
        },
        length(var.otel_headers) > 0 ? { headers = var.otel_headers } : {},
        var.otel_tls_enabled ? {
          tls = {
            insecureSkipVerify = var.otel_tls_insecure_skip_verify
          }
        } : {}
      )
    }
    addEntryPointsLabels = var.otel_metrics_add_entrypoints_labels
    addRoutersLabels     = var.otel_metrics_add_routers_labels
    addServicesLabels    = var.otel_metrics_add_services_labels
  } : null

  otel_tracing_config = var.enable_otel_tracing && var.otel_tracing_endpoint != "" ? {
    otlp = var.otel_protocol == "http" ? {
      http = merge(
        {
          endpoint = var.otel_tracing_endpoint
        },
        length(var.otel_headers) > 0 ? { headers = var.otel_headers } : {},
        var.otel_tls_enabled ? {
          tls = {
            insecureSkipVerify = var.otel_tls_insecure_skip_verify
          }
        } : {}
      )
      } : {
      grpc = merge(
        {
          endpoint = var.otel_tracing_endpoint
        },
        length(var.otel_headers) > 0 ? { headers = var.otel_headers } : {},
        var.otel_tls_enabled ? {
          tls = {
            insecureSkipVerify = var.otel_tls_insecure_skip_verify
          }
        } : {}
      )
    }
    sampleRate             = var.otel_sample_rate
    captureRequestHeaders  = length(var.otel_tracing_capture_request_headers) > 0 ? var.otel_tracing_capture_request_headers : null
    captureResponseHeaders = length(var.otel_tracing_capture_response_headers) > 0 ? var.otel_tracing_capture_response_headers : null
  } : null

  # Base Helm values
  base_helm_values = {
    # Set Traefik as default IngressClass
    ingressClass = {
      enabled        = var.ingress_class_enabled
      isDefaultClass = var.ingress_class_is_default
    }

    # Service configuration
    service = {
      enabled     = true
      type        = var.service_type
      annotations = var.service_annotations
      spec = {
        externalTrafficPolicy = var.external_traffic_policy
      }
    }

    # Entry points configuration
    ports = local.ports_config

    # Metrics configuration (Prometheus and/or OpenTelemetry)
    metrics = merge(
      var.enable_metrics ? {
        prometheus = {
          enabled    = true
          entryPoint = var.metrics_entry_point
        }
      } : {},
      local.otel_metrics_config != null ? { otlp = local.otel_metrics_config } : {}
    )

    # Tracing configuration (OpenTelemetry)
    tracing = local.otel_tracing_config != null ? local.otel_tracing_config : null

    # Logging configuration
    logs = {
      general = {
        level = var.log_level
      }
      access = {
        enabled = var.enable_access_logs
      }
    }

    # Gateway API support (experimental)
    experimental = {
      gateway = {
        enabled = var.enable_gateway_api
      }
    }

    # Dashboard configuration
    ingressRoute = {
      dashboard = {
        enabled = var.enable_dashboard
      }
    }
  }

  # Merge base values with user-provided additional values
  helm_values = merge(local.base_helm_values, var.additional_helm_values)
}
