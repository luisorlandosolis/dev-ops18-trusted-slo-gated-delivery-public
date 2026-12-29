# Error Budget & Gate Policy

## Fail-Closed Thresholds

| SLI | Query Source | Gate Threshold | Action on Breach |
| :--- | :--- | :--- | :--- |
| Availability | avg(up) | >= 99.5% | Halt promotion (APPROVED blocked) |
| Error Rate | PROMQL_ERROR_RATE | <= 1.0% | Halt promotion |
| p95 Latency | PROMQL_P95_MS | <= 300ms | Halt promotion |

## Policy Rules
- Fail-Closed: If Prometheus is unreachable or returns empty/null data, slo_gate fails and blocks promote.
- No Bypass on Breach: Failed SLO evaluations require root-cause remediation and a clean re-run before promotion proceeds.
