#!/usr/bin/env sh
set -eu

MAX_ERROR_RATE="${MAX_ERROR_RATE:-1.0}"
MAX_P95_MS="${MAX_P95_MS:-300}"
MIN_AVAILABILITY="${MIN_AVAILABILITY:-99.5}"
PROM_URL="${PROMETHEUS_URL:-}"
PROM_URL="${PROM_URL%/}"
PROMQL_AVAILABILITY="${PROMQL_AVAILABILITY:-}"
PROMQL_ERROR_RATE="${PROMQL_ERROR_RATE:-}"
PROMQL_P95_MS="${PROMQL_P95_MS:-}"

http_get() {
  url="$1"
  if command -v curl >/dev/null 2>&1; then
    curl -fsS --retry 2 --retry-delay 1 --max-time 10 "$url"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- --timeout=10 "$url"
  else
    echo "ERROR: Neither curl nor wget is installed in runner image" >&2
    return 1
  fi
}

prom_query() {
  expr="$1"
  encoded=$(printf '%s' "$expr" | jq -sRr @uri)
  resp=$(http_get "${PROM_URL}/api/v1/query?query=${encoded}")
  status=$(printf '%s' "$resp" | jq -r '.status // empty')
  if [ "$status" != "success" ]; then
    echo "ERROR: Prometheus query failed for [${expr}]: $resp" >&2
    return 1
  fi
  val=$(printf '%s' "$resp" | jq -r '[.data.result[].value[1] | tonumber] | if length == 0 then "" else (add / length) end')
  if [ -z "$val" ]; then
    echo "ERROR: No Prometheus samples returned for [${expr}]" >&2
    return 1
  fi
  printf '%s' "$val"
}

if [ "${SIMULATE_BREACH:-false}" = "true" ]; then
  SOURCE_MODE="simulated-breach"
  ERROR_RATE="4.2"
  P95_MS="650"
  AVAILABILITY="95.8"
elif [ -n "$PROM_URL" ]; then
  SOURCE_MODE="prometheus:${PROM_URL}"
  http_get "${PROM_URL}/-/ready" >/dev/null

  if [ -n "$PROMQL_AVAILABILITY" ]; then
    AVAILABILITY=$(prom_query "$PROMQL_AVAILABILITY")
  else
    # Default: ratio (0..1) from up targets converted to percentage
    UP_RATIO=$(prom_query "avg(up)")
    AVAILABILITY=$(awk -v r="$UP_RATIO" 'BEGIN { printf "%.4f", (r <= 1 ? r * 100 : r) }')
  fi

  if [ -n "$PROMQL_ERROR_RATE" ]; then
    ERROR_RATE=$(prom_query "$PROMQL_ERROR_RATE")
  else
    ERROR_RATE="${ERROR_RATE:-0.2}"
  fi

  if [ -n "$PROMQL_P95_MS" ]; then
    P95_MS=$(prom_query "$PROMQL_P95_MS")
  else
    P95_MS="${P95_MS:-120}"
  fi
else
  SOURCE_MODE="simulated-baseline"
  ERROR_RATE="${ERROR_RATE:-0.2}"
  P95_MS="${P95_MS:-120}"
  AVAILABILITY="${AVAILABILITY:-99.9}"
fi

echo "=== SLO Gate Evaluation ==="
echo "Source       : ${SOURCE_MODE}"
echo "Availability : ${AVAILABILITY}%  (min: ${MIN_AVAILABILITY}%)"
echo "Error Rate   : ${ERROR_RATE}%  (max: ${MAX_ERROR_RATE}%)"
echo "p95 Latency  : ${P95_MS}ms (max: ${MAX_P95_MS}ms)"
echo "==========================="

FAILED=0

awk -v v="$AVAILABILITY" -v min="$MIN_AVAILABILITY" 'BEGIN { exit !(v >= min) }' || {
  echo "FAIL: Availability ${AVAILABILITY}% is below threshold ${MIN_AVAILABILITY}%"
  FAILED=1
}

awk -v v="$ERROR_RATE" -v max="$MAX_ERROR_RATE" 'BEGIN { exit !(v <= max) }' || {
  echo "FAIL: Error rate ${ERROR_RATE}% exceeds threshold ${MAX_ERROR_RATE}%"
  FAILED=1
}

awk -v v="$P95_MS" -v max="$MAX_P95_MS" 'BEGIN { exit !(v <= max) }' || {
  echo "FAIL: p95 latency ${P95_MS}ms exceeds threshold ${MAX_P95_MS}ms"
  FAILED=1
}

if [ "$FAILED" -ne 0 ]; then
  echo "SLO GATE: BLOCKED — halting promotion."
  exit 1
fi

echo "SLO GATE: PASSED — approved for promotion."
exit 0
