# Octave (MATLAB-compatible) pack (`octave`)

GNU Octave with octave_kernel. Open-source MATLAB-compatible language; MATLAB itself cannot ship in a pack.

| | |
| --- | --- |
| Pack id | `octave` |
| Image | `kernel-octave:1.0.0` |
| Kernel | octave_kernel (metakernel) driving `octave-cli` (kernelspec `octave`) |
| Notebook magics | `%%octave` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `dw_read`, `dw_write`, `dw_temp_save`, `dw_temp_load` (on the Octave path) |

Why it looks like this: Debian's octave package pulls in BLAS/LAPACK, FFTW and Qt libraries; there is no smaller maintained Octave build.

## Use in a notebook

```
rows = dw_read("orders");   % struct array
dw_write("totals", rows);
dw_temp_save("totals");
```

dw_*.m functions are on the Octave path.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.m` | `octave-cli --no-gui --quiet {file}` |

## Build and test

```bash
bash scripts/build.sh octave     # -> kernel-octave:1.0.0
bash scripts/smoke.sh octave     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh octave    # -> dist/octave-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
