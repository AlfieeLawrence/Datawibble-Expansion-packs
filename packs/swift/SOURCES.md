# Sources: swift pack

Every input is pinned in `packs/swift/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-swift:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Swift toolchain | 6.4.3 (swift.org debian13 tarball, GPG verified) | https://www.swift.org |
| glibc / libstdc++ / libgcc dev files, libcurl, libxml2 | Debian trixie package | https://www.debian.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/DW.swift`, `kernel/kernel.json`, `pack.json`, `runner.json`.
Smoke-test cells: `smoke/hello.swift`, `smoke/roundtrip.swift`.
