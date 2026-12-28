# Handoff Guide

## Current State (Private / Lab Reference)
- **Management Host:** `<MGMT_HOST>` (`~/dev-ops18-trusted-slo-gated-delivery`)
- **Target Cluster Node:** `<K3S_NODE_B>` (`<K3S_NODE_B_IP>`)
- **Primary / CI Remote (GitLab Private — `origin`):** `git@gitlab.com:<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery.git` ([view repo](https://gitlab.com/<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery))
- **Backup Remote (GitHub Private — `github-private`):** `git@github.com:luis<REDACTED_USER>solis/dev-ops18-trusted-slo-gated-delivery.git`
- **Sanitized Mirror (GitHub `-public`, currently Private):** `git@github.com:luis<REDACTED_USER>solis/dev-ops18-trusted-slo-gated-delivery-public.git` (local staging dir: `~/dev-ops18-trusted-slo-gated-delivery-public`)
- **Container Registry:** `registry.gitlab.com/<GITLAB_GROUP>/dev-ops18-trusted-slo-gated-delivery`
- **Branch:** `main`
- **Inherited Baseline Reference:** Dev-Ops-17 Pipeline `#3256639517` (green through `build -> sbom -> scan -> init -> validate -> plan / proxmox-plan`). Note that `.gitlab-ci.yml` and `Dockerfile` are still the Dev-Ops-17 baseline carried into this repo and are ready to be adapted for Dev-Ops-18's SLO-gated delivery pipeline.
- **Verified Baseline Artifacts (30-day retention in Dev-Ops-17):** `sbom.spdx.json` (`#3256607544`), `trivy-report.json` (`#3256639517`).

## Mirroring & Redaction Updates
- **`scripts/redact.rules` (commit `788659b`):** Specific IPs ordered *before* generic RFC1918 catch-alls (`<PROXMOX_NODE_B_IP>` → `<PROXMOX_NODE_B_IP>`, `<K3S_NODE_B_IP>` → `<K3S_NODE_B_IP>`), plus hostnames (`<PROXMOX_NODE_B>`, `<K3S_NODE_B>`, `<MGMT_HOST>`), GitLab group (`<GITLAB_GROUP>`), and usernames (`<REDACTED_USER>`, `<REDACTED_USER>`). Excluded from the public mirror.
- **`scripts/sync-public.sh` (commit `490247a`):** Default mirror target updated to `dev-ops18-trusted-slo-gated-delivery-public`. Runs `rsync` + `sed` across `*.md`, `*.tf`, `*.yml`, `*.yaml`.
- **File Path Parity Fix:** Renamed `docs/discovery/<K3S_NODE_B>-baseline.md` → `docs/discovery/cluster-baseline.md` and updated matching links in `README.md` so the sanitized public mirror link remains valid.

## Next Steps (Dev-Ops-18 Build)
1. **Adapt `.gitlab-ci.yml` & `Dockerfile`:** Refactor the Dev-Ops-17 baseline for Dev-Ops-18's SLO-gated delivery workflow.
2. **Enforce the Security Gate:** Flip Trivy from `--exit-code 0` to `--exit-code 1` after reviewing `trivy-report.json` so `HIGH`/`CRITICAL` CVEs block promotion.
3. **Image Signing & Verification:** Add Cosign (keyless or key-based) to sign the immutable `@sha256` digest before deployment.
4. **Deploy to `<K3S_NODE_B>`:** Wire deployment manifests referencing the pinned `@sha256` digest.
