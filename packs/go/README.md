# Go pack (`go`)

GoNB kernel with the Go toolchain. Third-party modules need internet on the node (go get).

| | |
| --- | --- |
| Pack id | `go` |
| Image | `kernel-go:1.0.0` |
| Kernel | GoNB (kernelspec `gonb`) |
| Notebook magics | `%%go` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `import "dwpack.dev/dw"` (served from a local module proxy, works offline) |

Why it looks like this: GoNB needs the full Go toolchain to compile cells.

## Use in a notebook

```
import "dwpack.dev/dw"
rows, err := dw.Read("orders")   // []map[string]any
err = dw.Write("totals", rows)
err = dw.TempSave("totals", "")
```

Shim module dwpack.dev/dw is served offline from a local file GOPROXY baked into the image, so the import works in every GoNB cell and in `go run` files.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.go` | `go run {file}` |

## Build and test

```bash
bash scripts/build.sh go     # -> kernel-go:1.0.0
bash scripts/smoke.sh go     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh go    # -> dist/go-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
