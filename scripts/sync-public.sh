#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PUBLIC_DIR="${1:-${SRC_DIR}/../dev-ops18-trusted-slo-gated-delivery-public}"
RULES_FILE="${SRC_DIR}/scripts/redact.rules"

echo "[sync-public] Mirroring ${SRC_DIR} -> ${PUBLIC_DIR}"
mkdir -p "${PUBLIC_DIR}"

rsync -av --delete \
  --exclude '.git/' \
  --exclude '.terraform/' \
  --exclude '*.tfstate*' \
  --exclude '*.tfvars' \
  --exclude 'plan.cache' \
  --exclude '.env' \
  --exclude 'scripts/redact.rules' \
  "${SRC_DIR}/" "${PUBLIC_DIR}/"

# Build sed script from non-comment lines in redact.rules
if [[ -f "${RULES_FILE}" ]]; then
  TMP_SED="$(mktemp)"
  grep -vE '^\s*(#|$)' "${RULES_FILE}" > "${TMP_SED}" || true
  if [[ -s "${TMP_SED}" ]]; then
    find "${PUBLIC_DIR}" -type f \( -name '*.md' -o -name '*.tf' -o -name '*.yml' -o -name '*.yaml' \) \
      -exec sed -i -E -f "${TMP_SED}" {} +
  fi
  rm -f "${TMP_SED}"
fi

echo "[sync-public] Done. Review ${PUBLIC_DIR} before pushing."
