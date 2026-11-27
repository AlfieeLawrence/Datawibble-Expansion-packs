# Sources: dotnet pack

Every input is pinned in `packs/dotnet/Dockerfile` (build args at the top), with
checksums for direct downloads. Debian packages come from Debian 13 (trixie)
stable at build time; list the exact versions in a built image with

```bash
docker run --rm kernel-dotnet:1.0.0 dpkg-query -W
```

| Input | Version / pin | Where from |
| --- | --- | --- |
| .NET runtime + ASP.NET Core runtime | 10.0.9 (`mcr.microsoft.com/dotnet/aspnet:10.0.9-noble`) | https://github.com/dotnet/runtime |
| Microsoft.dotnet-interactive | 1.0.712001 (NuGet) | https://github.com/dotnet/interactive |
| ICU (libicu76) | Debian trixie package | https://icu.unicode.org |
| Shared base (Python, jupyter_client, DuckDB, dw-exchange) | `common/requirements.txt` | `common/base.Dockerfile` |

Files in this directory: `Dockerfile`, `README.md`, `SOURCES.md`, `THIRD_PARTY_NOTICES.md`, `client/Dw.csx`, `kernel/kernel.json`, `pack.json`.
Smoke-test cells: `smoke/hello.csx`, `smoke/roundtrip.csx`.
