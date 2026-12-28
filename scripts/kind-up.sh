#!/usr/bin/env bash
set -euo pipefail

for tool in docker kind kubectl helm curl; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Required command not found: $tool" >&2
    exit 1
  fi
done

if ! docker info >/dev/null 2>&1; then
  echo "Docker is installed but the daemon is not available. Start Docker and retry." >&2
  exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "$script_dir/.." && pwd)"
cluster_name="kubeshield"
context="kind-$cluster_name"

if ! kind get clusters | grep -Fxq "$cluster_name"; then
  kind create cluster --config "$repo_root/kubernetes/kind-config.yaml"
fi

kubectl apply --context "$context" -f "$repo_root/kubernetes/namespaces/"
kubectl apply --context "$context" -f "$repo_root/kubernetes/namespaces/app-limits.yaml"
kubectl apply --context "$context" -f "$repo_root/kubernetes/rbac/app-rbac.yaml"
kubectl delete --context "$context" role/security-api-reader rolebinding/security-api-reader \
  --namespace app --ignore-not-found

helm upgrade --install security-api "$repo_root/helm/security-api" \
  --kube-context "$context" \
  --namespace app \
  --take-ownership \
  --wait \
  --timeout 5m

kubectl rollout status deployment/security-api --context "$context" --namespace app --timeout=180s

for attempt in {1..30}; do
  if response="$(curl --fail --silent http://localhost:8080/health 2>/dev/null)"; then
    printf 'Health check passed: %s\n' "$response"
    exit 0
  fi
  sleep 2
done

echo "Health check failed at http://localhost:8080/health" >&2
exit 1
