# R pack (`r`)

IRkernel on Debian's R.

| | |
| --- | --- |
| Pack id | `r` |
| Image | `kernel-r:1.0.0` |
| Kernel | IRkernel (kernelspec `ir`) |
| Notebook magics | `%%r` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `dw_read(...)`, `dw_write(...)` (attached at startup) |

Why it looks like this: R base plus the IRkernel dependency set only; no recommended packages.

## Use in a notebook

```
df <- dw_read("orders")      # data.frame
dw_write("totals", df)
dw_temp_save("totals")
```

dw_* functions load from Rprofile.site.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.r` | `Rscript {file}` |
| `.R` | `Rscript {file}` |

## Build and test

```bash
bash scripts/build.sh r     # -> kernel-r:1.0.0
bash scripts/smoke.sh r     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh r    # -> dist/r-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
