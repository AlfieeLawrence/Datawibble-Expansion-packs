# Sources: go pack

Every input is pinned in `packs/go/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-go:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Go toolchain | 1.27.4 (`golang:1.27.4-trixie`, tests/testdata removed) | https://go.dev |
| GoNB | v0.11.5 | https://github.com/janpfeifer/gonb |
| goimports (golang.org/x/tools) and gopls | v0.53.0 / gopls v0.24.0 | https://pkg.go.dev/golang.org/x/tools |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw/dw.go`, `client/dw/go.mod`, `mkproxy.py`, `pack.json`.
Smoke-test cells: `smoke/hello.go`, `smoke/roundtrip.go`.
