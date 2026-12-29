#!/usr/bin/env sh
set -eu

# Thresholds (override via CI/CD variables if desired)
MAX_ERROR_RATE="${MAX_ERROR_RATE:-1.0}"
MAX_P95_MS="${MAX_P95_MS:-300}"
MIN_AVAILABILITY="${MIN_AVAILABILITY:-99.5}"
PROMETHEUS_URL="${PROMETHEUS_URL:-}"
PROM_WINDOW="${PROM_WINDOW:-5m}"
PROM_INSTANCE="${PROM_INSTANCE:-https://argocd-b.solis.local/}"

query_prom() {
  query="$1"
  curl -sfG "${PROMETHEUS_URL%/}/api/v1/query" --data-urlencode "query=${query}" \
    | jq -r '.data.result[0].value[1] // empty'
}

if [ "${SIMULATE_BREACH:-false}" = "true" ]; then
  echo "Source       : SIMULATED BREACH"
  ERROR_RATE="4.2"
  P95_MS="650"
  AVAILABILITY="95.8"
elif [ -n "$PROMETHEUS_URL" ]; then
  echo "Source       : Prometheus (${PROMETHEUS_URL})"
  echo "Target       : ${PROM_INSTANCE} (window: ${PROM_WINDOW})"

  AVAIL_RAW="$(query_prom "avg_over_time(probe_success{instance=\"${PROM_INSTANCE}\"}[${PROM_WINDOW}]) * 100")"
  ERR_RAW="$(query_prom "(1 - avg_over_time(probe_success{instance=\"${PROM_INSTANCE}\"}[${PROM_WINDOW}])) * 100")"
  P95_RAW="$(query_prom "quantile_over_time(0.95, probe_duration_seconds{instance=\"${PROM_INSTANCE}\"}[${PROM_WINDOW}]) * 1000")"

  if [ -z "$AVAIL_RAW" ] || [ -z "$ERR_RAW" ] || [ -z "$P95_RAW" ]; then
    echo "FAIL: Could not retrieve one or more SLO metrics from Prometheus."
    exit 1
  fi

  AVAILABILITY="$(printf "%.2f" "$AVAIL_RAW")"
  ERROR_RATE="$(printf "%.2f" "$ERR_RAW")"
  P95_MS="$(printf "%.2f" "$P95_RAW")"
else
  echo "Source       : Baseline defaults (set PROMETHEUS_URL for live telemetry)"
  ERROR_RATE="${ERROR_RATE:-0.2}"
  P95_MS="${P95_MS:-120}"
  AVAILABILITY="${AVAILABILITY:-99.9}"
fi

echo "=== SLO Gate Evaluation ==="
echo "Availability : ${AVAILABILITY}%  (min: ${MIN_AVAILABILITY}%)"
echo "Error Rate   : ${ERROR_RATE}%  (max: ${MAX_ERROR_RATE}%)"
echo "p95 Latency  : ${P95_MS}ms (max: ${MAX_P95_MS}ms)"
echo "==========================="

FAILED=0

awk "BEGIN { exit !($AVAILABILITY >= $MIN_AVAILABILITY) }" || {
  echo "FAIL: Availability ${AVAILABILITY}% is below threshold ${MIN_AVAILABILITY}%"
  FAILED=1
}

awk "BEGIN { exit !($ERROR_RATE <= $MAX_ERROR_RATE) }" || {
  echo "FAIL: Error rate ${ERROR_RATE}% exceeds threshold ${MAX_ERROR_RATE}%"
  FAILED=1
}

awk "BEGIN { exit !($P95_MS <= $MAX_P95_MS) }" || {
  echo "FAIL: p95 latency ${P95_MS}ms exceeds threshold ${MAX_P95_MS}ms"
  FAILED=1
}

if [ "$FAILED" -ne 0 ]; then
  echo "SLO GATE: BLOCKED — halting promotion."
  exit 1
fi

echo "SLO GATE: PASSED — approved for promotion."
exit 0
