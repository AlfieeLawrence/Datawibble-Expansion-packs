# Third-party components: scala pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Eclipse Temurin 21 (jlink runtime) | 21.0.13+1 | GPL-2.0-only with Classpath Exception | https://adoptium.net |
| Almond | 0.14.5 for Scala 2.13.18 | BSD-3-Clause | https://github.com/almond-sh/almond |
| Scala compiler/library | 2.13.18 | Apache-2.0 | https://www.scala-lang.org |
| coursier (build time only) | v2.1.27, sha256 pinned | Apache-2.0 | https://get-coursier.io |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
