# PHP pack (`php`)

PHP CLI runs each cell as a script; cells do not share variables.

| | |
| --- | --- |
| Pack id | `php` |
| Image | `kernel-php:1.0.0` |
| Kernel | dwpack-kernel (this repo) running `php` (kernelspec `php`) |
| Notebook magics | `%%php` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `DW::read(...)` (dw.php is auto-prepended) |

Why it looks like this: The Jupyter-PHP kernel is unmaintained; a small run-per-cell kernel keeps PHP current.

## Use in a notebook

```
$rows = DW::read('orders');   // array of assoc arrays
DW::write('totals', $rows);
DW::tempSave('totals');
```

dw.php is auto-prepended, so DW:: is always available. <?php is optional in cells.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.php` | `php {file}` |

## Build and test

```bash
bash scripts/build.sh php     # -> kernel-php:1.0.0
bash scripts/smoke.sh php     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh php    # -> dist/php-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
