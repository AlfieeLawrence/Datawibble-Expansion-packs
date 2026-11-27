# JavaScript (Node.js) pack (`javascript`)

tslab JavaScript kernel on Node.js 24 LTS.

| | |
| --- | --- |
| Pack id | `javascript` |
| Image | `kernel-javascript:1.0.0` |
| Kernel | tslab (JavaScript mode) (kernelspec `jslab`) |
| Notebook magics | `%%javascript`, `%%node` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `const dw = require("dw")` |

Why it looks like this: tslab is the maintained Jupyter kernel for Node; IJavascript needs native builds.

## Use in a notebook

```
const dw = require("dw");
const rows = dw.read("orders");     // array of objects
dw.write("totals", rows);
dw.tempSave("totals");
```

NODE_PATH points at /opt/dw/node/node_modules.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.js` | `node {file}` |
| `.mjs` | `node {file}` |
| `.cjs` | `node {file}` |

## Build and test

```bash
bash scripts/build.sh javascript     # -> kernel-javascript:1.0.0
bash scripts/smoke.sh javascript     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh javascript    # -> dist/javascript-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
