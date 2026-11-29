# Rust pack (`rust`)

evcxr Jupyter kernel with a minimal Rust toolchain. Extra crates need internet on the node.

| | |
| --- | --- |
| Pack id | `rust` |
| Image | `kernel-rust:1.0.0` |
| Kernel | evcxr_jupyter (kernelspec `rust`) |
| Notebook magics | `%%rust` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `:dep dw = { path = "/opt/dw/rust/dw" }` |

Why it looks like this: evcxr compiles every cell, so rustc, cargo, std and a linker must ship; docs are removed.

## Use in a notebook

```
:dep dw = { path = "/opt/dw/rust/dw" }
let t: dw::Table = dw::read("orders").unwrap();   // t.columns, t.rows
dw::write("totals", &t).unwrap();
dw::temp_save("totals", None).unwrap();
```

std-only crate, so it builds offline. In the cell that runs `:dep`, give `let` bindings explicit types (evcxr cannot infer types from a crate it is still loading).

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.rs` | `rustc -O -o /tmp/dwpack-run {file} && /tmp/dwpack-run` |

## Build and test

```bash
bash scripts/build.sh rust     # -> kernel-rust:1.0.0
bash scripts/smoke.sh rust     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh rust    # -> dist/rust-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
