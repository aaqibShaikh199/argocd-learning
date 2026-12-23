#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

eval "$(minikube docker-env)"

for service in frontend sun earth moon mars jupiter; do
  echo "Building solar-system-${service}:latest"
  docker build -t "solar-system-${service}:latest" "./${service}"
done

echo "Local images are available inside Minikube."
