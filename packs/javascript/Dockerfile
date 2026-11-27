# syntax=docker/dockerfile:1.7
# JavaScript pack: Node.js 24 LTS + the tslab kernel (jslab) on the shared slim base.
ARG NODE_VERSION=24.22.3
ARG TSLAB_VERSION=1.0.22

# tslab pulls zeromq.js; the full node image has the toolchain in case a prebuild is missing.
# zeromq.js ships prebuilt addons in its package, so its install script is not needed;
# only this platform's glibc addon is kept.
FROM node:${NODE_VERSION}-trixie AS tslab
ARG TSLAB_VERSION
ARG TARGETARCH
RUN npm install --global --omit=dev --no-audit --no-fund "tslab@${TSLAB_VERSION}" \
 && npm cache clean --force
RUN cd /usr/local/lib/node_modules/tslab/node_modules \
 && arch="$(case "$TARGETARCH" in amd64) echo x64 ;; *) echo "$TARGETARCH" ;; esac)" \
 && ls -d zeromq/build/linux/$arch/node/glibc-* >/dev/null \
 && find zeromq/build -mindepth 1 -maxdepth 1 -type d ! -name linux -exec rm -rf {} + \
 && find zeromq/build/linux -mindepth 1 -maxdepth 1 -type d ! -name "$arch" -exec rm -rf {} + \
 && find zeromq/build/linux/$arch/node -mindepth 1 -maxdepth 1 ! -name 'glibc-*' -exec rm -rf {} + \
 && rm -rf zeromq/src zeromq/script zeromq/vendor \
 && cd /usr/local/lib/node_modules/tslab \
 && find . -type d \( -name test -o -name tests -o -name docs -o -name example -o -name examples -o -name '.github' \) -prune -exec rm -rf {} + \
 && find . -type f \( -name '*.md' -o -name '*.map' \) -delete \
 && cd / && node -e 'require("/usr/local/lib/node_modules/tslab/node_modules/zeromq"); console.log("zeromq ok")'

FROM node:${NODE_VERSION}-trixie-slim AS node

FROM dwbase
USER root
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
COPY --from=tslab /usr/local/lib/node_modules/tslab /usr/local/lib/node_modules/tslab
COPY packs/javascript/client/dw /home/jovyan/node_modules/dw
COPY packs/javascript/pack.json /etc/dwpack/pack.json
COPY packs/javascript/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV NODE_PATH=/home/jovyan/node_modules \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_FUND=false
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && ln -s ../lib/node_modules/tslab/bin/tslab /usr/local/bin/tslab \
 && mkdir -p /usr/local/share/jupyter/kernels/jslab \
 && printf '%s\n' '{"argv": ["/usr/local/bin/tslab", "kernel", "--config-path", "{connection_file}", "--js"], "display_name": "JavaScript (Node 24, tslab)", "language": "javascript"}' > /usr/local/share/jupyter/kernels/jslab/kernel.json \
 && chown -R 1000:100 /home/jovyan/node_modules \
 && node -e 'require("dw"); console.log("node", process.version)' \
 && jupyter kernelspec list | grep -qE '^\s+jslab\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "jslab", "--connection", "/home/jovyan/work/.dw/kernels/javascript/kernel.json"]
