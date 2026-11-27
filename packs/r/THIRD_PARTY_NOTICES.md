# Third-party components: r pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| R (r-base-core) | Debian trixie package | GPL-2.0-or-later | https://www.r-project.org |
| IRkernel + deps | pinned in r-packages.txt (Posit CRAN snapshot 2026-11-01) | MIT / GPL (see each package DESCRIPTION) | https://github.com/IRkernel/IRkernel |
| ZeroMQ (libzmq5) | Debian trixie package | MPL-2.0 | https://zeromq.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
