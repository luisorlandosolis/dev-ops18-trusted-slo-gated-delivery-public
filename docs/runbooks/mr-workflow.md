# Merge Request & Sync Workflow

1. Create a feature branch or edit directly in the private repo (dev-ops18-trusted-slo-gated-delivery).
2. Confirm CI passes all stages (build -> sbom -> scan -> slo_gate -> promote).
3. Commit and push to both private remotes:
       git push origin main
       git push github-private main
4. Mirror and redact to the public repo:
       ./scripts/sync-public.sh
5. Verify no private IPs or secrets remain, then commit and push both public remotes (gitlab and origin).
