#!/usr/bin/env bash
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage: $0 https://github.com/<owner>/<repo>.git"
  exit 1
fi

REPO_URL="$1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# macOS and GNU sed
if sed --version >/dev/null 2>&1; then
  SED=(sed -i)
else
  SED=(sed -i '')
fi

for file in "$ROOT"/argocd/app-of-apps.yaml "$ROOT"/argocd/apps/*.yaml; do
  "${SED[@]}" "s|repoURL: .*|repoURL: ${REPO_URL}|" "$file"
done

echo "Updated Argo CD manifests to use ${REPO_URL}"
