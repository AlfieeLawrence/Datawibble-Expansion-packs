# Third-party components in the shared pack base layer

Every pack image starts from this layer. Licence texts for the Debian
packages are kept in the image under `/usr/share/doc/*/copyright`; Python
package licences are in each `*.dist-info` folder under
`/usr/local/lib/python3.13/site-packages`.

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| Debian GNU/Linux (trixie, slim) via `python:3.13.18-slim-trixie` | 13 | Various free licences (see copyright files) | https://www.debian.org |
| CPython | 3.13.18 | PSF-2.0 | https://www.python.org |
| jupyter_client | 8.10.0 | BSD-3-Clause | https://github.com/jupyter/jupyter_client |
| jupyter_core | 5.9.1 | BSD-3-Clause | https://github.com/jupyter/jupyter_core |
| pyzmq (bundles libzmq) | 27.3.0 | BSD-3-Clause (libzmq: MPL-2.0) | https://github.com/zeromq/pyzmq |
| tornado | 6.6.1 | Apache-2.0 | https://github.com/tornadoweb/tornado |
| traitlets | 5.16.1 | BSD-3-Clause | https://github.com/ipython/traitlets |
| python-dateutil | 4.0.0 | Apache-2.0 / BSD-3-Clause | https://github.com/dateutil/dateutil |
| tzdata | 2026.6 | Apache-2.0 | https://github.com/python/tzdata |
| platformdirs | 4.14.8 | MIT | https://github.com/tox-dev/platformdirs |
| typing_extensions | 4.16.0 | PSF-2.0 | https://github.com/python/typing_extensions |
| DuckDB | 2.0.1 | MIT | https://github.com/duckdb/duckdb |

This repository's own code (dw-exchange, dwpack-kernel, the shims) is MIT.
