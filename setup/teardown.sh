#!/bin/bash
set -euo pipefail

echo "==> Stopping and deleting Lima instance 'falco'..."
limactl stop falco 2>/dev/null || true
limactl delete falco 2>/dev/null || true

echo "==> Teardown complete."
