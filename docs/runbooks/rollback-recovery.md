# Rollback & Recovery Runbook

## Application / Promotion Rollback
1. Halt the active promotion in GitLab CI/CD if an SLO breach is triggered.
2. Re-deploy the last known-good @sha256 digest from the GitLab Container Registry.
3. Confirm Availability (>= 99.5%), Error Rate (<= 1.0%), and p95 Latency (<= 300ms) recover in Grafana.

## Prometheus Config Rollback
If a prometheus.yml edit fails promtool check config /tmp/prometheus.yml.test, do not unlock or overwrite the live file. Remove the staging file (/tmp/prometheus.yml.test), fix indentation (keep scrape_configs: and job_name: at column 0), re-validate, and only then run chattr -i, apply, reload, and chattr +i.
