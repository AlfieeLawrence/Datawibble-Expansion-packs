# Third-party components: php pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| PHP CLI + mbstring | Debian trixie package | PHP-3.01 | https://www.php.net |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
