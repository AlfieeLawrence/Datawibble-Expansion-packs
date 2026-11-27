# Sources: octave pack

Every input is pinned in `packs/octave/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-octave:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| GNU Octave | Debian trixie package | https://octave.org |
| octave_kernel | 1.1.1 | https://github.com/Calysto/octave_kernel |
| metakernel, ipykernel, IPython and deps | pinned in requirements.txt | https://github.com/Calysto/metakernel |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw_exchange_.m`, `client/dw_read.m`, `client/dw_temp_load.m`, `client/dw_temp_save.m`, `client/dw_write.m`, `kernel/kernel.json`, `pack.json`, `requirements.txt`.
Smoke-test cells: `smoke/hello.m`, `smoke/roundtrip.m`.
