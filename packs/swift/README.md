# Swift pack (`swift`)

Swift toolchain runs each cell as a script; cells do not share variables.

| | |
| --- | --- |
| Pack id | `swift` |
| Image | `kernel-swift:1.0.0` |
| Kernel | dwpack-kernel (this repo) running `swift FILE` (kernelspec `swift`) |
| Notebook magics | `%%swift` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `DW.read(...)` (DW.swift is prepended to cells) |

Why it looks like this: swift-jupyter is archived; the toolchain is trimmed (no LLDB, SourceKit, DocC, static SDK) but swiftc + Foundation are still ~1 GB.

## Use in a notebook

```
let rows = try DW.read("orders")   // [[String: Any]]
try DW.write("totals", rows)
try DW.tempSave("totals")
```

DW is prepended to every cell.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.swift` | `swift {file}` |

## Build and test

```bash
bash scripts/build.sh swift     # -> kernel-swift:1.0.0
bash scripts/smoke.sh swift     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh swift    # -> dist/swift-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
