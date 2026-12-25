#!/usr/bin/env bash
# Deploy the Solar System microservices to the existing EKS cluster.
# Images must already exist in ECR. Git manifests stay Minikube-oriented;
# this script patches image, pull policy, replica count, and the frontend Service.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

AWS_REGION="${AWS_REGION:-ap-south-1}"
EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-aaqib-argocd-cluster}"
ECR_REGISTRY="${ECR_REGISTRY:-315595832497.dkr.ecr.ap-south-1.amazonaws.com}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
REPLICAS="${REPLICAS:-1}"
ALL_SERVICES=(sun earth moon mars jupiter frontend)
SERVICES_TO_UPDATE="${SERVICES_TO_UPDATE:-${ALL_SERVICES[*]}}"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

need aws
need kubectl
need python3

echo "Using cluster ${EKS_CLUSTER_NAME} in ${AWS_REGION}"
echo "Updating images for: ${SERVICES_TO_UPDATE}"
aws eks update-kubeconfig --name "$EKS_CLUSTER_NAME" --region "$AWS_REGION" >/dev/null

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

should_update() {
  local service="$1"
  [[ " ${SERVICES_TO_UPDATE} " == *" ${service} "* ]]
}

current_image() {
  local service="$1"
  kubectl get deploy "$service" -n "$service" \
    -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true
}

for service in "${ALL_SERVICES[@]}"; do
  echo "Applying ${service}..."
  kubectl apply -f "${service}/kubernetes/namespace.yaml"
  kubectl apply -f "${service}/kubernetes/service.yaml"

  IMAGE="${ECR_REGISTRY}/solar-system-${service}:${IMAGE_TAG}"
  if ! should_update "$service"; then
    EXISTING="$(current_image "$service")"
    if [[ -n "$EXISTING" ]]; then
      IMAGE="$EXISTING"
    else
      IMAGE="${ECR_REGISTRY}/solar-system-${service}:latest"
    fi
  fi

  python3 - "$service" "$IMAGE" "$REPLICAS" "$TMPDIR" <<'PY'
import pathlib
import re
import sys

service, image, replicas, tmpdir = sys.argv[1:]
src = pathlib.Path(f"{service}/kubernetes/deployment.yaml").read_text()
src = src.replace(f"image: solar-system-{service}:latest", f"image: {image}")
src = src.replace("imagePullPolicy: Never", "imagePullPolicy: IfNotPresent")
src = re.sub(r"replicas: \d+", f"replicas: {replicas}", src, count=1)
pathlib.Path(tmpdir, f"{service}-deployment.yaml").write_text(src)
PY

  kubectl apply -f "${TMPDIR}/${service}-deployment.yaml"
done

# NodePort 30080 is for Minikube. This EKS cluster exposes the app through a public LoadBalancer.
kubectl patch svc frontend -n frontend --type merge -p '{"spec":{"type":"LoadBalancer"}}'

echo
echo "Waiting for rollouts..."
for service in "${ALL_SERVICES[@]}"; do
  kubectl rollout status "deployment/${service}" -n "${service}" --timeout=180s
done

echo
echo "Deployments:"
for service in "${ALL_SERVICES[@]}"; do
  kubectl get deploy "${service}" -n "${service}"
done

echo
echo "Frontend Service:"
kubectl get svc frontend -n frontend

HOST="$(kubectl get svc frontend -n frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}{.status.loadBalancer.ingress[0].ip}')"
if [[ -n "$HOST" ]]; then
  echo
  echo "Open the app at: http://${HOST}/"
fi
