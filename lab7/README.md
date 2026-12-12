# Lab 7 - Kubernetes Fundamentals (Week 9)

## Overview
This lab demonstrates deploying a containerized Flask application to a local Kubernetes cluster using kind.

## Architecture
- **Cluster**: kind (Kubernetes in Docker) single-node cluster
- **Application**: Flask app (from Lab 4) with Gunicorn
- **Namespace**: lab7
- **Deployment**: 2 replicas with readiness/liveness probes
- **Service**: NodePort (30080 -> 8000)
- **ConfigMap**: LOG_LEVEL, APP_NAME, ENVIRONMENT
- **Secret**: API_KEY

## Files
- kind-cluster.yaml - kind cluster configuration
- k8s/namespace.yaml - Namespace definition
- k8s/configmap.yaml - Application configuration
- k8s/secret.yaml - Application secrets
- k8s/deployment.yaml - Deployment with 2 replicas and probes
- k8s/service.yaml - NodePort service
- scripts/create-cluster.sh - Automated cluster creation script
- vidence/ - Required evidence files

## Week 9 Questions

### 1. Why do we use pinned (exact) versions for the base image and all dependencies in our Dockerfile? What could go wrong if we used floating tags like python:3.12-slim or lask without a version?
Using pinned versions (e.g., python:3.12-slim-bookworm@sha256:... and lask==3.0.3) ensures reproducible builds. If we used floating tags:
- A new patch version of the base image could introduce breaking changes or security vulnerabilities
- Dependency updates could break the application without warning
- Builds would not be reproducible across different environments or times
- CI/CD pipelines could pass locally but fail in production due to different versions

### 2. Why do we use kind for local development instead of a managed Kubernetes service like EKS?
kind is preferred for local development because:
- **Cost**: No cloud resources needed, runs entirely on local Docker
- **Speed**: Cluster starts in seconds vs minutes for EKS
- **Isolation**: Each developer gets their own cluster without affecting others
- **Offline capable**: Works without internet after initial image pulls
- **CI/CD friendly**: Easy to spin up in GitHub Actions/GitLab CI
- **Resource efficient**: Single-node cluster uses minimal resources

EKS is better for production workloads requiring high availability, managed control plane, and cloud integration.

### 3. How does the Kubernetes Service know which Pods to send traffic to? What mechanism connects the Service to the Deployment?
The Service uses a **label selector** (defined in spec.selector) to match Pods. The Deployment creates Pods with matching labels (via spec.template.metadata.labels). The Endpoints controller continuously watches for Pods matching the selector and updates the Endpoints object, which the Service uses to route traffic. This decouples the Service from specific Pod IPs, enabling automatic discovery as Pods scale, restart, or reschedule.

## Usage
`ash
# Run the automated script
./scripts/create-cluster.sh

# Or manually:
kind create cluster --config kind-cluster.yaml
kubectl apply -f k8s/
`

## Access
- Application: http://localhost:30080
- Health check: http://localhost:30080/healthz
