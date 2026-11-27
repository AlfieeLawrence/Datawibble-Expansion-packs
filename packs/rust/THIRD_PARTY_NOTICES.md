# Third-party components: rust pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Rust toolchain (minimal profile: rustc, cargo, std) | 1.99.1 (`rust:1.99.1-slim-trixie`) | MIT OR Apache-2.0 | https://www.rust-lang.org |
| evcxr_jupyter | 0.23.0 (crates.io, --locked) | MIT OR Apache-2.0 | https://github.com/evcxr/evcxr |
| GCC + libc6-dev (linker) | Debian trixie package | GPL-3.0-or-later with GCC Runtime Library Exception / LGPL-2.1 | https://gcc.gnu.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
