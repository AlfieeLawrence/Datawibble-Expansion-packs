# Julia pack (`julia`)

IJulia kernel, Julia 1.12.

| | |
| --- | --- |
| Pack id | `julia` |
| Image | `kernel-julia:1.0.0` |
| Kernel | IJulia (kernelspec `julia-1.12`) |
| Notebook magics | `%%julia` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `using DW` |

Why it looks like this: Julia's runtime and system image are large by nature (~0.5 GB); docs, tests and the package cache sources are stripped.

## Use in a notebook

```
using DW
rows = DW.read("orders")        # Vector{Dict{String,Any}}
DW.write("totals", rows)
DW.temp_save("totals")
```

DW is a standard-library-only package in the shared depot.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.jl` | `julia {file}` |

## Build and test

```bash
bash scripts/build.sh julia     # -> kernel-julia:1.0.0
bash scripts/smoke.sh julia     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh julia    # -> dist/julia-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
