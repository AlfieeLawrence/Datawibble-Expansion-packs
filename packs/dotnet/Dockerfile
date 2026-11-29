# syntax=docker/dockerfile:1.7
# .NET pack: .NET Interactive (C#, with F# and PowerShell sub-kernels) on the
# ASP.NET Core 10 runtime only; the SDK is used to install the tool and then dropped.
# `#r "nuget:..."` needs the SDK and is therefore not available in this slim pack.
ARG SDK_IMAGE=mcr.microsoft.com/dotnet/sdk:10.0.404-noble
ARG RUNTIME_IMAGE=mcr.microsoft.com/dotnet/aspnet:10.0.9-noble
ARG DOTNET_INTERACTIVE_VERSION=1.0.712001

FROM ${SDK_IMAGE} AS tool
ARG DOTNET_INTERACTIVE_VERSION
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
RUN dotnet tool install Microsoft.dotnet-interactive --version "${DOTNET_INTERACTIVE_VERSION}" --tool-path /opt/dotnet-tools \
 && find /opt/dotnet-tools/.store -name '*.pdb' -delete \
 && find /opt/dotnet-tools/.store -name '*.xml' -path '*/lib/*' -delete \
 && rm -rf /root/.nuget /tmp/*

FROM ${RUNTIME_IMAGE} AS runtime

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends libicu76 \
 && dwpack-slim
COPY --from=runtime /usr/share/dotnet /usr/share/dotnet
COPY --from=tool /opt/dotnet-tools /opt/dotnet-tools
COPY packs/dotnet/client/Dw.csx /opt/dw/dotnet/Dw.csx
COPY --chmod=0755 common/dw-kernel-bind /usr/local/bin/dw-kernel-bind
COPY packs/dotnet/kernel/kernel.json /usr/local/share/jupyter/kernels/.net-csharp/kernel.json
COPY packs/dotnet/pack.json /etc/dwpack/pack.json
COPY packs/dotnet/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV DOTNET_ROOT=/usr/share/dotnet \
    PATH=/usr/share/dotnet:/opt/dotnet-tools:$PATH \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_INTERACTIVE_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1 \
    DOTNET_gcServer=0 \
    DOTNET_GCHeapHardLimitPercent=0x4B
RUN ln -s /usr/share/dotnet/dotnet /usr/local/bin/dotnet \
 && dotnet --list-runtimes \
 && dotnet-interactive --version \
 && jupyter kernelspec list | grep -qE '^\s+\.net-csharp\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", ".net-csharp", "--connection", "/home/jovyan/work/.dw/kernels/dotnet/kernel.json"]
