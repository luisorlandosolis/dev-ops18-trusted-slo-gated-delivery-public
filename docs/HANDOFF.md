# Handoff Guide

## Current State (Private / Lab Reference)
- **Management Host:** `<MGMT_HOST>` (`~/dev-ops-17-opentofu-gitlab-iac`)
- **Target Cluster Node:** `<K3S_NODE_B>` (`<K3S_NODE_B_IP>`)
- **GitLab Project:** `<GITLAB_GROUP>/dev-ops-17-unified-hybrid-iac-gitlab-opentofu-platform`
- **Container Registry:** `registry.gitlab.com/<GITLAB_GROUP>/dev-ops-17-unified-hybrid-iac-gitlab-opentofu-platform`
- **Branch:** `main`
- **Pipeline Status:** Phases 0-3 complete and green (`#3256639517`).
- **Verified Artifacts (30-day retention):** `sbom.spdx.json` (`#3256607544`), `trivy-report.json` (`#3256639517`).

## Next Steps (Pick One When You Return)
1. **Enforce the Security Gate:** Flip Trivy from `--exit-code 0` to `--exit-code 1` after reviewing `trivy-report.json` so `HIGH`/`CRITICAL` CVEs block promotion.
2. **Image Signing & Verification:** Add Cosign (keyless or key-based) to sign the immutable `@sha256` digest before deployment.
3. **Deploy to `<K3S_NODE_B>`:** Wire deployment manifests referencing the pinned `@sha256` digest.
4. **Self-Service Toggle UI (IDP Concept):** Add `rules:` flags (`ENABLE_SBOM`, `ENABLE_TRIVY`, etc.) to `.gitlab-ci.yml` and build a lightweight frontend/API toggle engine on top of GitLab's pipeline trigger API.
