# syntax=docker/dockerfile:1.7
# Web development pack: Node.js 24 LTS (node/npm/npx), PHP CLI + Composer and bash,
# with the dw shims for Node and PHP. Cells are bash scripts (dwpack-kernel).
ARG NODE_VERSION=24.22.3
ARG COMPOSER_VERSION=2.11.3
ARG COMPOSER_SHA256=04f8b003da4e3a2459056591fbfebd02b4dc3e5adeb158616b90cf55a65113ec

FROM node:${NODE_VERSION}-trixie-slim AS node

FROM scratch AS composer
ARG COMPOSER_VERSION
ARG COMPOSER_SHA256
ADD --checksum=sha256:${COMPOSER_SHA256} https://getcomposer.org/download/${COMPOSER_VERSION}/composer.phar /composer.phar

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends php-cli php-mbstring php-xml php-curl php-zip unzip ca-certificates \
 && dwpack-slim
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
COPY --from=composer --chmod=0755 /composer.phar /usr/local/bin/composer
COPY packs/javascript/client/dw /home/jovyan/node_modules/dw
COPY packs/php/client/dw.php /opt/dw/php/dw.php
COPY packs/webdev/runner.json /etc/dwpack/runner.json
COPY packs/webdev/kernel/ /usr/local/share/jupyter/kernels/webdev/
COPY packs/webdev/pack.json /etc/dwpack/pack.json
COPY packs/webdev/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV NODE_PATH=/home/jovyan/node_modules \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_FUND=false \
    COMPOSER_HOME=/home/pack/.composer \
    COMPOSER_ALLOW_SUPERUSER=0
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && conf="$(php -r 'echo PHP_CONFIG_FILE_SCAN_DIR;')" \
 && printf 'auto_prepend_file=/opt/dw/php/dw.php\ninclude_path=".:/opt/dw/php"\n' > "$conf/99-dwpack.ini" \
 && chown -R 1000:100 /home/jovyan/node_modules \
 && node -e 'require("dw")' && npm --version && printf '<?php class_exists("DW") || exit(1);\n' > /tmp/t.php && php /tmp/t.php && rm /tmp/t.php \
 && su pack -s /bin/sh -c 'composer --version --no-interaction' \
 && jupyter kernelspec list | grep -qE '^\s+webdev\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "webdev", "--connection", "/home/jovyan/work/.dw/kernels/webdev/kernel.json"]
