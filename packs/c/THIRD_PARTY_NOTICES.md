# Third-party components: c pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| TinyCC (tcc) | Debian trixie package | LGPL-2.1-or-later | https://repo.or.cz/tinycc.git |
| GNU C Library headers (libc6-dev) | Debian trixie package | LGPL-2.1-or-later | https://www.gnu.org/software/libc/ |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
