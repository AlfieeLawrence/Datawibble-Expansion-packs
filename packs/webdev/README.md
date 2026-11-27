# Web development (Node.js, PHP, shell) pack (`webdev`)

Toolchain pack for building and testing web code. Cells run as bash scripts; long-running dev servers are not proxied by the platform yet.

| | |
| --- | --- |
| Pack id | `webdev` |
| Image | `kernel-webdev:1.0.0` |
| Kernel | dwpack-kernel (this repo) running cells as bash scripts (kernelspec `webdev`) |
| Notebook magics | `%%webdev` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `require("dw")` in Node, `DW::read()` in PHP, `dw-exchange` in shell |

Why it looks like this: A toolchain pack: Node, npm, PHP and Composer in one sidecar.

## Use in a notebook

```
# shell cells:  dw-exchange read orders --format json | node -e '...'
# node:  const dw = require("dw")
# php:   DW::read('orders') (dw.php is auto-prepended)
```

Cells are bash scripts with node, npm, npx, php and composer on PATH.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.sh` | `bash {file}` |
| `.js` | `node {file}` |
| `.mjs` | `node {file}` |
| `.ts` | `node {file}` |
| `.php` | `php {file}` |

## Build and test

```bash
bash scripts/build.sh webdev     # -> kernel-webdev:1.0.0
bash scripts/smoke.sh webdev     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh webdev    # -> dist/webdev-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
