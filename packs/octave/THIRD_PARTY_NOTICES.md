# Third-party components: octave pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| GNU Octave | Debian trixie package | GPL-3.0-or-later | https://octave.org |
| octave_kernel | 1.1.1 | BSD-3-Clause | https://github.com/Calysto/octave_kernel |
| metakernel, ipykernel, IPython and deps | pinned in requirements.txt | BSD-3-Clause / MIT | https://github.com/Calysto/metakernel |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
