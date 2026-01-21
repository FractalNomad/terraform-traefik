# Terraform Traefik Module

A reusable Terraform module for deploying the official Traefik Helm chart to many types of Kubernetes cluster (AKS, EKS, DOKS, Talos, etc.).

## Features

-  Deploy Traefik ingress controller to any Kubernetes cluster
-  Highly configurable with sensible defaults
-  Pod Security Standards support
-  Built-in Prometheus metrics support
-  OpenTelemetry support for metrics and tracing
-  Flexible entry point configuration
-  Support for multiple LoadBalancer services
-  Large file upload middleware included
-  IngressClass management

## Requirements

- Terraform >= 1.0
- Kubernetes cluster (any flavor: AKS, EKS, DOKS, Talos, etc.)
- Helm provider >= 2.0
- kubectl provider >= 1.14

## Provider Configuration

**Important**: This module requires pre-configured `helm` and `kubectl` providers. Configure them in your root module before calling this module.

### Using kubeconfig file

```hcl
provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
    # Or specify a custom path
    # config_path = "/path/to/kubeconfig"
  }
}

provider "kubectl" {
  config_path = "~/.kube/config"
}
```

### Using explicit credentials (EKS example)

```hcl
data "aws_eks_cluster" "cluster" {
  name = "my-cluster"
}

data "aws_eks_cluster_auth" "cluster" {
  name = "my-cluster"
}

provider "helm" {
  kubernetes {
    host                   = data.aws_eks_cluster.cluster.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.cluster.token
  }
}

provider "kubectl" {
  host                   = data.aws_eks_cluster.cluster.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.cluster.token
  load_config_file       = false
}
```

### Using in-cluster configuration

```hcl
provider "helm" {
  kubernetes {
    host                   = var.kubernetes_host
    token                  = var.kubernetes_token
    cluster_ca_certificate = var.kubernetes_ca_cert
  }
}

provider "kubectl" {
  host                   = var.kubernetes_host
  token                  = var.kubernetes_token
  cluster_ca_certificate = var.kubernetes_ca_cert
  load_config_file       = false
}
```

## Usage

### Basic Example

```hcl
# Configure providers (required)
provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

provider "kubectl" {
  config_path = "~/.kube/config"
}

# Deploy Traefik
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace     = "traefik"
  chart_version = "33.2.1"
  service_type  = "LoadBalancer"
}
```

### With MetalLB

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace      = "traefik"
  chart_version  = "33.2.1"
  service_type   = "LoadBalancer"

  service_annotations = {
    "metallb.universe.tf/address-pool" = "traefik-pool"
  }
}
```

### Custom Entry Points

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace      = "traefik"
  chart_version  = "33.2.1"

  entry_points = {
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
    custom-app = {
      port         = 8080
      exposed_port = 8080
      protocol     = "TCP"
    }
  }
}
```

### Multiple LoadBalancer Services

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace      = "traefik"
  chart_version  = "33.2.1"
  service_type   = "LoadBalancer"

  # Main Traefik service
  service_annotations = {
    "metallb.universe.tf/address-pool" = "main-pool"
  }

  # Additional services for dedicated IPs
  additional_services = {
    app = {
      name = "traefik-app"
      annotations = {
        "metallb.universe.tf/address-pool" = "dedicated-pool"
      }
      external_traffic_policy = "Local"
      ports = [
        {
          name       = "app-http"
          port       = 80
          targetPort = "app-http"
          protocol   = "TCP"
        },
        {
          name       = "app-https"
          port       = 443
          targetPort = "app-https"
          protocol   = "TCP"
        },
        {
          name       = "app-inform"
          port       = 8080
          targetPort = "app-inform"
          protocol   = "TCP"
        },
        {
          name       = "app-stun"
          port       = 3478
          targetPort = "app-stun"
          protocol   = "UDP"
        }
      ]
    }
  }
}
```

### Complete Example with All Options

See [examples/complete](./examples/complete) for a full configuration example.

## Cloud Platform Examples

### AWS EKS with Network Load Balancer

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  service_type = "LoadBalancer"
  service_annotations = {
    "service.beta.kubernetes.io/aws-load-balancer-type"   = "nlb"
    "service.beta.kubernetes.io/aws-load-balancer-scheme" = "internet-facing"
  }
}
```

See [examples/aws-eks](./examples/aws-eks) for complete AWS EKS configuration.

### Azure AKS with Azure Load Balancer

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  service_type = "LoadBalancer"
  service_annotations = {
    "service.beta.kubernetes.io/azure-dns-label-name" = "my-traefik-ingress"
  }
}
```

See [examples/azure-aks](./examples/azure-aks) for complete Azure AKS configuration.

### DigitalOcean Kubernetes (DOKS)

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  service_type = "LoadBalancer"
  service_annotations = {
    "service.beta.kubernetes.io/do-loadbalancer-algorithm" = "least_connections"
  }
}
```

See [examples/digitalocean-doks](./examples/digitalocean-doks) for complete DOKS configuration.

## OpenTelemetry Support

### Enable OpenTelemetry Metrics and Tracing

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace     = "traefik"
  chart_version = "33.2.1"

  # OpenTelemetry Configuration
  enable_otel_metrics   = true
  enable_otel_tracing   = true
  otel_metrics_endpoint = "http://otel-collector.observability:4318/v1/metrics"
  otel_tracing_endpoint = "http://otel-collector.observability:4318/v1/traces"
  otel_protocol         = "http"  # or "grpc"
  otel_sample_rate      = 1.0     # 100% sampling
}
```

### OpenTelemetry with Custom Headers and TLS

```hcl
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  namespace = "traefik"

  # OpenTelemetry with advanced options
  enable_otel_metrics   = true
  enable_otel_tracing   = true
  otel_metrics_endpoint = "https://otel-collector.example.com:4318/v1/metrics"
  otel_tracing_endpoint = "https://otel-collector.example.com:4318/v1/traces"
  otel_protocol         = "http"
  
  # TLS Configuration
  otel_tls_enabled              = true
  otel_tls_insecure_skip_verify = false
  
  # Custom headers (e.g., for authentication)
  otel_headers = {
    "Authorization" = "Bearer token123"
    "X-Custom-Header" = "value"
  }
  
  # Tracing options
  otel_sample_rate = 0.1  # 10% sampling
  otel_tracing_capture_request_headers = [
    "User-Agent",
    "X-Request-Id"
  ]
  otel_tracing_capture_response_headers = [
    "X-Response-Time"
  ]
  
  # Metrics labels
  otel_metrics_add_entrypoints_labels = true
  otel_metrics_add_services_labels    = true
  otel_metrics_add_routers_labels     = false
}
```

### Complete Setup with OpenTelemetry Collector

```hcl
# Deploy OpenTelemetry Collector
resource "helm_release" "otel_collector" {
  name       = "opentelemetry-collector"
  repository = "https://open-telemetry.github.io/opentelemetry-helm-charts"
  chart      = "opentelemetry-collector"
  namespace  = "observability"
  create_namespace = true

  values = [yamlencode({
    mode = "deployment"
    config = {
      receivers = {
        otlp = {
          protocols = {
            http = { endpoint = "0.0.0.0:4318" }
            grpc = { endpoint = "0.0.0.0:4317" }
          }
        }
      }
      exporters = {
        prometheus = {
          endpoint = "0.0.0.0:8889"
        }
        jaeger = {
          endpoint = "jaeger-collector:14250"
        }
      }
      service = {
        pipelines = {
          metrics = {
            receivers = ["otlp"]
            exporters = ["prometheus"]
          }
          traces = {
            receivers = ["otlp"]
            exporters = ["jaeger"]
          }
        }
      }
    }
  })]
}

# Deploy Traefik with OTEL
module "traefik" {
  source = "github.com/fractalnomad/terraform-traefik"

  enable_otel_metrics   = true
  enable_otel_tracing   = true
  otel_metrics_endpoint = "http://opentelemetry-collector.observability:4318/v1/metrics"
  otel_tracing_endpoint = "http://opentelemetry-collector.observability:4318/v1/traces"

  depends_on = [helm_release.otel_collector]
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| release_name | Name of the Helm release | `string` | `"traefik"` | no |
| chart_version | Version of the Traefik Helm chart | `string` | `"33.2.1"` | no |
| namespace | Namespace to install Traefik into | `string` | `"traefik"` | no |
| service_type | Kubernetes service type | `string` | `"LoadBalancer"` | no |
| service_annotations | Annotations to add to the Traefik service | `map(string)` | `{}` | no |
| external_traffic_policy | External traffic policy | `string` | `"Local"` | no |
| ingress_class_enabled | Enable IngressClass creation | `bool` | `true` | no |
| ingress_class_is_default | Set Traefik as the default IngressClass | `bool` | `true` | no |
| entry_points | Map of entry point configurations | `map(object)` | See variables.tf | no |
| enable_metrics | Enable Prometheus metrics | `bool` | `true` | no |
| enable_otel_metrics | Enable OpenTelemetry metrics | `bool` | `false` | no |
| enable_otel_tracing | Enable OpenTelemetry tracing | `bool` | `false` | no |
| otel_metrics_endpoint | OTEL metrics collector endpoint | `string` | `""` | no |
| otel_tracing_endpoint | OTEL tracing collector endpoint | `string` | `""` | no |
| otel_protocol | OTEL protocol (http or grpc) | `string` | `"http"` | no |
| otel_sample_rate | Tracing sample rate (0.0-1.0) | `number` | `1.0` | no |
| log_level | Log level | `string` | `"INFO"` | no |
| enable_access_logs | Enable access logs | `bool` | `true` | no |
| enable_dashboard | Enable the Traefik dashboard | `bool` | `false` | no |
| enable_large_upload_middleware | Enable large upload middleware | `bool` | `true` | no |
| additional_services | Map of additional LoadBalancer services | `map(object)` | `{}` | no |
| additional_helm_values | Additional Helm values to merge | `any` | `{}` | no |

See [variables.tf](./traefik/variables.tf) for the complete list of inputs.

## Outputs

| Name | Description |
|------|-------------|
| namespace | Namespace where Traefik is installed |
| release_name | Name of the Helm release |
| chart_version | Version of the Traefik chart deployed |
| service_name | Name of the Traefik service |
| additional_service_names | Names of additional LoadBalancer services |

## Examples

### General Examples
- [Basic](./examples/basic) - Minimal configuration
- [MetalLB](./examples/metallb) - Using with MetalLB load balancer
- [Multi-Service](./examples/multi-service) - Multiple LoadBalancer services
- [Complete](./examples/complete) - All features enabled

### Cloud Platform Examples
- [AWS EKS](./examples/aws-eks) - Amazon EKS with Network Load Balancer
- [Azure AKS](./examples/azure-aks) - Azure Kubernetes Service with Azure LB
- [DigitalOcean DOKS](./examples/digitalocean-doks) - DigitalOcean Kubernetes

## License

MIT License - see [LICENSE](./LICENSE) for details.

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## Support

For issues, questions, or contributions, please use the GitHub issue tracker.
