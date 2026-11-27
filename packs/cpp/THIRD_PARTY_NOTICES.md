# Third-party components: cpp pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| GNU C++ compiler (g++) | Debian trixie package | GPL-3.0-or-later with GCC Runtime Library Exception | https://gcc.gnu.org |
| libstdc++ | Debian trixie package | GPL-3.0-or-later with GCC Runtime Library Exception | https://gcc.gnu.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
