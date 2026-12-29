# SLO Gate Remediation Runbook

1. Inspect the Failed Job Log: Open the slo_gate job in GitLab CI/CD and identify which SLI breached (Availability, Error Rate, or p95 Latency).
2. Verify Prometheus & Pushgateway Health:
   - Confirm up{job="pushgateway"} == 1 in Prometheus.
   - Check that the pushgateway target has no lastError.
3. Check Live Metrics in Grafana: Open the Trusted SLO-Gated Delivery dashboard to confirm whether the breach is transient or sustained.
4. Remediate & Re-run: Fix the underlying service regression or scrape issue, re-run the pipeline, and verify the dashboard flips back to APPROVED (gitlab_slo_gate_passed = 1).
