# syntax=docker/dockerfile:1.7
# PHP pack: Debian's PHP CLI (+ mbstring) on the shared slim base.
FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends php-cli php-mbstring \
 && dwpack-slim
COPY packs/php/client/dw.php /opt/dw/php/dw.php
COPY packs/php/runner.json /etc/dwpack/runner.json
COPY packs/php/kernel/ /usr/local/share/jupyter/kernels/php/
COPY packs/php/pack.json /etc/dwpack/pack.json
COPY packs/php/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
RUN conf="$(php -r 'echo PHP_CONFIG_FILE_SCAN_DIR;')" \
 && printf 'auto_prepend_file=/opt/dw/php/dw.php\ninclude_path=".:/opt/dw/php"\n' > "$conf/99-dwpack.ini" \
 && printf '<?php class_exists("DW") || exit(1); echo PHP_VERSION, "\\n";\n' > /tmp/t.php && php /tmp/t.php && rm /tmp/t.php \
 && jupyter kernelspec list | grep -qE '^\s+php\s'
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "php", "--connection", "/home/jovyan/work/.dw/kernels/php/kernel.json"]
