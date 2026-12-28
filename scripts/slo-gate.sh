#!/usr/bin/env sh
set -eu

# Thresholds (override via CI/CD variables if desired)
MAX_ERROR_RATE="${MAX_ERROR_RATE:-1.0}"
MAX_P95_MS="${MAX_P95_MS:-300}"
MIN_AVAILABILITY="${MIN_AVAILABILITY:-99.5}"

# Current readings (default to healthy values for baseline verification;
# pass SIMULATE_BREACH=true or override via env vars to prove the gate blocks)
if [ "${SIMULATE_BREACH:-false}" = "true" ]; then
  ERROR_RATE="4.2"
  P95_MS="650"
  AVAILABILITY="95.8"
else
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
