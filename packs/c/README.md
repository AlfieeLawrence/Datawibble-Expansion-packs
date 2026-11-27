# C pack (`c`)

Tiny C compiler (tcc) runs each cell as a complete program; cells do not share variables.

| | |
| --- | --- |
| Pack id | `c` |
| Image | `kernel-c:1.0.0` |
| Kernel | dwpack-kernel (this repo) running TinyCC (`tcc -run`) (kernelspec `c`) |
| Notebook magics | `%%c` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `/opt/dw/c/dw.h` (included automatically in cells) |

Why it looks like this: TinyCC compiles and runs a cell in milliseconds and is a fraction of the size of GCC.

## Use in a notebook

```
#include <dw.h>
FILE *in = dw_read_csv("orders");  /* CSV text, header first */
FILE *out = dw_write_csv("totals"); fprintf(out, "id,total\n1,9.5\n"); dw_close(out);
dw_temp_save("totals", NULL);
```

Header-only shim in /opt/dw/c; every cell is a whole program (statements are wrapped in main()).

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.c` | `tcc -I/opt/dw/c -lm -run {file}` |

## Build and test

```bash
bash scripts/build.sh c     # -> kernel-c:1.0.0
bash scripts/smoke.sh c     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh c    # -> dist/c-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
