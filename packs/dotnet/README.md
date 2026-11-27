# .NET (C#, F#, PowerShell) pack (`dotnet`)

.NET Interactive kernel. Uses the .NET runtime only (no SDK), so #r "nuget:..." package downloads are not available.

| | |
| --- | --- |
| Pack id | `dotnet` |
| Image | `kernel-dotnet:1.0.0` |
| Kernel | .NET Interactive (`.net-csharp`, with `#!fsharp` and `#!pwsh` sub-kernels) (kernelspec `.net-csharp`) |
| Notebook magics | `%%csharp`, `%%dotnet` |
| Minimum DataWibble | 1.4.0 |
| Data shim | `#load "/opt/dw/dotnet/Dw.csx"` |

Why it looks like this: Only the runtime ships; the SDK (~800 MB) is used at build time only. As a result `#r "nuget:..."` package installs are not available.

## Use in a notebook

```
#load "/opt/dw/dotnet/Dw.csx"
var rows = Dw.Read("orders");          // List<Dictionary<string, object?>>
Dw.Write("totals", rows);
Dw.TempSave("totals");
```

C# script shim; F# and PowerShell are available in the same kernel with #!fsharp / #!pwsh.

Tables are exchanged with other languages as Parquet files under
`<workspace>/.dw/exchange/`; `temp_save` / `temp_load` move them to and from
DataWibble's `~temp` schema with the kernel's scoped token (no password, no login).

## Scripts (runners)

| Extension | Command |
| --- | --- |
| (none) | |

## Build and test

```bash
bash scripts/build.sh dotnet     # -> kernel-dotnet:1.0.0
bash scripts/smoke.sh dotnet     # kernel_info, hello world, Parquet round trip
bash scripts/bundle.sh dotnet    # -> dist/dotnet-1.0.0.dwpack
```

Measured sizes are in the top-level [SIZE.md](../../SIZE.md).
