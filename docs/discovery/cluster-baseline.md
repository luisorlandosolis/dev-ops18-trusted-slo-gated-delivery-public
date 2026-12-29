# Cluster Baseline

- Platform: k3s cluster (target node <K3S_NODE_B_IP> sanitized in public mirror).
- CI Runtime: k3s-local (alpine:3.20 + curl / jq).
- Observability Endpoint: Pushgateway exposed on <K3S_NODE_B_IP>:30991, scraped by Prometheus (up{job="pushgateway"} == 1).
- Security Posture: Immutable prometheus.yml guarded with chattr +i; changes staged in /tmp/prometheus.yml.test and validated with promtool before reload.
