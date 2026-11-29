# syntax=docker/dockerfile:1.7
# Julia pack: official julialang.org binaries (sha256-checked) + IJulia, precompiled
# for portable CPU targets into a read-only shared depot. Docs and most tests removed.
ARG JULIA_VERSION=1.12.7
ARG JULIA_SHA256_AMD64=4e7e9e776634d24835250de67cde39b0d4af15bc432eb20697e6be6c28ea69e8
ARG JULIA_SHA256_ARM64=9243c0b524c7f300883240a1ee5ea3916a30e070bff718acf8ccaee31a731ef2

FROM dwbase AS julia
ARG JULIA_VERSION
ARG JULIA_SHA256_AMD64
ARG JULIA_SHA256_ARM64
ARG TARGETARCH
USER root
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) arch=x86_64; dir=x64; sha="$JULIA_SHA256_AMD64" ;; \
      arm64) arch=aarch64; dir=aarch64; sha="$JULIA_SHA256_ARM64" ;; \
      *) echo "unsupported $TARGETARCH"; exit 1 ;; esac; \
    minor="${JULIA_VERSION%.*}"; \
    curl -fsSL "https://julialang-s3.julialang.org/bin/linux/${dir}/${minor}/julia-${JULIA_VERSION}-linux-${arch}.tar.gz" -o /tmp/julia.tar.gz; \
    echo "${sha}  /tmp/julia.tar.gz" | sha256sum -c -; \
    mkdir -p /opt/julia; tar -xzf /tmp/julia.tar.gz -C /opt/julia --strip-components=1; rm /tmp/julia.tar.gz; \
    rm -rf /opt/julia/share/doc /opt/julia/share/man /opt/julia/share/appdata \
           /opt/julia/share/applications /opt/julia/share/icons /opt/julia/include; \
    # Tests go, except test/testhelpers: the REPL stdlib's precompile script includes
    # testhelpers/FakePTYs.jl when REPL is recompiled for the portable CPU targets.
    find /opt/julia/share/julia/test -mindepth 1 -maxdepth 1 ! -name testhelpers -exec rm -rf {} +
COPY packs/julia/env/ /opt/julia-depot/environments/v1.12/
COPY packs/julia/client/DW /opt/dw/julia/DW
ENV JULIA_DEPOT_PATH=/opt/julia-depot \
    JUPYTER_DATA_DIR=/usr/local/share/jupyter \
    JUPYTER=/usr/local/bin/jupyter \
    JULIA_PKG_PRECOMPILE_AUTO=0 \
    DW_JULIA_LOAD_PATH=@:@v#.#:/opt/julia-depot/environments/v1.12:@stdlib:/opt/dw/julia \
    PATH=/opt/julia/bin:$PATH
# Two processes: Pkg (registry, instantiate from the pinned Manifest.toml) runs with
# the default CPU target and no precompilation; loading IJulia in a fresh process then
# precompiles it for the portable targets. Loading Pkg under JULIA_CPU_TARGET
# recompiles the stdlibs in that session and ZMQ then fails to precompile.
RUN set -eu; \
    julia -e 'using Pkg; \
      Pkg.Registry.add("General"); \
      isfile(joinpath(dirname(Pkg.project().path), "Manifest.toml")) ? Pkg.instantiate() : (Pkg.resolve(); Pkg.instantiate()); \
      Pkg.status(; mode = Pkg.PKGMODE_MANIFEST)'; \
    case "$TARGETARCH" in \
      amd64) export JULIA_CPU_TARGET="generic;sandybridge,-xsaveopt,clone_all;haswell,-rdrnd,base(1);x86-64-v4,-rdrnd,base(1)" ;; \
      arm64) export JULIA_CPU_TARGET="generic;cortex-a57;thunderx2t99;carmel,clone_all;apple-m1,base(3);neoverse-512tvb,base(3)" ;; \
    esac; \
    julia -e 'using IJulia; \
      IJulia.installkernel("Julia"; specname = "julia-1.12", env = Dict("JULIA_LOAD_PATH" => ENV["DW_JULIA_LOAD_PATH"]))'; \
    JULIA_LOAD_PATH="$DW_JULIA_LOAD_PATH" julia -e 'using IJulia, DW; println("DW ok")'; \
    rm -rf /opt/julia-depot/logs /opt/julia-depot/scratchspaces /opt/julia-depot/clones /opt/julia-depot/registries/*/.git; \
    find /opt/julia-depot/packages -type d \( -name test -o -name docs -o -name examples \) -prune -exec rm -rf {} +; \
    cat /usr/local/share/jupyter/kernels/julia-1.12/kernel.json
RUN python - <<'PY'
import json
p = "/usr/local/share/jupyter/kernels/julia-1.12/kernel.json"
k = json.load(open(p))
# No --project: the active project stays the user's writable @v1.12 environment, while
# IJulia is always found through the shared environment listed in JULIA_LOAD_PATH.
k["argv"] = [a for a in k["argv"] if not a.startswith("--project")]
# Bind on 0.0.0.0 and answer the heartbeat while Julia starts: see common/dw-kernel-hb.
k["argv"] = ["/usr/local/bin/dw-kernel-hb", "{connection_file}", "--"] + k["argv"]
k["display_name"] = "Julia 1.12"
json.dump(k, open(p, "w"), indent=1)
PY

FROM dwbase
ARG TARGETARCH
USER root
COPY --from=julia /opt/julia /opt/julia
COPY --from=julia /opt/julia-depot /opt/julia-depot
COPY --from=julia /opt/dw/julia /opt/dw/julia
COPY --from=julia /usr/local/share/jupyter/kernels/julia-1.12 /usr/local/share/jupyter/kernels/julia-1.12
COPY --chmod=0755 common/dw-kernel-hb /usr/local/bin/dw-kernel-hb
COPY packs/julia/pack.json /etc/dwpack/pack.json
COPY packs/julia/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
# The writable per-user depot comes first; IJulia and its precompiled images come from the shared one.
ENV JULIA_DEPOT_PATH=/home/pack/.julia:/opt/julia-depot \
    JULIA_LOAD_PATH=@:@v#.#:/opt/julia-depot/environments/v1.12:@stdlib:/opt/dw/julia \
    JULIA_PKG_PRECOMPILE_AUTO=0 \
    PATH=/opt/julia/bin:$PATH
RUN chmod -R a+rX /opt/julia-depot \
 && su pack -s /bin/sh -c 'julia --startup-file=no -e "using IJulia, DW; println(VERSION)"' \
 && jupyter kernelspec list | grep -qE '^\s+julia-1.12\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "julia-1.12", "--connection", "/home/jovyan/work/.dw/kernels/julia/kernel.json"]
