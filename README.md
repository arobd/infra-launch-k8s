# infra-launch-k8s

Infrastructure launching with Kubernetes template repository for deploying Node.js web applications with monitoring stack.

## Overview

This repository provides a complete Kubernetes deployment template with:
- Multi-environment support (dev/staging/production)
- Automated CI/CD pipeline using GitLab CI
- Monitoring stack with Prometheus and Grafana
- Kustomize-based configuration management
- Docker containerization

## Project Structure

```
├── deployment/
│   ├── base/                    # Base Kubernetes manifests
│   │   ├── config/             # ConfigMaps, namespaces, autoscaling
│   │   ├── deployment.yml      # Main application deployment
│   │   ├── service.yml         # Service definition
│   │   └── ingress.yml         # Ingress configuration
│   ├── overrides/              # Environment-specific overrides
│   │   ├── dev/               # Development environment
│   │   ├── stg/               # Staging environment
│   │   └── prd/               # Production environment
│   └── monitoring/            # Monitoring stack
│       ├── base/              # Prometheus, Grafana, metrics
│       └── overrides/         # Environment-specific monitoring
├── Dockerfile                 # Node.js application container
├── Makefile                  # Deployment automation
└── gitlab-ci.yml            # CI/CD pipeline
```

## Prerequisites

- Docker
- kubectl
- kustomize v3.5.4+
- Google Cloud SDK (for GCR)
- Make

## Quick Start

### 1. Configure Environment Variables

Set the following variables in your Makefile or environment:

```bash
NAMESPACE=format-webapp
IMG_NAME=format/webapp
DEV_PROJECT=mycompany-format-dev
STG_PROJECT=mycompany-format-stg
PRD_PROJECT=mycompany-format-prd
```

### 2. Build and Deploy to Development

```bash
# Build Docker image
make build_dev

# Deploy to development cluster
make configure_namespace
make install_dev
```

### 3. Deploy Monitoring Stack

```bash
# Create monitoring namespace
make -C deployment/monitoring create_namespace

# Configure secrets (run once)
make -C deployment/monitoring configure_secrets password=your-grafana-password

# Deploy monitoring components
make -C deployment/monitoring install_prometheus
make -C deployment/monitoring install_grafana env=dev
make -C deployment/monitoring install_metrics
```

## Deployment Environments

### Development
- Automatic deployment on master branch commits
- Uses latest development image tags
- Includes SSL certificates for HTTPS

### Staging
- Manual deployment trigger
- Promotes development images
- Production-like environment for testing

### Production
- Triggered by Git tags
- Uses stable release tags
- Full SSL certificate management

## CI/CD Pipeline

The GitLab CI pipeline includes:

1. **Build & Test**: Node.js application build, linting, and testing
2. **Deploy Dev**: Automatic deployment to development cluster
3. **Deploy Staging**: Manual promotion to staging environment
4. **Deploy Production**: Tag-triggered production deployment

## Monitoring

The monitoring stack includes:

- **Prometheus**: Metrics collection and alerting
- **Grafana**: Visualization and dashboards
- **Node Exporter**: System metrics
- **Kube State Metrics**: Kubernetes cluster metrics

Access Grafana at the configured ingress URL and enable the Kubernetes App plugin.

## Common Commands

```bash
# Restart application
make restart

# Clean deployment (use with caution)
make clean

# Recreate ingress
make recreate_ingress env=dev

# Update monitoring secrets
make -C deployment/monitoring update_secret secret_name=grafana patch='{"data":{"password":"bmV3LXBhc3N3b3Jk"}}'
```

## Configuration

### Application Configuration
- Environment-specific ConfigMaps in `deployment/overrides/{env}/config/`
- SSL certificates managed via Kubernetes secrets
- Horizontal Pod Autoscaling configured

### Monitoring Configuration
- Prometheus configuration in `deployment/monitoring/base/prometheus/config.yml`
- Grafana deployment with persistent storage
- RBAC permissions for cluster monitoring

## License

See [LICENSE](LICENSE) file for details.
