#!/usr/bin/env bash
# Deploy all Solar System microservices to Minikube.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

SERVICES=(sun earth moon mars jupiter frontend)

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

need docker
need kubectl
need minikube

if ! minikube status >/dev/null 2>&1; then
  echo "Starting Minikube..."
  minikube start
fi

echo "Building images inside Minikube..."
eval "$(minikube docker-env)"
for service in "${SERVICES[@]}"; do
  echo "  -> solar-system-${service}:latest"
  docker build -t "solar-system-${service}:latest" "./${service}"
done

echo "Applying Kubernetes manifests..."
for service in "${SERVICES[@]}"; do
  kubectl apply -f "${service}/kubernetes/"
done

echo "Waiting for rollouts..."
for service in "${SERVICES[@]}"; do
  kubectl rollout status "deployment/${service}" -n "${service}" --timeout=120s
done

echo
echo "All microservices are deployed."
echo "Open the app with:"
echo "  minikube service frontend -n frontend"
echo "or:"
echo "  kubectl port-forward -n frontend svc/frontend 8080:80"
