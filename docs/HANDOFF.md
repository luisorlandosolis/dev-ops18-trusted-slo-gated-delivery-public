# Handoff Guide

## Current State (Private / Lab Reference)
- **Management Host:** `<MGMT_HOST>` (`~/dev-ops18-trusted-slo-gated-delivery`)
- **Target Cluster Node:** `<K3S_NODE_B>` (`<K3S_NODE_B_IP>`)
- **Primary / CI Remote (GitLab Private — `origin`):** `git@gitlab.com:<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery.git` ([view repo](https://gitlab.com/<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery))
- **Backup Remote (GitHub Private — `github-private`):** `git@github.com:luis<REDACTED_USER>solis/dev-ops18-trusted-slo-gated-delivery.git`
- **Sanitized Mirror (GitHub `-public`, currently Private):** `git@github.com:luis<REDACTED_USER>solis/dev-ops18-trusted-slo-gated-delivery-public.git` (local staging dir: `~/dev-ops18-trusted-slo-gated-delivery-public`)
- **Sanitized Mirror (GitLab `-public`, optional convenience remote):** `git@gitlab.com:<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery-public.git`
- **Container Registry:** `registry.gitlab.com/<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery`
- **Branch:** `main`

## Phase 3 Verification Summary (SLO-Gated Delivery)
- **Gate Script:** `scripts/slo-gate.sh` (evaluated in `alpine:3.20` using `awk`)
- **Pipeline Stages:** `build` (`build_image`) -> `sbom` (`generate_sbom`) -> `scan` (`trivy_scan`) -> `slo_gate` (`slo_gate`)
- **Thresholds (Open / Right / Fast):**
  - Availability >= `99.5%`
  - Error Rate <= `1.0%`
  - p95 Latency <= `300ms`
- **Passing Baseline Proof:** Pipeline `#3257422596` (commit `478a3c2e`, `1m 50s`) passed all 4 stages (`slo_gate` exited `0`).
- **Breach Blocking Proof:** Pipeline `#3257455200` (commit `6c22e376`, `2m 03s`) with `SIMULATE_BREACH="true"` passed `build_image`, `generate_sbom`, and `trivy_scan`, then halted at `slo_gate` (Job `#19370330149`, exit code `1`) on all three breached metrics (`95.8%` availability, `4.2%` error rate, `650ms` p95 latency).
- **Cleanup:** `SIMULATE_BREACH` reverted so `main` remains clean and green.
- **Inherited Baseline Reference:** Dev-Ops-17 Pipeline `#3256639517`.

## Mirroring & Redaction
- **`scripts/redact.rules` (commit `788659b`):** Specific IPs ordered before generic RFC1918 catch-alls (`<PROXMOX_NODE_B_IP>` -> `<PROXMOX_NODE_B_IP>`, `<K3S_NODE_B_IP>` -> `<K3S_NODE_B_IP>`), plus hostnames (`<PROXMOX_NODE_B>`, `<K3S_NODE_B>`, `<MGMT_HOST>`), GitLab group (`<GITLAB_GROUP>`), and usernames (`<REDACTED_USER>`, `<REDACTED_USER>`). Excluded from the public mirror.
- **`scripts/sync-public.sh` (commit `490247a`):** Default mirror target set to `dev-ops18-trusted-slo-gated-delivery-public`.

## Next Steps (Optional Final Polish)
1. **Stage 5 (`promote`):** Add `promote_release` to `.gitlab-ci.yml` gated on `slo_gate` exit `0`.
2. **Enforce Security Gate:** Flip Trivy from `--exit-code 0` to `--exit-code 1` after reviewing `trivy-report.json`.
3. **Screenshots:** Redact group/project paths, usernames, and pipeline URLs in the three Phase 3 screenshots before copying them into the public mirror.
