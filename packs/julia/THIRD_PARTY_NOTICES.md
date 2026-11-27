# Third-party components: julia pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Julia | 1.12.7 (official binary, sha256 pinned) | MIT (bundled libraries: see /opt/julia/share/licenses) | https://julialang.org |
| IJulia and dependencies | IJulia 1.34.4, full set frozen in env/Manifest.toml | MIT | https://github.com/JuliaLang/IJulia.jl |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
