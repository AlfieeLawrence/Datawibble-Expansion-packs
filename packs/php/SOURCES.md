# Sources: php pack

Every input is pinned in `packs/php/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-php:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| PHP CLI + mbstring | Debian trixie package | https://www.php.net |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw.php`, `kernel/kernel.json`, `pack.json`, `runner.json`.
Smoke-test cells: `smoke/hello.php`, `smoke/roundtrip.php`.
