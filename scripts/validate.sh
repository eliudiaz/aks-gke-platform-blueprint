#!/usr/bin/env bash
# Local and CI entrypoint for syntax and policy checks.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

export PATH="${HOME}/.local/bin:${PATH}"

echo "==> terraform fmt"
terraform fmt -check -recursive terraform

echo "==> terraform validate"
for dir in terraform/modules/aks terraform/modules/gke terraform/envs/azure-dev terraform/envs/gcp-dev; do
  echo "    ${dir}"
  terraform -chdir="${dir}" init -backend=false -input=false >/dev/null
  terraform -chdir="${dir}" validate
done

if command -v tflint >/dev/null 2>&1; then
  echo "==> tflint"
  tflint --init >/dev/null
  tflint --recursive --config "${ROOT_DIR}/.tflint.hcl"
else
  echo "==> tflint skipped (not installed)"
fi

echo "==> policy"
python3 scripts/policy_check.py

if command -v yamllint >/dev/null 2>&1; then
  echo "==> yamllint"
  yamllint -c .yamllint.yml .
else
  echo "==> yamllint skipped (not installed)"
fi

echo "==> json"
python3 -m json.tool observability/grafana/platform-slo.json >/dev/null

echo "==> svg"
python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
svgs = sorted(Path("docs/diagrams").glob("*.svg"))
if not svgs:
    raise SystemExit("no SVG diagrams found in docs/diagrams")
for path in svgs:
    ET.parse(path)
    print(f"    well-formed {path}")
PY

if command -v kubeconform >/dev/null 2>&1; then
  echo "==> kubeconform"
  kubeconform -strict -ignore-missing-schemas -summary \
    gitops/argocd/manifests/reference-service \
    observability/prometheus
else
  echo "==> kubeconform skipped (not installed)"
fi

if command -v shellcheck >/dev/null 2>&1; then
  echo "==> shellcheck"
  shellcheck local/kind/bootstrap.sh scripts/*.sh
else
  echo "==> shellcheck skipped (not installed)"
fi

echo "all checks passed"
