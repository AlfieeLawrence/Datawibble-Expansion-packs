# Third-party components: swift pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Swift toolchain | 6.4.3 (swift.org debian13 tarball, GPG verified) | Apache-2.0 with Runtime Library Exception | https://www.swift.org |
| glibc / libstdc++ / libgcc dev files, libcurl, libxml2 | Debian trixie package | LGPL / GPL with GCC exception / MIT | https://www.debian.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
