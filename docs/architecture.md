# Architecture Overview

## Control Flow

    [ build ] -> [ sbom ] -> [ scan ] -> [ slo_gate ] -> [ promote ]
                                     \-> [ init -> validate -> plan -> apply (manual) ]

1. Build (build_image): Builds the container image, tags it with $CI_COMMIT_SHORT_SHA, and pins it to an immutable @sha256 digest in the GitLab Container Registry.
2. SBOM (generate_sbom): Uses anchore/syft:debug (entrypoint: [""]) to emit sbom.spdx.json directly from registry:$IMAGE_TAG.
3. Scan (trivy_scan): Uses aquasec/trivy:latest (entrypoint: [""]) to scan HIGH,CRITICAL CVEs and export trivy-report.json.
4. SLO Gate (slo_gate): Queries live Prometheus PromQL metrics (Availability, Error Rate, p95 Latency), evaluates fail-closed thresholds, and pushes gitlab_slo_gate_passed to Pushgateway.
5. Promote (promote): Advances the verified @sha256 digest only when the SLO gate returns APPROVED; any breach halts promotion.

## Observability & Mirroring
- Prometheus: Scrapes pushgateway (<K3S_NODE_B_IP>:30991), validated with promtool and locked via chattr +i.
- Grafana: Visualizes live SLO metrics, CI gate runs, and the Delivery Evidence audit snapshot.
- Public Mirror: scripts/sync-public.sh + scripts/redact.rules strips RFC1918 IPs, hostnames, and runner metadata before syncing to the public repo.
