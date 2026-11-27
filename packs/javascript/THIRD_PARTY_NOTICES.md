# Third-party components: javascript pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Node.js | 24.22.3 (`node:24.22.3-trixie-slim`) | MIT (bundled deps: see LICENSE in the Node tree) | https://nodejs.org |
| tslab | 1.0.22 (npm) | Apache-2.0 | https://github.com/yunabe/tslab |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
