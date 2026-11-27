# Sources: r pack

Every input is pinned in `packs/r/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-r:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| R (r-base-core) | Debian trixie package | https://www.r-project.org |
| IRkernel + deps | pinned in r-packages.txt (Posit CRAN snapshot 2026-11-01) | https://github.com/IRkernel/IRkernel |
| ZeroMQ (libzmq5) | Debian trixie package | https://zeromq.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw.R`, `pack.json`, `r-packages.txt`.
Smoke-test cells: `smoke/hello.R`, `smoke/roundtrip.R`.
