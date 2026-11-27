# Third-party components: dotnet pack

In addition to the shared base layer (see `common/THIRD_PARTY_NOTICES.md`,
also shipped as `/usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md` in the image),
this image contains:

| Component | Version | Licence | Upstream |
| --- | --- | --- | --- |
| .NET runtime + ASP.NET Core runtime | 10.0.9 (`mcr.microsoft.com/dotnet/aspnet:10.0.9-noble`) | MIT | https://github.com/dotnet/runtime |
| Microsoft.dotnet-interactive | 1.0.712001 (NuGet) | MIT | https://github.com/dotnet/interactive |
| ICU (libicu76) | Debian trixie package | Unicode-3.0 | https://icu.unicode.org |

Debian package licence texts stay in the image under `/usr/share/doc/<package>/copyright`.
The pack's own files (shim, kernel config, Dockerfile) are MIT, see `LICENSE`.
