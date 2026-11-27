# Sources: webdev pack

Every input is pinned in `packs/webdev/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-webdev:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Node.js + npm | 24.22.3 | https://nodejs.org |
| PHP CLI + mbstring, xml, curl, zip | Debian trixie package | https://www.php.net |
| Composer | 2.11.3 (phar, sha256 pinned) | https://getcomposer.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `kernel/kernel.json`, `pack.json`, `runner.json`.
Smoke-test cells: `smoke/hello.sh`, `smoke/roundtrip.sh`.
