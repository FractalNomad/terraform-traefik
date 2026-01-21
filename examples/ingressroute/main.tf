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

resource "kubectl_manifest" "whoami_deployment" {
  yaml_body = <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: whoami
  namespace: default
spec:
  replicas: 1
  selector:
    matchLabels:
      app: whoami
  template:
    metadata:
      labels:
        app: whoami
    spec:
      containers:
        - name: whoami
          image: containous/whoami:1.3.0
          ports:
            - containerPort: 80
YAML
}

resource "kubectl_manifest" "whoami_service" {
  yaml_body = <<YAML
apiVersion: v1
kind: Service
metadata:
  name: whoami
  namespace: default
spec:
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 80
  selector:
    app: whoami
YAML
}

resource "kubectl_manifest" "whoami_ingressroute" {
  yaml_body = <<YAML
apiVersion: traefik.containo.us/v1alpha1
kind: IngressRoute
metadata:
  name: whoami
  namespace: default
spec:
  entryPoints:
    - web
  routes:
    - match: Host(`whoami.local`)
      kind: Rule
      services:
        - name: whoami
          port: 80
YAML
}
