# Leak policy

This repository is public-facing pack source. It must never contain:

- DataWibble platform source, internal hostnames, registry names or credentials
- licence keys, JWT signing keys, `.env` / secrets files, private keys
- shims that log in with a username/password (`DW_USER` / `DW_PASSWORD` logins);
  pack shims only use the scoped kernel token the sidecar receives (`DW_TOKEN`)
- Dockerfiles built `FROM` DataWibble images; packs start from public, pinned bases
- personal paths or machine names

Checks (run locally and in CI):

```bash
bash scripts/leaks.sh          # platform-internal patterns, login shims, local paths, unpinned FROMs
GITLEAKS=1 bash scripts/secrets-scan.sh   # token/key patterns + gitleaks (Docker)
```

The only token-shaped string in the repo is the fake smoke-test token
`eyJhbGciOiJIUzI1NiJ9.eyJzY29wZSI6Imtlcm5lbCJ9.c21va2UtdGVzdC1vbmx5`
(base64 of `{"scope":"kernel"}` / `smoke-test-only`), allowlisted in `.gitleaks.toml`.
