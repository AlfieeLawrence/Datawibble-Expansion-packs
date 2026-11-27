# Java pack (`java`)

JJava (JShell) kernel on a jlink-trimmed Temurin 21 runtime.

| | |
| --- | --- |
| Pack id | `java` |
| Image | `kernel-java:1.0.0` |
| Kernel | JJava (JShell based) (kernelspec `java`) |
| Notebook magics | `%%java` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `import dwpack.Dw;` (dw.jar is on the kernel classpath and `CLASSPATH`) |

Why it looks like this: A jlink runtime drops unused JDK modules, docs and headers.

## Use in a notebook

```
import dwpack.Dw;
var rows = Dw.read("orders");   // List<Map<String,String>>
Dw.write("totals", rows);
Dw.tempSave("totals", null);
```

dw.jar is on the kernel classpath (JJAVA_CLASSPATH).

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| `.java` | `java {file}` |

## Build and test

```bash
bash scripts/build.sh java     # -> kernel-java:1.0.0
bash scripts/smoke.sh java     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh java    # -> dist/java-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
