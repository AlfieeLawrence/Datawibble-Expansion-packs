# Sources: rust pack

Every input is pinned in `packs/rust/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-rust:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| Rust toolchain (minimal profile: rustc, cargo, std) | 1.99.1 (`rust:1.99.1-slim-trixie`) | https://www.rust-lang.org |
| evcxr_jupyter | 0.23.0 (crates.io, --locked) | https://github.com/evcxr/evcxr |
| GCC + libc6-dev (linker) | Debian trixie package | https://gcc.gnu.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/dw/Cargo.toml`, `client/dw/src/lib.rs`, `kernel/kernel.json`, `pack.json`.
Smoke-test cells: `smoke/hello.rs`, `smoke/roundtrip.rs`.
