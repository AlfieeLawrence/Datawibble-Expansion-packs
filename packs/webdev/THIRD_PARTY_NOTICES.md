# Third-party components: webdev pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Node.js + npm | 24.22.3 | MIT / Artistic-2.0 | https://nodejs.org |
| PHP CLI + mbstring, xml, curl, zip | Debian trixie package | PHP-3.01 | https://www.php.net |
| Composer | 2.11.3 (phar, sha256 pinned) | MIT | https://getcomposer.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
