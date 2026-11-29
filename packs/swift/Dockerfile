# syntax=docker/dockerfile:1.7
# Swift pack: the official swift.org toolchain for Debian 13, signature-checked,
# with LLDB, SourceKit, DocC, static stdlib and sanitizer runtimes removed. Cells and
# .swift files run in script mode (`swift file.swift`), which needs the compiler.
ARG SWIFT_VERSION=6.4.3

FROM dwbase AS swift
ARG SWIFT_VERSION
ARG TARGETARCH
USER root
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates gpg gpg-agent
RUN set -eu; \
    case "$TARGETARCH" in amd64) suffix="" ;; arm64) suffix="-aarch64" ;; *) echo "unsupported $TARGETARCH"; exit 1 ;; esac; \
    base="https://download.swift.org/swift-${SWIFT_VERSION}-release/debian13${suffix}/swift-${SWIFT_VERSION}-RELEASE"; \
    file="swift-${SWIFT_VERSION}-RELEASE-debian13${suffix}.tar.gz"; \
    curl -fsSL "$base/$file" -o /tmp/swift.tar.gz; \
    curl -fsSL "$base/$file.sig" -o /tmp/swift.tar.gz.sig; \
    export GNUPGHOME="$(mktemp -d)"; \
    curl -fsSL --compressed https://www.swift.org/keys/all-keys.asc | gpg --batch --import -; \
    gpg --batch --verify /tmp/swift.tar.gz.sig /tmp/swift.tar.gz; \
    mkdir -p /opt/swift; tar -xzf /tmp/swift.tar.gz -C /opt/swift --strip-components=1; \
    rm -rf "$GNUPGHOME" /tmp/swift.tar.gz*
# Keep only what script mode needs: driver, frontend, shared stdlib + Foundation, clang headers.
RUN set -eu; cd /opt/swift/usr; \
    rm -rf bin/lldb* bin/sourcekit-lsp bin/docc bin/swift-format bin/clangd bin/repl_swift \
           bin/swift-build* bin/swift-package* bin/swift-test bin/swift-run bin/swift-sdk bin/swift-experimental-sdk \
           bin/swift-api-digester bin/swift-symbolgraph-extract bin/swift-plugin-server bin/plutil bin/swift-help \
           bin/swift-cache-tool bin/swift-demangle bin/lld* bin/ld.lld bin/wasm-ld bin/llvm-* bin/clang-[a-z]* \
           lib/liblldb* lib/python3* lib/libsourcekitdInProc.so lib/swift_static lib/swift/pm lib/swift/embedded \
           lib/libIndexStore.so* share/docc share/doc share/man share/swift/features.json 2>/dev/null || true; \
    rm -rf lib/clang/*/lib lib/swift/clang/lib 2>/dev/null || true; \
    find /opt/swift -name '*.a' -delete; \
    du -sh /opt/swift

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends libc6-dev libgcc-14-dev libstdc++-14-dev libcurl4t64 libxml2 tzdata \
      libncurses6 libtinfo6 libedit2 libsqlite3-0 zlib1g libuuid1 \
 && dwpack-slim
COPY --from=swift /opt/swift /opt/swift
COPY packs/swift/client/DW.swift /opt/dw/swift/DW.swift
COPY packs/swift/runner.json /etc/dwpack/runner.json
COPY packs/swift/kernel/ /usr/local/share/jupyter/kernels/swift/
COPY packs/swift/pack.json /etc/dwpack/pack.json
COPY packs/swift/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV PATH=/opt/swift/usr/bin:$PATH
# Fail with the full list of unresolved system libraries, not just the first one. The
# toolchain's own libraries are found through relative rpaths, so put their dirs on the path.
RUN set -eu; \
    missing="$( { find /opt/swift/usr/bin -maxdepth 1 -type f; find /opt/swift/usr/lib -type f -name '*.so*'; } \
      | LD_LIBRARY_PATH=/opt/swift/usr/lib:/opt/swift/usr/lib/swift/linux:/opt/swift/usr/lib/swift/host \
        xargs -r ldd 2>/dev/null | awk '/=> not found/ {print $1}' | sort -u)"; \
    if [ -n "$missing" ]; then echo "missing shared libraries:"; echo "$missing"; exit 1; fi
RUN cat /opt/dw/swift/DW.swift > /tmp/t.swift \
 && printf 'let _ = DW.number("1")\nprint("swift ok")\n' >> /tmp/t.swift \
 && su pack -s /bin/sh -c 'CLANG_MODULE_CACHE_PATH=/tmp/smc swift /tmp/t.swift' \
 && rm -rf /tmp/t.swift /tmp/smc \
 && jupyter kernelspec list | grep -qE '^\s+swift\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "swift", "--connection", "/home/jovyan/work/.dw/kernels/swift/kernel.json"]
