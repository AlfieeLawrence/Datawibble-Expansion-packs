# Sources: java pack

Every input is pinned in `packs/java/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-java:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Eclipse Temurin JDK 21 (jlink runtime with compiler + JShell) | 21.0.13+1 | https://adoptium.net |
| JJava | 1.0-a8 (kernelspec zip, sha256 pinned) | https://github.com/dflib/jjava |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dwpack/Dw.java`, `pack.json`.
Smoke-test cells: `smoke/hello.java`, `smoke/roundtrip.java`.
