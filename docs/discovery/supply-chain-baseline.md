# Supply-Chain Baseline

- SBOM Generator: anchore/syft:debug with entrypoint: [""] invoking /syft "registry:$IMAGE_TAG" -o spdx-json=sbom.spdx.json (30-day artifact).
- Vulnerability Scanner: aquasec/trivy:latest with entrypoint: [""] scanning HIGH,CRITICAL CVEs and exporting trivy-report.json (report-only baseline: --exit-code 0).
- Authentication: Ephemeral GitLab CI/CD registry variables ($CI_REGISTRY, $CI_REGISTRY_USER, $CI_REGISTRY_PASSWORD) mapped to SYFT_REGISTRY_AUTH_* and TRIVY_*.
- Artifact Immutability: All downstream stages reference the exact @sha256 digest produced by build_image.
