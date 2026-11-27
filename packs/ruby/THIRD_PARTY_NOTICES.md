# Third-party components: ruby pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Ruby | Debian trixie package | Ruby / BSD-2-Clause | https://www.ruby-lang.org |
| iruby and deps | pinned in gems.txt | MIT | https://github.com/SciRuby/iruby |
| ZeroMQ (libzmq5) | Debian trixie package | MPL-2.0 | https://zeromq.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
