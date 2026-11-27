# Sources: cpp pack

Every input is pinned in `packs/cpp/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-cpp:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| GNU C++ compiler (g++) | Debian trixie package | https://gcc.gnu.org |
| libstdc++ | Debian trixie package | https://gcc.gnu.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw.hpp`, `kernel/kernel.json`, `pack.json`, `runner.json`.
Smoke-test cells: `smoke/hello.cpp`, `smoke/roundtrip.cpp`.
