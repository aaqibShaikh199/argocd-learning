#!/usr/bin/env bash
# Delete all Solar System project resources from the cluster.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

SERVICES=(sun earth moon mars jupiter frontend)

if ! command -v kubectl >/dev/null 2>&1; then
  echo "Missing required command: kubectl" >&2
  exit 1
fi

echo "Deleting Solar System namespaces..."
for service in "${SERVICES[@]}"; do
  kubectl delete namespace "${service}" --ignore-not-found --wait=true
done

if command -v minikube >/dev/null 2>&1 && minikube status >/dev/null 2>&1; then
  echo "Removing local Minikube images..."
  eval "$(minikube docker-env)"
  for service in "${SERVICES[@]}"; do
    docker rmi "solar-system-${service}:latest" >/dev/null 2>&1 || true
  done
fi

echo "Project resources have been deleted."
