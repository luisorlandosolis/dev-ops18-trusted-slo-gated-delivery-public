# SLI / SLO Definitions

Automated release gating in `scripts/slo-gate.sh` evaluates three pillars before promotion (**Open, Right, and Fast**):

| Pillar | Metric | Threshold | Healthy Baseline | Simulated Breach |
| :--- | :--- | :--- | :--- | :--- |
| **Open** | Availability | >= `99.5%` | `99.9%` (PASS) | `95.8%` (FAIL) |
| **Right** | Error Rate | <= `1.0%` | `0.2%` (PASS) | `4.2%` (FAIL) |
| **Fast** | p95 Latency | <= `300ms` | `120ms` (PASS) | `650ms` (FAIL) |

- Any single breached threshold triggers exit code `1` (`SLO GATE: BLOCKED — halting promotion.`).
- All thresholds passing triggers exit code `0` (`SLO GATE: PASSED — approved for promotion.`).
