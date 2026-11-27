# Scala pack (`scala`)

Almond kernel (Scala 2.13) on a jlink-trimmed Temurin 21 runtime. import $ivy needs internet on the node.

| | |
| --- | --- |
| Pack id | `scala` |
| Image | `kernel-scala:1.0.0` |
| Kernel | Almond (Scala 2.13) (kernelspec `scala`) |
| Notebook magics | `%%scala` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `import dwpack.Dw` (the Java pack's dw.jar is on the kernel classpath) |

Why it looks like this: Almond's artifacts are pre-fetched into the coursier cache so the kernel starts offline.

## Use in a notebook

```
import dwpack.Dw
val rows = Dw.read("orders")   // java.util.List[java.util.Map[String,String]]
Dw.write("totals", rows)
Dw.tempSave("totals", null)
```

The same dw.jar as the Java pack is on the kernel classpath.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.scala` | `dw-scala-run {file}` |
| `.sc` | `dw-scala-run {file}` |

## Build and test

```bash
bash scripts/build.sh scala     # -> kernel-scala:1.0.0
bash scripts/smoke.sh scala     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh scala    # -> dist/scala-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
