# Sources: scala pack

Every input is pinned in `packs/scala/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-scala:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Eclipse Temurin 21 (jlink runtime) | 21.0.13+1 | https://adoptium.net |
| Almond | 0.14.5 for Scala 2.13.18 | https://github.com/almond-sh/almond |
| Scala compiler/library | 2.13.18 | https://www.scala-lang.org |
| coursier (build time only) | v2.1.27, sha256 pinned | https://get-coursier.io |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw-scala-run`, `pack.json`.
Smoke-test cells: `smoke/hello.scala`, `smoke/roundtrip.scala`.
