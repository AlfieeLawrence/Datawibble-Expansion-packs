# Sources: c pack

Every input is pinned in `packs/c/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-c:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| TinyCC (tcc) | Debian trixie package | https://repo.or.cz/tinycc.git |
| GNU C Library headers (libc6-dev) | Debian trixie package | https://www.gnu.org/software/libc/ |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw.h`, `kernel/kernel.json`, `pack.json`, `runner.json`.
Smoke-test cells: `smoke/hello.c`, `smoke/roundtrip.c`.
