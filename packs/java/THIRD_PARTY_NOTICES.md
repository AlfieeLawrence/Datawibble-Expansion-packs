# Third-party components: java pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Eclipse Temurin JDK 21 (jlink runtime with compiler + JShell) | 21.0.13+1 | GPL-2.0-only with Classpath Exception | https://adoptium.net |
| JJava | 1.0-a8 (kernelspec zip, sha256 pinned) | MIT | https://github.com/dflib/jjava |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
