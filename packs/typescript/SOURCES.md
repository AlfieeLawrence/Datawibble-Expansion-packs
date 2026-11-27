# Sources: typescript pack

Every input is pinned in `packs/typescript/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-typescript:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Node.js | 24.22.3 (`node:24.22.3-trixie-slim`) | https://nodejs.org |
| tslab (bundles the TypeScript compiler) | 1.0.22 (npm) | https://github.com/yunabe/tslab |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `pack.json`.
Smoke-test cells: `smoke/hello.ts`, `smoke/roundtrip.ts`.
