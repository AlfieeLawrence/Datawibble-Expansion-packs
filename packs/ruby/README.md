# Ruby pack (`ruby`)

IRuby kernel on Debian's Ruby.

| | |
| --- | --- |
| Pack id | `ruby` |
| Image | `kernel-ruby:1.0.0` |
| Kernel | IRuby (kernelspec `ruby`) |
| Notebook magics | `%%ruby` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `DW.read(...)` (`require "dw"` is preloaded) |

Why it looks like this: Gems are built in a separate stage so compilers and headers stay out of the image.

## Use in a notebook

```
require "dw"
rows = DW.read("orders")       # array of hashes
DW.write("totals", rows)
DW.temp_save("totals")
```

dw.rb is on RUBYLIB.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.rb` | `ruby {file}` |

## Build and test

```bash
bash scripts/build.sh ruby     # -> kernel-ruby:1.0.0
bash scripts/smoke.sh ruby     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh ruby    # -> dist/ruby-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
