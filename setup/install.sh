#!/bin/bash
set -euo pipefail

echo "==> Checking prerequisites..."
for cmd in limactl helm kubectl; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "ERROR: $cmd is not installed. Run: brew install ${cmd/limactl/lima}" >&2
    exit 1
  fi
done

echo "==> Starting Lima + k3s VM..."
if limactl list --json 2>/dev/null | grep -q '"name":"falco"'; then
  echo "Lima instance 'falco' already exists. Starting if stopped..."
  limactl start falco 2>/dev/null || true
else
  limactl start --name=falco template://k3s --cpus=4 --memory=6 --tty=false
fi

KC="--kubeconfig ${HOME}/.lima/falco/copied-from-guest/kubeconfig.yaml"

echo "==> Waiting for k3s node to be ready..."
kubectl $KC wait --for=condition=Ready node --all --timeout=120s

echo "==> Adding Falco Helm repo..."
helm repo add falcosecurity https://falcosecurity.github.io/charts 2>/dev/null || true
helm repo update

echo "==> Installing Falco..."
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if helm $KC status falco -n falco &>/dev/null; then
  echo "Falco is already installed. Upgrading..."
  helm $KC upgrade falco falcosecurity/falco \
    --namespace falco \
    -f "$SCRIPT_DIR/helm-values/falco.yaml"
else
  helm $KC install falco falcosecurity/falco \
    --namespace falco \
    --create-namespace \
    -f "$SCRIPT_DIR/helm-values/falco.yaml"
fi

echo "==> Waiting for Falco pods..."
kubectl $KC wait --for=condition=Ready pod -l app.kubernetes.io/name=falco -n falco --timeout=120s

echo "==> Setup complete."
kubectl $KC get pods -n falco
