# Dev-Ops-18: Trusted SLO-Gated Delivery

![Architecture Diagram](docs/images/devops18.png)

![Dev-Ops-18 Trusted SLO-Gated Delivery Architecture](./diagrams/slo-gated-delivery-architecture.jpeg)

![GitLab CI/CD](https://img.shields.io/badge/CI%2FCD-GitLab_Pipelines-FC6D26?style=flat&logo=gitlab&logoColor=white)
![Supply Chain](https://img.shields.io/badge/Supply_Chain-Syft_SBOM_%2B_Trivy-22C55E?style=flat)
![Kubernetes](https://img.shields.io/badge/Cluster-k3s-326CE5?style=flat&logo=kubernetes&logoColor=white)
![OpenTofu](https://img.shields.io/badge/IaC-OpenTofu_>=1.8.0-FFDA18?style=flat&logo=opentofu&logoColor=black)
![Delivery](https://img.shields.io/badge/Release-SLO--Gated_Delivery-E6522C?style=flat)

---

## 1. Overview & Executive Summary

Modern platform engineering requires verifiable software supply chains and objective release gates—not blind container pushes or manual guesswork.
**Dev-Ops-18** extends the **Dev-Ops-17** OpenTofu & GitLab CI/CD baseline by embedding a hardened container supply chain (`build -> sbom -> scan`) and **SLO-gated delivery** checks ahead of deployment. Every container is built in CI, tagged with `$CI_COMMIT_SHORT_SHA`, pinned to an immutable `@sha256` digest, accompanied by a generated SPDX SBOM (`sbom.spdx.json`), and scanned for `HIGH`/`CRITICAL` CVEs (`trivy-report.json`) using ephemeral GitLab CI/CD credentials.
**Security & Sanitization Design:** All public-facing configurations and documentation are portfolio-ready and completely free of private RFC1918 IPs, internal hostnames, group/project IDs, and credentials, enforced by an automated `rsync` + `sed` sanitization mirror pipeline (`scripts/sync-public.sh` + `scripts/redact.rules`).

### Architectural Design Principles

- **Zero Hardcoded Secrets:** Registry authentication for Syft and Trivy uses exclusively short-lived, built-in GitLab CI/CD variables (`$CI_REGISTRY_USER`, `$CI_REGISTRY_PASSWORD`, `$CI_REGISTRY`).
- **Immutable Digest Promotion:** Images are built once, pinned to `@sha256`, and passed forward—guaranteeing the exact artifact scanned is the exact artifact deployed.
- **Report-Only First Gates:** New security and SLO gates roll out in report-only mode (`--exit-code 0`) to establish clean baselines (`trivy-report.json`, `slo-report.json`) before promoting to blocking gates (`--exit-code 1`).

---
## 2. Architecture & Control Flow

### Baseline Platform Scope (Phases 0-3: Hardened Supply Chain + IaC)

[ build ] --> [ sbom ] --> [ scan ] --> [ init ] --> [ validate ] --> [ plan ] --> [ apply (manual) ]
- build: Builds image, tags with commit SHA, pins to immutable @sha256 digest
- sbom: Syft generates SPDX SBOM artifact (sbom.spdx.json)
- scan: Trivy scans HIGH/CRITICAL CVEs, outputs trivy-report.json

### Target SLO-Gated Delivery Topology (Phases 4+)

GitLab Repo & CI/CD Pipeline -> Supply Chain (build -> sbom -> scan) -> OpenTofu/Proxmox (init -> validate -> plan -> apply manual) -> k3s Canary Deploy (@sha256) -> SLO Gate (latency / error budget) -> Promote or Halt/Rollback

---

## 3. Technology Stack & Infrastructure Inventory

| Layer | Technologies & Standards | Live / Target Specification |
| :--- | :--- | :--- |
| **CI/CD & Orchestration** | GitLab CI/CD (`.gitlab-ci.yml`) | Runs `build -> sbom -> scan -> init -> validate -> plan -> apply (manual)` with `needs:` DAG wiring. |
| **Container Registry** | GitLab Container Registry | Stores commit-tagged and `@sha256`-pinned immutable images. |
| **SBOM Generation** | Anchore Syft (`anchore/syft:debug`) | `entrypoint: [""]`, invokes `/syft "registry:$IMAGE_TAG" -o spdx-json=sbom.spdx.json` (30-day artifact). |
| **Vulnerability Scanning** | Aqua Trivy (`aquasec/trivy:latest`) | `entrypoint: [""]`, scans `HIGH,CRITICAL` CVEs (`--exit-code 0` baseline), outputs table + `trivy-report.json`. |
| **IaC Baseline** | OpenTofu / Proxmox (from Dev-Ops-17) | `init -> validate -> plan / proxmox-plan -> apply / proxmox-apply` (undisturbed). |
| **Target Cluster** | `k3s` (sanitized in public mirror) | Target deployment cluster for `@sha256`-pinned workloads. |
| **SLO Gate (Planned)** | `[REPLACE: Prometheus / curl+jq / Sloth]` | Evaluates live SLIs and error-budget burn rate before promotion. |

---
## 4. Key Capabilities & Engineering Standards

1. **Distroless-Safe CI Execution:** Uses `anchore/syft:debug` with explicit `entrypoint: [""]` and `/syft` because `anchore/syft:latest` omits `sh` required by GitLab Runner `script:` blocks.
2. **Explicit Remote Source Resolution:** Prefixing image refs with `registry:` forces Syft straight to the OCI registry instead of probing unavailable local daemons (Docker, Podman, containerd).
3. **Ephemeral Registry Auth:** Both Syft (`SYFT_REGISTRY_AUTH_*`) and Trivy (`TRIVY_USERNAME`, `TRIVY_PASSWORD`, `TRIVY_AUTH_URL`) authenticate solely with built-in `$CI_REGISTRY*` tokens.
4. **Automated Secret & Topology Sanitization:** Dual-repository sync (`scripts/sync-public.sh` + `scripts/redact.rules`) scrubs RFC1918 IPs, hostnames, group IDs, and runner usernames before public push.

### GitLab CI/CD Variables Matrix (Private Only)

| Variable | Visibility / Protection | Purpose |
| :--- | :--- | :--- |
| `CI_REGISTRY` / `CI_REGISTRY_USER` / `CI_REGISTRY_PASSWORD` | Built-in Ephemeral | Automatic short-lived registry auth for Syft and Trivy |
| `SYFT_REGISTRY_AUTH_AUTHORITY` / `_USERNAME` / `_PASSWORD` | Job-scoped (mapped) | Authenticates Syft directly against private GitLab Container Registry |
| `TRIVY_AUTH_URL` / `TRIVY_USERNAME` / `TRIVY_PASSWORD` | Job-scoped (mapped) | Authenticates Trivy directly against private GitLab Container Registry |

---

## Architecture & Operational Milestones

| Phase | Scope | Status |
| :--- | :--- | :--- |
| **Phase 0** | OpenTofu / Proxmox baseline (`init -> validate -> plan -> apply`) verified undisturbed | **Complete** |
| **Phase 1** | Container build (`build_image`), `$CI_COMMIT_SHORT_SHA` tag + immutable `@sha256` digest | **Complete** |
| **Phase 2** | SBOM generation (`generate_sbom`), `sbom.spdx.json` artifact verified (Pipeline `#3256607544`) | **Complete** |
| **Phase 3** | Trivy vulnerability scanning (`trivy_scan`), full pipeline green (Pipeline `#3256639517`) | **Complete** |
| **Phase 4** | Blocking CVE gate (`--exit-code 1`), Cosign signing, `k3s` `@sha256` deploy & SLO gate | Planned |

---

## 5. Documentation & Operational Runbooks

- **Handoff & Ops Runbook:** [docs/HANDOFF.md](docs/HANDOFF.md)
- **Architecture & Decisions:** [docs/architecture.md](docs/architecture.md) | [docs/decisions.md](docs/decisions.md) | [docs/build-log.md](docs/build-log.md) | [docs/build-plan.md](docs/build-plan.md) | [docs/changelog.md](docs/changelog.md) | [docs/lessons-learned.md](docs/lessons-learned.md)
- **Discovery & Baselines:** [docs/discovery/cluster-baseline.md](docs/discovery/cluster-baseline.md) | [docs/discovery/supply-chain-baseline.md](docs/discovery/supply-chain-baseline.md)
- **SLO Gating & Policy:** [docs/slo-gating/sli-slo-definitions.md](docs/slo-gating/sli-slo-definitions.md) | [docs/slo-gating/error-budget-policy.md](docs/slo-gating/error-budget-policy.md)
- **Operator Runbooks:** [docs/runbooks/mr-workflow.md](docs/runbooks/mr-workflow.md) | [docs/runbooks/rollback-recovery.md](docs/runbooks/rollback-recovery.md) | [docs/runbooks/slo-gate-remediation.md](docs/runbooks/slo-gate-remediation.md)

---

## 6. Live Production Evidence (screenshots/)

### Full Pipeline Passing (`build -> sbom -> scan -> init -> validate -> plan`)
Pipeline `#3256639517` green (manual `apply` / `proxmox-apply` gates untouched): ![GitLab Pipeline Pass](screenshots/gitlab-pipeline-pass.png)

### SBOM Artifact Verification (`sbom.spdx.json`)
Pipeline `#3256607544` artifact verified (30-day retention): ![SBOM Artifact](screenshots/sbom-artifact-verified.png)

### Trivy Vulnerability Scan (`trivy-report.json`)
Report-only baseline scan (`HIGH,CRITICAL`, `--exit-code 0`): ![Trivy Report](screenshots/trivy-scan-report.png)

---
> **Latest Update (Pipeline `#3256607544`):** `build_image` and `generate_sbom` passed; `sbom.spdx.json` artifact generated and verified under Job artifacts.

> **Latest Update (Pipeline `#3256639517`):** Full supply chain + IaC pipeline passed (`build -> sbom -> scan -> init -> validate -> plan / proxmox-plan`), leaving manual `apply` / `proxmox-apply` gates untouched. See [`docs/HANDOFF.md`](docs/HANDOFF.md) for next steps.
- **Handoff & Ops Runbook:** [docs/HANDOFF.md](docs/HANDOFF.md)
- **Architecture & Decisions:** [docs/architecture.md](docs/architecture.md) | [docs/decisions.md](docs/decisions.md) | [docs/build-log.md](docs/build-log.md) | [docs/build-plan.md](docs/build-plan.md) | [docs/changelog.md](docs/changelog.md) | [docs/lessons-learned.md](docs/lessons-learned.md)
- **Discovery & Baselines:** [docs/discovery/cluster-baseline.md](docs/discovery/cluster-baseline.md) | [docs/discovery/supply-chain-baseline.md](docs/discovery/supply-chain-baseline.md)
- **SLO Gating & Policy:** [docs/slo-gating/sli-slo-definitions.md](docs/slo-gating/sli-slo-definitions.md) | [docs/slo-gating/error-budget-policy.md](docs/slo-gating/error-budget-policy.md)
- **Operator Runbooks:** [docs/runbooks/mr-workflow.md](docs/runbooks/mr-workflow.md) | [docs/runbooks/rollback-recovery.md](docs/runbooks/rollback-recovery.md) | [docs/runbooks/slo-gate-remediation.md](docs/runbooks/slo-gate-remediation.md)

---

## 6. Live Production Evidence (screenshots/)

### Full Pipeline Passing (`build -> sbom -> scan -> init -> validate -> plan`)
Pipeline `#3256639517` green: ![GitLab Pipeline Pass](screenshots/gitlab-pipeline-pass.png)

### SBOM Artifact Verification (`sbom.spdx.json`)
Pipeline `#3256607544` artifact verified: ![SBOM Artifact](screenshots/sbom-artifact-verified.png)

### Trivy Vulnerability Scan (`trivy-report.json`)
Report-only baseline (`HIGH,CRITICAL`, `--exit-code 0`): ![Trivy Report](screenshots/trivy-scan-report.png)

---
> **Latest Update (Pipeline `#3256607544`):** `build_image` and `generate_sbom` passed; `sbom.spdx.json` artifact generated and verified under Job artifacts.

> **Latest Update (Pipeline `#3256639517`):** Full supply chain + IaC pipeline passed (`build -> sbom -> scan -> init -> validate -> plan / proxmox-plan`), leaving manual `apply` / `proxmox-apply` gates untouched. See [`docs/HANDOFF.md`](docs/HANDOFF.md) for next steps.


## Pipeline & Supply-Chain Evidence

### 1. Full 5-Stage Green Pipeline (`build` → `sbom` → `scan` → `slo_gate` → `promote`)
![5-Stage Pipeline Passed](docs/images/pipeline-5stage-passed.png)

### 2. SLO Breach Halting Promotion
![SLO Breach Blocked](docs/images/pipeline-breach-blocked.png)

### 3. Generated Supply-Chain Artifacts
* **SPDX SBOM (`sbom.spdx.json`):**
  ![SBOM Artifact](docs/images/sbom-artifact-spdx.png)

* **Trivy Vulnerability Report (`trivy-report.json`):**
  ![Trivy Artifact](docs/images/trivy-artifact-report.png)

* **Trivy Scan Job Log:**
  ![Trivy Scan Log](docs/images/trivy-scan-log.png)

### 4. Live Grafana SLO Gate Dashboard (Pushgateway + Prometheus)
* **Prometheus Scrape Target:** `pushgateway` aligned at column 0 in `prometheus.yml`, validated via `promtool` against `/tmp/prometheus.yml.test`, safely applied (`chattr -i` / reload / `chattr +i`), and verified `up{job="pushgateway"} == 1`.
* **Live Gate Telemetry:** Availability **100.0000%**, Error Rate **0.00%**, p95 Latency **7.47 ms**, Gate Decision **APPROVED**.
* **CI Gate Run:** `gitlab_slo_gate_passed` (`3258247741 @ 50fd0aa0`, duration `12s`).

![Grafana SLO Gate Dashboard](docs/images/grafana-slo-gate-dashboard.png)
