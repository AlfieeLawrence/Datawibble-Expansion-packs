# syntax=docker/dockerfile:1.7
# Rust pack: the evcxr Jupyter kernel plus a minimal-profile Rust toolchain (rustc,
# cargo, std) and the C linker it needs at run time. Docs and caches are removed.
ARG RUST_IMAGE=rust:1.99.1-slim-trixie
ARG EVCXR_VERSION=0.23.0

FROM ${RUST_IMAGE} AS build
ARG EVCXR_VERSION
ENV CARGO_PROFILE_RELEASE_STRIP=symbols CARGO_PROFILE_RELEASE_LTO=thin CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4
RUN cargo install evcxr_jupyter --version "${EVCXR_VERSION}" --locked --root /out \
 && /out/bin/evcxr_jupyter --help >/dev/null \
 && rm -rf /usr/local/rustup/toolchains/*/share/doc /usr/local/rustup/toolchains/*/share/man \
           /usr/local/rustup/toolchains/*/share/zsh /usr/local/rustup/toolchains/*/etc \
           /usr/local/rustup/downloads /usr/local/rustup/tmp /usr/local/cargo/registry /usr/local/cargo/git
COPY packs/rust/client/dw /opt/dw/rust/dw
RUN cd /opt/dw/rust/dw && cargo test -q --lib && rm -rf target Cargo.lock

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends gcc libc6-dev \
 && dwpack-slim
COPY --from=build /usr/local/rustup /usr/local/rustup
COPY --from=build /usr/local/cargo/bin /usr/local/cargo/bin
COPY --from=build /out/bin/evcxr_jupyter /usr/local/bin/evcxr_jupyter
COPY --from=build /opt/dw/rust /opt/dw/rust
COPY packs/rust/kernel/kernel.json /usr/local/share/jupyter/kernels/rust/kernel.json
COPY packs/rust/pack.json /etc/dwpack/pack.json
COPY packs/rust/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/home/pack/.cargo \
    PATH=/usr/local/cargo/bin:$PATH \
    CARGO_NET_OFFLINE=true
RUN rustc --version && cargo --version \
 && printf 'fn main(){ println!("rust ok"); }\n' > /tmp/t.rs && rustc -o /tmp/t /tmp/t.rs && /tmp/t && rm -f /tmp/t /tmp/t.rs \
 && jupyter kernelspec list | grep -qE '^\s+rust\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "rust", "--connection", "/home/jovyan/work/.dw/kernels/rust/kernel.json"]
