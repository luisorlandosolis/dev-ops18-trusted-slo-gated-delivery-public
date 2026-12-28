# Lessons Learned & Troubleshooting Log

## Error 1: `exec: "sh": executable file not found in $PATH` on `anchore/syft:latest`
- **Root Cause:** `anchore/syft:latest` is a minimal/distroless image with no shell binary, which GitLab Runner requires to execute `script:` blocks.
- **Fix:** Switched to `anchore/syft:debug` with `entrypoint: [""]` and invoked `/syft` directly.

## Error 2: `oci-registry: ... DENIED: access forbidden` on `registry.gitlab.com/...`
- **Root Cause:** Private GitLab Container Registry required credentials, and Syft probed local daemon/file providers (`snap`, `docker`, `podman`, `containerd`) before failing at OCI registry auth.
- **Fix:** Added `SYFT_REGISTRY_AUTH_*` environment variables mapped to built-in ephemeral `$CI_REGISTRY*` tokens and prefixed the target with `registry:`.

## Portfolio Sanitization Checklist (Before Running `scripts/sync-public.sh`)
1. Redact `<K3S_NODE_B_IP>`, `<K3S_NODE_B>`, and `<MGMT_HOST>`.
2. Redact `<GITLAB_GROUP>` and exact project/registry paths.
3. Redact internal usernames (`<REDACTED_USER>`, `<REDACTED_USER>`) in logs and screenshots.
