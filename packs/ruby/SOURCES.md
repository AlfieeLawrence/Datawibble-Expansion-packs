# Sources: ruby pack

Every input is pinned in `packs/ruby/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-ruby:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Ruby | Debian trixie package | https://www.ruby-lang.org |
| iruby and deps | pinned in gems.txt | https://github.com/SciRuby/iruby |
| ZeroMQ (libzmq5) | Debian trixie package | https://zeromq.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw.rb`, `gems.txt`, `kernel/kernel.json`, `pack.json`.
Smoke-test cells: `smoke/hello.rb`, `smoke/roundtrip.rb`.
