# Sources: julia pack

Every input is pinned in `packs/julia/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-julia:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Julia | 1.12.7 (official binary, sha256 pinned) | https://julialang.org |
| IJulia and dependencies | IJulia 1.34.4, full set frozen in env/Manifest.toml | https://github.com/JuliaLang/IJulia.jl |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/DW/Project.toml`, `client/DW/src/DW.jl`, `env/Project.toml`, `pack.json`.
Smoke-test cells: `smoke/hello.jl`, `smoke/roundtrip.jl`.
