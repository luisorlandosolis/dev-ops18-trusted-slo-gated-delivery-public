# Build Plan

| Phase | Deliverable | Status |
| :--- | :--- | :--- |
| Phase 0 | OpenTofu / Proxmox baseline (init -> validate -> plan -> apply) preserved | Complete |
| Phase 1 | Container build (build_image) with $CI_COMMIT_SHORT_SHA and @sha256 pinning | Complete |
| Phase 2 | SPDX SBOM generation (sbom.spdx.json) via Syft | Complete |
| Phase 3 | Trivy vulnerability scanning (trivy-report.json) | Complete |
| Phase 4 | Live Prometheus PromQL SLO gate, Pushgateway integration & Grafana dashboard | Complete |
