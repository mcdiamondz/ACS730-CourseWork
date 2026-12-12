#!/bin/bash
# Lab 7 Week 9 - Create kind cluster with registry support
# This script creates a kind cluster configured for local registry

set -e

CLUSTER_NAME="acs730"
REGISTRY_NAME="registry"
REGISTRY_PORT="5000"

echo "Creating kind cluster: $CLUSTER_NAME"

# Create kind cluster config
cat > /tmp/kind-config.yaml << KINDCONFIG
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: $CLUSTER_NAME
nodes:
- role: control-plane
  extraPortMappings:
  - containerPort: 30080
    hostPort: 30080
    listenAddress: 127.0.0.1
    protocol: TCP
KINDCONFIG

# Create cluster
kind create cluster --config /tmp/kind-config.yaml

# Start local registry if not running
if ! docker ps --format "{{.Names}}" | grep -q ^$REGISTRY_NAME$; then
    echo "Starting local registry..."
    docker run -d --name $REGISTRY_NAME --restart=always -p $REGISTRY_PORT:5000 registry:2
fi

# Connect registry to kind network
docker network connect kind $REGISTRY_NAME 2>/dev/null || true

# Wait for registry to be ready
sleep 3

# Build and load application image
echo "Building application image..."
docker build -t acs730-lab4:v1 ~/ACS730-CourseWork/lab4

# Load image into kind cluster
echo "Loading image into kind cluster..."
kind load docker-image acs730-lab4:v1 --name $CLUSTER_NAME

# Apply Kubernetes manifests
echo "Applying Kubernetes manifests..."
kubectl apply -f ~/ACS730-CourseWork/lab7/k8s/namespace.yaml
kubectl apply -f ~/ACS730-CourseWork/lab7/k8s/configmap.yaml
kubectl apply -f ~/ACS730-CourseWork/lab7/k8s/secret.yaml
kubectl apply -f ~/ACS730-CourseWork/lab7/k8s/deployment.yaml
kubectl apply -f ~/ACS730-CourseWork/lab7/k8s/service.yaml

# Wait for deployment
echo "Waiting for deployment to be ready..."
kubectl rollout status deployment/acs730-lab4 -n lab7 --timeout=120s

echo "Cluster created and application deployed successfully!"
echo "Access the application at: http://localhost:30080"
