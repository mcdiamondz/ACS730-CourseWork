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

## Week 10 Questions

### 4. Why can the GitHub-hosted runner not reach the kind cluster? (reachability argument)
GitHub-hosted runners execute in ephemeral VMs in GitHub ' s cloud infrastructure, with no network path to the kind cluster running on our EC2 instance. The kind cluster binds its NodePort (30080) to the EC2 instance ' s localhost/private IP, which is only accessible within that instance ' s network namespace. GitHub-hosted runners cannot establish a TCP connection to 172.31.3.190:30080 (or localhost:30080) because they are on a completely different network with no VPN, peering, or port forwarding configured. Even if we exposed the port via a public IP, the kind cluster runs in Docker ' s network stack on the EC2 host, not on a routable interface. This is why the lab requires a self-hosted runner on the same EC2 instance — it shares the host network namespace and can reach localhost:30080 directly.

### 5. Self-hosted runner risk and residual risk statement
**Risk**: A self-hosted runner on a long-lived EC2 instance with a persistent registration token allows anyone with write access to the repository (including compromised contributor accounts or malicious PRs from forks) to execute arbitrary code on that instance. The runner runs with the ec2-user privileges, which include Docker access — effectively root-equivalent on the host.

**Mitigations applied**:
- Runner is dedicated to this single repository (not org/enterprise level)
- Workflow uses `runs-on: self-hosted` with explicit label `acs730-workstation` — no other workflows can target it accidentally
- The deployer kubeconfig uses a short-lived (24h) ServiceAccount token scoped to the `lab7` namespace via a Role (not ClusterRole), limiting blast radius
- RBAC restricts the deployer to only deployments, services, configmaps, and pods in `lab7` namespace

**Residual risk**: The runner process itself runs with full ec2-user privileges. A malicious workflow step could escape the deployer ' s RBAC scope by running `docker` commands directly on the host, accessing the host filesystem, or modifying the kind cluster ' s control plane. The token rotation (24h) and namespace-scoped RBAC mitigate Kubernetes-level damage but do not eliminate host-level risk. For production, this would require: runner ephemeralization (one runner per job via Actions Runner Controller), host hardening (seccomp, rootless Docker), and network segmentation.

## Evidence Files
All evidence files are in `lab7/evidence/`:
- `week09-app-response.txt` - Application health check response
- `week09-kubectl-get-all.txt` - All resources in lab7 namespace
- `week09-scaling.txt` - Deployment scaling demonstration
- `week10-runner-idle.png` - Self-hosted runner idle state screenshot
- `week10-auth-can-i.txt` - RBAC authorization checks
- `week10-deploy-green.png` - Successful deploy workflow run
- `week10-deploy-red.txt` - Failed deploy due to broken probe
- `week10-deploy-red.png` - Failed deploy workflow screenshot
- `week10-rollout-undo.txt` - Rollback verification
