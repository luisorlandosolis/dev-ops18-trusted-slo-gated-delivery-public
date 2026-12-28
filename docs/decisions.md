# Architecture Decision Records (ADRs)

## ADR-001: Use `anchore/syft:debug` with Empty Entrypoint
- **Status:** Accepted
- **Decision:** Run `anchore/syft:debug` (`entrypoint: [""]`) and call `/syft` directly instead of `anchore/syft:latest`.
- **Context:** `anchore/syft:latest` is distroless/minimal and lacks `sh`, causing GitLab Runner to fail with `exec: "sh": executable file not found in $PATH`.

## ADR-002: Ephemeral Registry Auth & Explicit `registry:` Prefix
- **Status:** Accepted
- **Decision:** Map built-in `$CI_REGISTRY*` variables to `SYFT_REGISTRY_AUTH_*` and `TRIVY_*`, and prefix the Syft target with `registry:`.
- **Context:** Prevents probing unavailable local daemon providers (Docker/Podman/containerd) and eliminates long-lived personal access tokens in CI.

## ADR-003: Report-Only First Gate (`--exit-code 0`)
- **Status:** Accepted
- **Decision:** Run Trivy (and initial SLO checks) with `--exit-code 0` to collect 30-day baseline artifacts before promoting to blocking (`--exit-code 1`).
