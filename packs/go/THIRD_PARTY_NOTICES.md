# Third-party components: go pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Go toolchain | 1.27.4 (`golang:1.27.4-trixie`, tests/testdata removed) | BSD-3-Clause | https://go.dev |
| GoNB | v0.11.5 | MIT | https://github.com/janpfeifer/gonb |
| goimports (golang.org/x/tools) and gopls | v0.53.0 / gopls v0.24.0 | BSD-3-Clause | https://pkg.go.dev/golang.org/x/tools |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
