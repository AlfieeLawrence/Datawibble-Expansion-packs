# TypeScript pack (`typescript`)

tslab TypeScript kernel on Node.js 24 LTS; .ts files run with Node's built-in type stripping.

| | |
| --- | --- |
| Pack id | `typescript` |
| Image | `kernel-typescript:1.0.0` |
| Kernel | tslab (TypeScript mode) (kernelspec `tslab`) |
| Notebook magics | `%%typescript`, `%%ts` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `import * as dw from "dw"` |

Why it looks like this: Same image recipe as the JavaScript pack, TypeScript kernel.

## Use in a notebook

```
import * as dw from "dw";
const rows = dw.read("orders");
dw.write("totals", rows);
dw.tempSave("totals");
```

Same module as the JavaScript pack, with type declarations.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.ts` | `node {file}` |
| `.mts` | `node {file}` |
| `.cts` | `node {file}` |

## Build and test

```bash
bash scripts/build.sh typescript     # -> kernel-typescript:1.0.0
bash scripts/smoke.sh typescript     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh typescript    # -> dist/typescript-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
